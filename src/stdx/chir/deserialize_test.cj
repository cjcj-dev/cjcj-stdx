/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2026. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.chir

import std.collection.ArrayList
import std.unittest.*
import std.unittest.testmacro.*

private func appendEntry(pkg: Package, returnType: Type): CHIRBuilder {
    let fn = pkg.addFunction(FuncType.get([IntType.getInt64()], returnType), "f", "f", pkg.name)
    let body = fn.addBody()
    let entry = body.appendBlock()
    body.setEntryBlock(entry)
    CHIRBuilder(entry)
}

private func reload(pkg: Package): Package {
    let (pointer, length) = serializePackage(pkg)
    try {
        deserializePackage(pointer, length)
    } finally {
        unsafe { freeSerializedMemory() }
    }
}

private func bytesOf(pkg: Package): Array<UInt8> {
    let (pointer, length) = serializePackage(pkg)
    try {
        Array<UInt8>(length) { i => unsafe { pointer.read(i) } }
    } finally {
        unsafe { freeSerializedMemory() }
    }
}

private func decode(bytes: Array<UInt8>): Package {
    unsafe {
        let handle = acquireArrayRawData(bytes)
        try {
            deserializePackage(handle.pointer, bytes.size)
        } finally {
            releaseArrayRawData(handle)
        }
    }
}

@Test
class DeserializePackageTest {
    @TestCase
    func voidTypeSurvivesRoundTrip(): Unit {
        let pkg = Package("void_test", AccessLevel.Public)
        appendEntry(pkg, VoidType.get()).createExit()
        pkg.addGlobalVar(CPointerType.get(VoidType.get()), "p", "p", "void_test")

        let decoded = reload(pkg)
        let result = decoded.functions[0].funcType.returnType
        @Expect(result is VoidType)
        @Expect(result.toString(), "Void")
        let pointers = decoded.globalVars[0].ty.typeArgs
        @Expect(pointers.size, 1)
        @Expect(reload(decoded).functions[0].funcType.returnType is VoidType)
    }

    @TestCase
    func missingOperandsAreMalformed(): Unit {
        let int64 = IntType.getInt64()
        let one = IntLiteral.get(int64, UInt64(1))
        let expressions: Array<(String, (CHIRBuilder, Value, Block) -> Expression)> = [
            ("Load", {builder, location, _ => builder.createLoad(location)}),
            ("Store", {builder, location, _ => builder.createStore(one, location)}),
            ("Debug", {builder, location, _ => builder.createDebug(location, "x")}),
            ("Add", {builder, _, _ => builder.createBinaryAdd(one, one, OverflowStrategy.Throwing)}),
            ("Neg", {builder, _, _ => builder.createUnaryNeg(one, OverflowStrategy.Throwing)}),
            ("NumericCast", {builder, _, _ => builder.createNumericCast(one, int64, OverflowStrategy.Throwing)}),
            ("Branch", {builder, _, next => builder.createBranch(one, next, next)}),
            ("GoTo", {builder, _, next => builder.createGoTo(next)}),
            ("MultiBranch", {builder, _, next =>
                builder.createMultiBranch(one, next, ArrayList<Block>([next]), ArrayList<UInt64>([1]))}),
            ("RaiseException", {builder, location, _ => builder.createRaiseException(location)})
        ]
        let unexpected = ArrayList<String>()
        for ((name, create) in expressions) {
            for (truncated in [false, true]) {
                let pkg = Package("operand_test", AccessLevel.Public)
                let builder = appendEntry(pkg, UnitType.get())
                let next = pkg.functions[0].body.getOrThrow().appendBlock()
                let location = builder.createAllocate(int64).result
                let expression = create(builder, location, next)
                if (truncated) {
                    expression._operands.clear()
                }
                try {
                    reload(pkg)
                    if (truncated) { unexpected.add("${name} without operands was accepted") }
                } catch (e: CHIRException) {
                    if (!truncated) { unexpected.add("${name}: ${e}") }
                } catch (e: Exception) {
                    unexpected.add("${name}: ${e}")
                }
            }
        }
        @Expect(unexpected.toArray(), Array<String>())
    }

    @TestCase
    func corruptedBytesNeverEscapeAsAnotherException(): Unit {
        let pkg = Package("corrupt_test", AccessLevel.Public)
        let int64 = IntType.getInt64()
        let one = IntLiteral.get(int64, UInt64(1))
        pkg.addGlobalVar(CPointerType.get(CPointerType.get(int64)), "p", "p", "corrupt_test")
        let builder = appendEntry(pkg, UnitType.get())
        let location = builder.createAllocate(int64).result
        builder.createStore(one, location)
        builder.createBinaryAdd(one, one, OverflowStrategy.Throwing)
        builder.createExit()

        let bytes = bytesOf(pkg)
        @Expect(decode(bytes).functions.size, 1)
        let unexpected = ArrayList<String>()
        var selfReferences = 0
        for (i in 0..bytes.size) {
            let original = bytes[i]
            for (mask in [0x01u8, 0x02u8, 0x03u8, 0x80u8, 0xFFu8]) {
                bytes[i] = original ^ mask
                try {
                    decode(bytes)
                } catch (e: CHIRException) {
                    if (e.message.contains("refers to itself")) {
                        selfReferences++
                    }
                } catch (e: Exception) {
                    unexpected.add("byte ${i} ^ ${mask}: ${e}")
                }
            }
            bytes[i] = original
        }
        @Expect(unexpected.toArray(), Array<String>())
        @Expect(selfReferences > 0)
    }
}

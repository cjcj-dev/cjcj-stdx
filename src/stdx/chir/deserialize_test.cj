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

    @TestCase
    func invalidRuneLiteralIsRejectedAsCHIRException(): Unit {
        func buildRunePkg(code: UInt32): Array<UInt8> {
            let b = CHIRWireBuilder()
            let name = b.createString("rune_test")
            let empty = b.createString("")
            let runeTy = CHIRFormat_Type.createType(b, CHIRFormat_CHIRTypeKind.CHIRTypeKind_RUNE, 0, 0)
            let typesType = b.createByteVector([EnumCHIRFormat_TypeElemValues(CHIRFormat_TypeElem.TypeElem_TYPE)])
            let types = b.createVectorOfTables([runeTy])

            let litBase = CHIRFormat_Base.createBase(b, 0, 0, 0, 0, 0)
            let litVal = CHIRFormat_Value.createValue(b, litBase, 1, empty, CHIRFormat_ValueKind.ValueKind_LITERAL)
            let lit = CHIRFormat_LiteralValue.createLiteralValue(b, litVal, CHIRFormat_ConstantValueKind.ConstantValueKind_RUNE)
            let runeLit = CHIRFormat_RuneLiteral.createRuneLiteral(b, lit, code)

            let gvBase = CHIRFormat_Base.createBase(b, 0, 0, 0, 0, 0)
            let gvVal = CHIRFormat_Value.createValue(b, gvBase, 1, name, CHIRFormat_ValueKind.ValueKind_GLOBALVAR)
            let gvGlob = CHIRFormat_GlobalValue.createGlobalValue(b, gvVal, name, name, name, 0, 0, 0)
            let gv = CHIRFormat_GlobalVar.createGlobalVar(b, gvGlob, 1)

            let valuesType = b.createByteVector([
                EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_RUNELITERAL),
                EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_GLOBALVAR)
            ])
            let values = b.createVectorOfTables([runeLit, gv])

            let pkg = CHIRFormat_CHIRPackage.createCHIRPackage(
                b, name, empty, CHIRFormat_PackageAccessLevel.PackageAccessLevel_PUBLIC,
                typesType, types, valuesType, values, 0, 0, 0, 0, 0,
                CHIRFormat_Phase.Phase_RAW, 0, 0)
            b.finish(pkg)
        }

        // Valid boundary scalar values decode cleanly.
        for (code in [0u32, 0xD7FFu32, 0xE000u32, 0x10FFFFu32]) {
            let pkg = decode(buildRunePkg(code))
            let lit = (pkg.globalVars[0].initializer.getOrThrow() as RuneLiteral).getOrThrow()
            @Expect(UInt32(lit.value), code)
        }
        // Surrogates and values above U+10FFFF are rejected with CHIRException.
        for (code in [0xD800u32, 0xDFFFu32, 0x110000u32, UInt32.Max]) {
            let _ = @ExpectThrows[CHIRException](decode(buildRunePkg(code)))
        }
    }

    @TestCase
    func negativeAnnotationIndicesAreRejectedAsCHIRException(): Unit {
        func buildAnnoPkg(isEnumCase: Bool, rawValue: Int64): Array<UInt8> {
            let b = CHIRWireBuilder()
            let name = b.createString("anno_test")
            let empty = b.createString("")
            let intTy = CHIRFormat_Type.createType(b, CHIRFormat_CHIRTypeKind.CHIRTypeKind_INT64, 0, 0)
            let typesType = b.createByteVector([EnumCHIRFormat_TypeElemValues(CHIRFormat_TypeElem.TypeElem_TYPE)])
            let types = b.createVectorOfTables([intTy])

            let (annoKind, annoOff) = if (isEnumCase) {
                (EnumCHIRFormat_AnnotationValues(CHIRFormat_Annotation.Annotation_ENUMCASEINDEX),
                    CHIRFormat_EnumCaseIndex.createEnumCaseIndex(b, rawValue))
            } else {
                (EnumCHIRFormat_AnnotationValues(CHIRFormat_Annotation.Annotation_VIRMETHODOFFSET),
                    CHIRFormat_VirMethodOffset.createVirMethodOffset(b, rawValue))
            }
            let annosType = b.createByteVector([annoKind])
            let annos = b.createVectorOfTables([annoOff])
            let gvBase = CHIRFormat_Base.createBase(b, annosType, annos, 0, 0, 0)
            let gvVal = CHIRFormat_Value.createValue(b, gvBase, 1, name, CHIRFormat_ValueKind.ValueKind_GLOBALVAR)
            let gvGlob = CHIRFormat_GlobalValue.createGlobalValue(b, gvVal, name, name, name, 0, 0, 0)
            let gv = CHIRFormat_GlobalVar.createGlobalVar(b, gvGlob, 0)

            let valuesType = b.createByteVector([EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_GLOBALVAR)])
            let values = b.createVectorOfTables([gv])

            let pkg = CHIRFormat_CHIRPackage.createCHIRPackage(
                b, name, empty, CHIRFormat_PackageAccessLevel.PackageAccessLevel_PUBLIC,
                typesType, types, valuesType, values, 0, 0, 0, 0, 0,
                CHIRFormat_Phase.Phase_RAW, 0, 0)
            b.finish(pkg)
        }

        for (isEnumCase in [true, false]) {
            // -1 (sentinel for absent) and non-negative values decode cleanly.
            let _ = decode(buildAnnoPkg(isEnumCase, -1))
            let _ = decode(buildAnnoPkg(isEnumCase, 0))
            let _ = decode(buildAnnoPkg(isEnumCase, 5))
            // Values below -1 must be rejected as CHIRException, not OverflowException.
            let _ = @ExpectThrows[CHIRException](decode(buildAnnoPkg(isEnumCase, -2)))
            let _ = @ExpectThrows[CHIRException](decode(buildAnnoPkg(isEnumCase, Int64.Min)))
        }
    }

    @TestCase
    func localVarOnResultlessExpressionIsRejectedAsCHIRException(): Unit {
        let b = CHIRWireBuilder()
        let name = b.createString("lv_test")
        let empty = b.createString("")
        let unitTy = CHIRFormat_Type.createType(b, CHIRFormat_CHIRTypeKind.CHIRTypeKind_UNIT, 0, 0)
        let funcArgTys = b.createUInt32Vector([1])
        let funcTyBase = CHIRFormat_Type.createType(b, CHIRFormat_CHIRTypeKind.CHIRTypeKind_FUNC, funcArgTys, 0)
        let funcTy = CHIRFormat_FuncType.createFuncType(b, funcTyBase, false, false)
        let typesType = b.createByteVector([
            EnumCHIRFormat_TypeElemValues(CHIRFormat_TypeElem.TypeElem_TYPE),
            EnumCHIRFormat_TypeElemValues(CHIRFormat_TypeElem.TypeElem_FUNCTYPE)
        ])
        let types = b.createVectorOfTables([unitTy, funcTy])

        let fnBase = CHIRFormat_Base.createBase(b, 0, 0, 0, 0, 0)
        let fnVal = CHIRFormat_Value.createValue(b, fnBase, 2, name, CHIRFormat_ValueKind.ValueKind_FUNC)
        let fnGlob = CHIRFormat_GlobalValue.createGlobalValue(b, fnVal, name, name, name, 0, 0, 0)
        let fn = CHIRFormat_Function.createFunction(
            b, fnGlob, 0, CHIRFormat_FuncKind.FuncKind_DEFAULT, false, false, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0)

        let bgBase = CHIRFormat_Base.createBase(b, 0, 0, 0, 0, 0)
        let bgVal = CHIRFormat_Value.createValue(b, bgBase, 1, empty, CHIRFormat_ValueKind.ValueKind_BLOCK_GROUP)
        let bgBlocks = b.createUInt32Vector([3])
        let bg = CHIRFormat_BlockGroup.createBlockGroup(b, bgVal, 3, bgBlocks, 1, 0)

        let blkBase = CHIRFormat_Base.createBase(b, 0, 0, 0, 0, 0)
        let blkVal = CHIRFormat_Value.createValue(b, blkBase, 1, empty, CHIRFormat_ValueKind.ValueKind_BLOCK)
        let blkExprs = b.createUInt32Vector([1])
        let blk = CHIRFormat_Block.createBlock(b, blkVal, 2, blkExprs, 0, false, 0)

        let lvBase = CHIRFormat_Base.createBase(b, 0, 0, 0, 0, 0)
        let lvVal = CHIRFormat_Value.createValue(b, lvBase, 1, empty, CHIRFormat_ValueKind.ValueKind_LOCALVAR)
        let lv = CHIRFormat_LocalVar.createLocalVar(b, lvVal, 1, false, empty)

        let valuesType = b.createByteVector([
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_FUNCTION),
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_BLOCKGROUP),
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_BLOCK),
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_LOCALVAR)
        ])
        let values = b.createVectorOfTables([fn, bg, blk, lv])

        let exitBase = CHIRFormat_Base.createBase(b, 0, 0, 0, 0, 0)
        let exitExpr = CHIRFormat_Expression.createExpression(
            b, exitBase, CHIRFormat_CHIRExprKind.CHIRExprKind_EXIT, 0, 0, 3, 0, 0)
        let exprsType = b.createByteVector([EnumCHIRFormat_ExpressionElemValues(CHIRFormat_ExpressionElem.ExpressionElem_EXPRESSION)])
        let exprs = b.createVectorOfTables([exitExpr])

        let pkg = CHIRFormat_CHIRPackage.createCHIRPackage(
            b, name, empty, CHIRFormat_PackageAccessLevel.PackageAccessLevel_PUBLIC,
            typesType, types, valuesType, values, exprsType, exprs, 0, 0, 0,
            CHIRFormat_Phase.Phase_RAW, 0, 0)
        let _ = @ExpectThrows[CHIRException](decode(b.finish(pkg)))
    }

    @TestCase
    func resultlessLambdaParameterAndHostParamAreRejectedAsCHIRException(): Unit {
        // Case 1: Parameter owned by a Lambda whose resultTy is 0.
        let b1 = CHIRWireBuilder()
        let name1 = b1.createString("lam_param_test")
        let empty1 = b1.createString("")
        let unitTy1 = CHIRFormat_Type.createType(b1, CHIRFormat_CHIRTypeKind.CHIRTypeKind_UNIT, 0, 0)
        let funcArgTys1 = b1.createUInt32Vector([1])
        let funcTyBase1 = CHIRFormat_Type.createType(b1, CHIRFormat_CHIRTypeKind.CHIRTypeKind_FUNC, funcArgTys1, 0)
        let funcTy1 = CHIRFormat_FuncType.createFuncType(b1, funcTyBase1, false, false)
        let typesType1 = b1.createByteVector([
            EnumCHIRFormat_TypeElemValues(CHIRFormat_TypeElem.TypeElem_TYPE),
            EnumCHIRFormat_TypeElemValues(CHIRFormat_TypeElem.TypeElem_FUNCTYPE)
        ])
        let types1 = b1.createVectorOfTables([unitTy1, funcTy1])

        let fnBase1 = CHIRFormat_Base.createBase(b1, 0, 0, 0, 0, 0)
        let fnVal1 = CHIRFormat_Value.createValue(b1, fnBase1, 2, name1, CHIRFormat_ValueKind.ValueKind_FUNC)
        let fnGlob1 = CHIRFormat_GlobalValue.createGlobalValue(b1, fnVal1, name1, name1, name1, 0, 0, 0)
        let fn1 = CHIRFormat_Function.createFunction(
            b1, fnGlob1, 0, CHIRFormat_FuncKind.FuncKind_DEFAULT, false, false, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0)

        let bgBase1 = CHIRFormat_Base.createBase(b1, 0, 0, 0, 0, 0)
        let bgVal1 = CHIRFormat_Value.createValue(b1, bgBase1, 1, empty1, CHIRFormat_ValueKind.ValueKind_BLOCK_GROUP)
        let bg1 = CHIRFormat_BlockGroup.createBlockGroup(b1, bgVal1, 3, b1.createUInt32Vector([3]), 1, 0)

        let blkBase1 = CHIRFormat_Base.createBase(b1, 0, 0, 0, 0, 0)
        let blkVal1 = CHIRFormat_Value.createValue(b1, blkBase1, 1, empty1, CHIRFormat_ValueKind.ValueKind_BLOCK)
        let blk1 = CHIRFormat_Block.createBlock(b1, blkVal1, 2, b1.createUInt32Vector([1]), 0, false, 0)

        let paramBase1 = CHIRFormat_Base.createBase(b1, 0, 0, 0, 0, 0)
        let paramVal1 = CHIRFormat_Value.createValue(b1, paramBase1, 1, empty1, CHIRFormat_ValueKind.ValueKind_PARAMETER)
        let param1 = CHIRFormat_Parameter.createParameter(b1, paramVal1, 0, 1, empty1, 0, 0)

        let valuesType1 = b1.createByteVector([
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_FUNCTION),
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_BLOCKGROUP),
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_BLOCK),
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_PARAMETER)
        ])
        let values1 = b1.createVectorOfTables([fn1, bg1, blk1, param1])

        let lamBase1 = CHIRFormat_Base.createBase(b1, 0, 0, 0, 0, 0)
        let lamExprBase1 = CHIRFormat_Expression.createExpression(
            b1, lamBase1, CHIRFormat_CHIRExprKind.CHIRExprKind_LAMBDA, 0, 0, 3, 0, 0)
        let lam1 = CHIRFormat_Lambda.createLambda(
            b1, lamExprBase1, 2, false, name1, name1, b1.createUInt32Vector([4]), 0, 0, 0, false, 0, 0)
        let exprsType1 = b1.createByteVector([EnumCHIRFormat_ExpressionElemValues(CHIRFormat_ExpressionElem.ExpressionElem_LAMBDA)])
        let exprs1 = b1.createVectorOfTables([lam1])

        let pkg1 = CHIRFormat_CHIRPackage.createCHIRPackage(
            b1, name1, empty1, CHIRFormat_PackageAccessLevel.PackageAccessLevel_PUBLIC,
            typesType1, types1, valuesType1, values1, exprsType1, exprs1, 0, 0, 0,
            CHIRFormat_Phase.Phase_RAW, 0, 0)
        let _ = @ExpectThrows[CHIRException](decode(b1.finish(pkg1)))

        // Case 2: Lambda with paramDftValHostParam whose own resultTy is 0.
        let b2 = CHIRWireBuilder()
        let name2 = b2.createString("lam_host_test")
        let empty2 = b2.createString("")
        let unitTy2 = CHIRFormat_Type.createType(b2, CHIRFormat_CHIRTypeKind.CHIRTypeKind_UNIT, 0, 0)
        let funcArgTys2 = b2.createUInt32Vector([1])
        let funcTyBase2 = CHIRFormat_Type.createType(b2, CHIRFormat_CHIRTypeKind.CHIRTypeKind_FUNC, funcArgTys2, 0)
        let funcTy2 = CHIRFormat_FuncType.createFuncType(b2, funcTyBase2, false, false)
        let typesType2 = b2.createByteVector([
            EnumCHIRFormat_TypeElemValues(CHIRFormat_TypeElem.TypeElem_TYPE),
            EnumCHIRFormat_TypeElemValues(CHIRFormat_TypeElem.TypeElem_FUNCTYPE)
        ])
        let types2 = b2.createVectorOfTables([unitTy2, funcTy2])

        let fnBase2 = CHIRFormat_Base.createBase(b2, 0, 0, 0, 0, 0)
        let fnVal2 = CHIRFormat_Value.createValue(b2, fnBase2, 2, name2, CHIRFormat_ValueKind.ValueKind_FUNC)
        let fnGlob2 = CHIRFormat_GlobalValue.createGlobalValue(b2, fnVal2, name2, name2, name2, 0, 0, 0)
        let fn2 = CHIRFormat_Function.createFunction(
            b2, fnGlob2, 0, CHIRFormat_FuncKind.FuncKind_DEFAULT, false, false, 0, 0, 0, 2,
            b2.createUInt32Vector([4]), 0, 0, 0, 0, 0, 0)

        let bgBase2 = CHIRFormat_Base.createBase(b2, 0, 0, 0, 0, 0)
        let bgVal2 = CHIRFormat_Value.createValue(b2, bgBase2, 1, empty2, CHIRFormat_ValueKind.ValueKind_BLOCK_GROUP)
        let bg2 = CHIRFormat_BlockGroup.createBlockGroup(b2, bgVal2, 3, b2.createUInt32Vector([3]), 1, 0)

        let blkBase2 = CHIRFormat_Base.createBase(b2, 0, 0, 0, 0, 0)
        let blkVal2 = CHIRFormat_Value.createValue(b2, blkBase2, 1, empty2, CHIRFormat_ValueKind.ValueKind_BLOCK)
        let blk2 = CHIRFormat_Block.createBlock(b2, blkVal2, 2, b2.createUInt32Vector([1, 2]), 0, false, 0)

        let paramBase2 = CHIRFormat_Base.createBase(b2, 0, 0, 0, 0, 0)
        let paramVal2 = CHIRFormat_Value.createValue(b2, paramBase2, 1, empty2, CHIRFormat_ValueKind.ValueKind_PARAMETER)
        let param2 = CHIRFormat_Parameter.createParameter(b2, paramVal2, 1, 0, empty2, 0, 0)

        let lvBase2 = CHIRFormat_Base.createBase(b2, 0, 0, 0, 0, 0)
        let lvVal2 = CHIRFormat_Value.createValue(b2, lvBase2, 1, empty2, CHIRFormat_ValueKind.ValueKind_LOCALVAR)
        let lv2 = CHIRFormat_LocalVar.createLocalVar(b2, lvVal2, 2, true, empty2)

        let valuesType2 = b2.createByteVector([
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_FUNCTION),
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_BLOCKGROUP),
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_BLOCK),
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_PARAMETER),
            EnumCHIRFormat_ValueElemValues(CHIRFormat_ValueElem.ValueElem_LOCALVAR)
        ])
        let values2 = b2.createVectorOfTables([fn2, bg2, blk2, param2, lv2])

        let lamBase2 = CHIRFormat_Base.createBase(b2, 0, 0, 0, 0, 0)
        let lamExprBase2 = CHIRFormat_Expression.createExpression(
            b2, lamBase2, CHIRFormat_CHIRExprKind.CHIRExprKind_LAMBDA, 0, 0, 3, 0, 0)
        let lam2 = CHIRFormat_Lambda.createLambda(
            b2, lamExprBase2, 2, false, name2, name2, 0, 0, 0, 5, false, 4, 0)
        let retBase2 = CHIRFormat_Base.createBase(b2, 0, 0, 0, 0, 0)
        let retExpr2 = CHIRFormat_Expression.createExpression(
            b2, retBase2, CHIRFormat_CHIRExprKind.CHIRExprKind_GETEXCEPTION, 0, 0, 3, 5, 1)
        let exprsType2 = b2.createByteVector([
            EnumCHIRFormat_ExpressionElemValues(CHIRFormat_ExpressionElem.ExpressionElem_LAMBDA),
            EnumCHIRFormat_ExpressionElemValues(CHIRFormat_ExpressionElem.ExpressionElem_EXPRESSION)
        ])
        let exprs2 = b2.createVectorOfTables([lam2, retExpr2])

        let pkg2 = CHIRFormat_CHIRPackage.createCHIRPackage(
            b2, name2, empty2, CHIRFormat_PackageAccessLevel.PackageAccessLevel_PUBLIC,
            typesType2, types2, valuesType2, values2, exprsType2, exprs2, 0, 0, 0,
            CHIRFormat_Phase.Phase_RAW, 0, 0)
        let _ = @ExpectThrows[CHIRException](decode(b2.finish(pkg2)))
    }
}

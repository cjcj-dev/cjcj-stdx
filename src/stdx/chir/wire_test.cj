/*
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.chir

import std.unittest.*
import std.unittest.testmacro.*

// Independent of the writer: a short vtable with only name and access level.
private func minimalPackage(): Array<UInt8> {
    [20, 0, 0, 0, 67, 82, 48, 49,
     10, 0, 12, 0, 8, 0, 0, 0, 4, 0, 0, 0,
     12, 0, 0, 0, 3, 0, 0, 0, 4, 0, 0, 0,
     3, 0, 0, 0, 97, 98, 99, 0]
}

private func decodeWire(bytes: Array<UInt8>): Package {
    let data = unsafe { acquireArrayRawData(bytes) }
    try {
        return deserializePackage(data.pointer, bytes.size)
    } finally {
        unsafe { releaseArrayRawData(data) }
    }
}

@Test
class CHIRWireTest {
    @TestCase
    func scalarVectorWithHighBytes(): Unit {
        let builder = CHIRWireBuilder()
        let words: Array<UInt32> = [0x80abcdef, 0x00ff1234, 0, UInt32.Max]
        let items = builder.createUInt32Vector(words)
        builder.beginTable(1)
        builder.offset(0, items)
        let table = CHIRWireTable.root(builder.finish(builder.endTable()))
        @Expect(table.scalars(0, 4, { v => UInt32(v) }) == words)
    }

    @TestCase
    func shortVtableAndRoundTrip(): Unit {
        let pkg = decodeWire(minimalPackage())
        @Expect(pkg.name, "abc")
        @Expect(pkg.accessLevel, AccessLevel.Public)
        pkg._moduleAsm.add("first")
        pkg._moduleAsm.add("second")
        let ty = FloatType.getFloat64()
        let gv = pkg.addGlobalVar(ty, "zero", "zero", pkg.name)
        gv.setInitializer(FloatLiteral.get(ty, -0.0))
        let (pointer, length) = serializePackage(pkg)
        try {
            let id = Array<UInt8>(4, { i => unsafe { pointer.read(4 + i) } })
            @Expect(String.fromUtf8(id), "CR01")
            let decoded = deserializePackage(pointer, length)
            @Expect(decoded.name, pkg.name)
            @Expect(decoded._moduleAsm.toArray() == pkg._moduleAsm.toArray())
            let literal = (decoded.globalVars[0].initializer.getOrThrow() as FloatLiteral).getOrThrow()
            @Expect(literal.value.toBits(), (-0.0).toBits())
        } finally {
            unsafe { freeSerializedMemory() }
        }
    }

    @TestCase
    func scalarWidthsAndDefaults(): Unit {
        let builder = CHIRWireBuilder()
        let scope: Array<Int32> = [Int32.Min, -1, 0, Int32.Max]
        let path: Array<UInt64> = [0, 1, UInt64.Max]
        let scopeOffset = builder.createInt32Vector(scope)
        let pathOffset = builder.createUInt64Vector(path)
        let index = CHIRFormat_EnumCaseIndex.createEnumCaseIndex(builder, Int64.Min)
        builder.beginTable(3)
        builder.offset(0, scopeOffset)
        builder.offset(1, pathOffset)
        builder.offset(2, index)
        let table = CHIRWireTable.root(builder.finish(builder.endTable()))
        @Expect(table.scalars(0, 4, { v => chirInt32(v) }) == scope)
        @Expect(table.scalars(1, 8, { v => v }) == path)
        @Expect(CHIRFormat_EnumCaseIndex(table.child(2).getOrThrow()).GetIndex(), Int64.Min)

        let empty = CHIRWireBuilder()
        empty.beginTable(0)
        let defaults = CHIRWireTable.root(empty.finish(empty.endTable()))
        @Expect(CHIRFormat_NeedCheckCast(defaults).GetNeed())
        @Expect(CHIRFormat_EnumCaseIndex(defaults).GetIndex(), -1)
        @Expect(CHIRFormat_FloatLiteral(defaults).GetVal(), 1.0)
        @Expect(CHIRFormat_MultiBranch(defaults).GetSourceExpr().bits(), 9u64)
    }

    @TestCase
    func readsSharedVtableAfterObject(): Unit {
        // Vtables can be deduplicated. This one lies 12 bytes after the table.
        let bytes: Array<UInt8> = [8, 0, 0, 0, 67, 82, 48, 49,
            244, 255, 255, 255, 3, 0, 0, 0, 16, 0, 0, 0,
            10, 0, 12, 0, 8, 0, 0, 0, 4, 0, 0, 0,
            3, 0, 0, 0, 97, 98, 99, 0]
        @Expect(decodeWire(bytes).name, "abc")

        // Same field starts as a pair of UInt32s, but the second field is UInt64.
        let shared: Array<UInt8> = [8, 0, 0, 0, 67, 82, 48, 49,
            240, 255, 255, 255, 0, 0, 0, 0, 60, 0, 0, 0, 1, 0, 0, 0,
            8, 0, 12, 0, 4, 0, 8, 0]
        @Expect(CHIRFormat_IntLiteral(CHIRWireTable.root(shared)).GetVal(), 0x10000003cu64)
    }

    @TestCase
    func rejectsUnpairedTypeTags(): Unit {
        let builder = CHIRWireBuilder()
        let name = builder.createString("sample")
        let tags = builder.createByteVector([1])
        builder.beginTable(4)
        builder.offset(0, name)
        builder.scalar(2, 3, 1)
        builder.offset(3, tags)
        let bytes = builder.finish(builder.endTable())
        let _ = @ExpectThrows[CHIRException](decodeWire(bytes))
    }

    @TestCase
    func rejectsWrongIdentifier(): Unit {
        let bytes = minimalPackage()
        bytes[7] = 50
        let _ = @ExpectThrows[CHIRException](decodeWire(bytes))
    }

    @TestCase
    func rejectsInvalidOffsetsAndLengths(): Unit {
        for (length in [1, 7, 18, 31, 39]) {
            let _ = @ExpectThrows[CHIRException](decodeWire(minimalPackage()[0..length]))
        }
        // Root, vtable, object, field, string offset, length, UTF-8 and terminator.
        for (index in [3, 9, 10, 12, 31, 35, 36, 39]) {
            let bytes = minimalPackage()
            bytes[index] = if (index == 10) { 4u8 } else { 255u8 }
            let _ = @ExpectThrows[CHIRException](decodeWire(bytes))
        }
    }
}

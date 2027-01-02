/*
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.chir

// FlatBuffers uses signed 32-bit displacements to shared vtables. Do arithmetic
// in Int64, including the size checks before allocating vectors or strings.
const MAX_CHIR_BYTES: Int64 = 0x7fffffff
private const CHIR_FILE_IDENTIFIER = "CR01"

// Reinterpret two's-complement bits only at the wire boundary.
@OverflowWrapping
func chirInt32(bits: UInt64): Int32 { Int32(bits) }

@OverflowWrapping
func chirInt64(bits: UInt64): Int64 { Int64(bits) }

@OverflowWrapping
func chirBits(value: Int64): UInt64 { UInt64(value) }

@OverflowWrapping
private func chirBits(value: Int32): UInt32 { UInt32(value) }

private func checkSpan(data: Array<UInt8>, pos: Int64, size: Int64): Unit {
    if (pos < 0 || pos > data.size - size) {
        throw CHIRException("CHIR field outside buffer at ${pos} (size ${size})")
    }
}

private func readWord(data: Array<UInt8>, pos: Int64, width: Int64): UInt64 {
    checkSpan(data, pos, width)
    var bits = 0u64
    for (i in 0..width) {
        bits |= UInt64(data[pos + i]) << (8 * i)
    }
    bits
}

private func followOffset(data: Array<UInt8>, pos: Int64): Int64 {
    let offset = Int64(readWord(data, pos, 4))
    if (offset < 4) {
        throw CHIRException("Invalid CHIR relative offset at ${pos}")
    }
    checkSpan(data, pos + offset, 4)
    pos + offset
}

private func readString(data: Array<UInt8>, pos: Int64): String {
    let length = Int64(readWord(data, pos, 4))
    let start = pos + 4
    checkSpan(data, start, length + 1)
    if (data[start + length] != 0) {
        throw CHIRException("Unterminated CHIR string at ${pos}")
    }
    try {
        return String.fromUtf8(data[start..start + length])
    } catch (e: IllegalArgumentException) {
        throw CHIRException("Invalid UTF-8 in CHIR string at ${pos}: ${e.message}")
    }
}

struct CHIRWireTable {
    private let data: Array<UInt8>
    private let pos: Int64
    private let vtable: Int64
    private let vsize: Int64
    private let size: Int64

    static func root(data: Array<UInt8>): CHIRWireTable {
        if (data.size < 8 || data[4..8] != CHIR_FILE_IDENTIFIER.toArray()) {
            throw CHIRException("Invalid CHIR file identifier")
        }
        return CHIRWireTable(data, followOffset(data, 0))
    }

    private init(data: Array<UInt8>, pos: Int64) {
        this.data = data
        this.pos = pos
        let vt = pos - Int64(chirInt32(readWord(data, pos, 4)))
        let vtSize = Int64(readWord(data, vt, 2))
        let objSize = Int64(readWord(data, vt + 2, 2))
        if (pos < 8 || vt < 8 || vtSize < 4 || vtSize % 2 != 0 || objSize < 4 ||
            (vt < pos + 4 && pos < vt + vtSize)) {
            throw CHIRException("Invalid CHIR table at ${pos}")
        }
        checkSpan(data, vt, vtSize)
        checkSpan(data, pos, objSize)
        this.vtable = vt
        this.vsize = vtSize
        this.size = objSize
    }

    // A zero vtable entry or a short vtable means the schema default applies.
    private func field(slot: Int64, width: Int64): Int64 {
        let entry = 4 + slot * 2
        if (entry >= vsize) { return 0 }
        let offset = Int64(readWord(data, vtable + entry, 2))
        if (offset == 0) { return 0 }
        // Older writers interned vtables by field offsets alone. A shared
        // vtable's object size can describe a narrower final scalar.
        if (offset < 4 || offset >= size || (pos + offset) % width != 0 ||
            (vtable < pos && offset + width > size) || (vtable > pos && pos + offset + width > vtable)) {
            throw CHIRException("Invalid CHIR field ${slot} at ${pos}")
        }
        checkSpan(data, pos + offset, width)
        pos + offset
    }

    func scalar(slot: Int64, width: Int64, fallback!: UInt64 = 0): UInt64 {
        let at = field(slot, width)
        if (at == 0) { fallback } else { readWord(data, at, width) }
    }

    func stringField(slot: Int64): String {
        let at = field(slot, 4)
        if (at == 0) { "" } else { readString(data, followOffset(data, at)) }
    }

    func child(slot: Int64): ?CHIRWireTable {
        let at = field(slot, 4)
        if (at == 0) { None } else { CHIRWireTable(data, followOffset(data, at)) }
    }

    private func vector(slot: Int64, stride: Int64): (Int64, Int64) {
        let at = field(slot, 4)
        if (at == 0) { return (0, 0) }
        let start = followOffset(data, at)
        let count = Int64(readWord(data, start, 4))
        checkSpan(data, start + 4, count * stride)
        (start + 4, count)
    }

    func scalars<T>(slot: Int64, width: Int64, decode: (UInt64) -> T): Array<T> {
        let (start, count) = vector(slot, width)
        // The vector span has already been checked. Decode the common
        // 32-bit indices without rechecking the span for each element.
        if (width == 4) {
            let bytes = data
            return Array<T>(count, { i =>
                let at = start + 4 * i
                decode(UInt64(bytes[at]) | (UInt64(bytes[at + 1]) << 8) |
                    (UInt64(bytes[at + 2]) << 16) | (UInt64(bytes[at + 3]) << 24))
            })
        }
        Array<T>(count, { i => decode(readWord(data, start + width * i, width)) })
    }

    func strings(slot: Int64): Array<?String> {
        let (start, count) = vector(slot, 4)
        Array<?String>(count, { i => readString(data, followOffset(data, start + 4 * i)) })
    }

    func tables<T>(slot: Int64, decode: (CHIRWireTable) -> T): Array<?T> {
        let (start, count) = vector(slot, 4)
        Array<?T>(count, { i => decode(CHIRWireTable(data, followOffset(data, start + 4 * i))) })
    }

    // A union vector occupies two slots: one byte per tag and one offset per payload.
    func unionSize(slot: Int64): Int64 {
        let (_, tags) = vector(slot, 1)
        let (_, count) = vector(slot + 1, 4)
        if (tags != count) {
            throw CHIRException("Mismatched CHIR union vectors at ${pos}")
        }
        count
    }

    func tag(slot: Int64, index: UInt32): UInt8 {
        let (start, count) = vector(slot, 1)
        if (Int64(index) >= count) { throw CHIRException("Invalid CHIR union index ${index}") }
        data[start + Int64(index)]
    }

    func arm<T>(slot: Int64, index: UInt32, expected: UInt8, decode: (CHIRWireTable) -> T): ?T {
        if (tag(slot, index) != expected) { return None }
        let (start, count) = vector(slot + 1, 4)
        if (Int64(index) >= count) { throw CHIRException("Missing CHIR union payload ${index}") }
        decode(CHIRWireTable(data, followOffset(data, start + 4 * Int64(index))))
    }
}

// Build from the end. Handles are distances from the end, so growing storage
// never invalidates a child handle. Only offsets written to the wire are relative.
class CHIRWireBuilder {
    private var data = Array<UInt8>(1024, repeat: 0)
    private var used: Int64 = 0
    private var tableStart: Int64 = 0
    private var fields = Array<Int64>()
    private var fieldCount: Int64 = 0

    private func reserve(count: Int64): Int64 {
        let next = used + count
        if (next > MAX_CHIR_BYTES) { throw CHIRException("CHIR buffer exceeds FlatBuffers limit") }
        if (next > data.size) {
            let capacity = min(MAX_CHIR_BYTES, max(data.size * 2, next))
            let larger = Array<UInt8>(capacity, repeat: 0)
            data.copyTo(larger, data.size - used, capacity - used, used)
            data = larger
        }
        used = next
        data.size - used
    }

    private func align(width: Int64, following!: Int64 = 0): Unit {
        reserve((width - (used + following) % width) % width)
    }

    private func prepend(value: UInt64, width: Int64): Unit {
        let start = reserve(width)
        for (i in 0..width) {
            data[start + i] = UInt8((value >> (8 * i)) & 0xff)
        }
    }

    private func relative(target: UInt32): Unit {
        if (target == 0 || Int64(target) > used) { throw CHIRException("Invalid CHIR child offset") }
        prepend(UInt64(used + 4 - Int64(target)), 4)
    }

    func beginTable(count: Int64): Unit {
        tableStart = used
        fieldCount = count
        if (fields.size < count) { fields = Array<Int64>(count, repeat: 0) }
        for (i in 0..count) { fields[i] = 0 }
    }

    func scalar(slot: Int64, bits: UInt64, width: Int64, fallback!: UInt64 = 0): Unit {
        if (bits == fallback) { return }
        align(width)
        prepend(bits, width)
        fields[slot] = used
    }

    func offset(slot: Int64, target: UInt32): Unit {
        if (target == 0) { return }
        align(4)
        relative(target)
        fields[slot] = used
    }

    func endTable(): UInt32 {
        while (fieldCount > 0 && fields[fieldCount - 1] == 0) { fieldCount-- }
        align(4)
        let vsize = 4 + fieldCount * 2
        prepend(UInt64(vsize), 4)
        let table = used
        for (i in 0..fieldCount) {
            let field = fields[fieldCount - i - 1]
            prepend(if (field == 0) { 0u64 } else { UInt64(table - field) }, 2)
        }
        prepend(UInt64(table - tableStart), 2)
        prepend(UInt64(vsize), 2)
        UInt32(table)
    }

    private func vectorLength(count: Int64): UInt32 {
        prepend(UInt64(count), 4)
        UInt32(used)
    }

    func createString(value: String): UInt32 {
        let bytes = value.toArray()
        align(4, following: bytes.size + 1)
        let start = reserve(bytes.size + 1)
        bytes.copyTo(data, 0, start, bytes.size)
        vectorLength(bytes.size)
    }

    func createByteVector(values: Array<UInt8>): UInt32 {
        align(4, following: values.size)
        let start = reserve(values.size)
        values.copyTo(data, 0, start, values.size)
        vectorLength(values.size)
    }

    func createInt32Vector(values: Array<Int32>): UInt32 {
        align(4)
        for (i in 0..values.size) { prepend(UInt64(chirBits(values[values.size - i - 1])), 4) }
        vectorLength(values.size)
    }

    func createUInt32Vector(values: Array<UInt32>): UInt32 {
        align(4)
        for (i in 0..values.size) { prepend(UInt64(values[values.size - i - 1]), 4) }
        vectorLength(values.size)
    }

    func createUInt64Vector(values: Array<UInt64>): UInt32 {
        align(8)
        for (i in 0..values.size) { prepend(values[values.size - i - 1], 8) }
        vectorLength(values.size)
    }

    func createVectorOfTables(values: Array<UInt32>): UInt32 {
        align(4)
        for (i in 0..values.size) { relative(values[values.size - i - 1]) }
        vectorLength(values.size)
    }

    func finish(root: UInt32): Array<UInt8> {
        align(8)
        let start = reserve(4)
        CHIR_FILE_IDENTIFIER.toArray().copyTo(data, 0, start, 4)
        relative(root)
        data[data.size - used..]
    }
}

// Maintainer tool, not a build step. Pass the compiler's schema directory;
// --write refreshes the checked-in bindings, otherwise check for wire drift.
// Attribute bit assignments are checked by tests/chir/check_chir_attributes.py.
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const [directory, mode] = process.argv.slice(2);
if (!directory || (mode && mode !== '--write')) {
    throw new Error('Usage: node chir_format.mjs <compiler-schema-dir> [--write]');
}
const local = name => new URL(name, import.meta.url);
const read = file => readFileSync(file, 'utf8');

// Only the grammar used by StdxChirFormat is supported. Reject new constructs
// rather than silently assigning different field numbers or enum values.
const schema = read(join(directory, 'StdxChirFormat.fbs')).replace(/\/\/[^\n]*/g, '');
const tokens = schema.match(/"\w+"|-?\d+\.\d+|-?\w+|\S/g);
let cursor = 0;
function accept(token) {
    if (tokens[cursor] !== token) return false;
    cursor++;
    return true;
}
function take(expected) {
    const token = tokens[cursor++];
    if (!token || (expected && token !== expected)) throw new Error(`Expected ${expected}, got ${token}`);
    return token;
}
const enums = new Map();
const tables = new Map();
take('namespace'); take('CHIRFormat'); take(';');
take('file_identifier'); take('"CR01"'); take(';');
while (!accept('root_type')) {
    const kind = take();
    const name = take();
    if (kind === 'table') {
        const fields = [];
        take('{');
        while (!accept('}')) {
            const field = take();
            take(':');
            const vector = accept('[');
            const type = take();
            if (vector) take(']');
            if (accept('(')) {
                if (!accept('shared')) take('required');
                take(')');
            }
            const value = accept('=') ? take() : undefined;
            take(';');
            fields.push({ field, vector, type, value });
        }
        tables.set(name, fields);
    } else {
        const union = kind === 'union';
        if (!union && kind !== 'enum') throw new Error(`Unexpected ${kind}`);
        if (!union) take(':');
        const repr = union ? 'uint8' : take();
        const arms = union ? [['NONE']] : [];
        take('{');
        while (!accept('}')) {
            const tag = take();
            arms.push([tag, union && accept(':') ? take() : tag]);
            if (!accept(',')) { take('}'); break; }
        }
        enums.set(name, { union, repr, arms });
    }
}
take('CHIRPackage'); take(';');
if (cursor !== tokens.length) throw new Error('Trailing schema declarations');

const lines = [`// Internal bindings for StdxChirFormat.fbs. Refresh with chir_format.mjs.
package stdx.chir`];
const emit = line => lines.push(line);
const cap = s => s[0].toUpperCase() + s.slice(1);
const cj = name => `CHIRFormat_${name}`;
const widths = { uint8: 1, uint16: 2, int16: 2, uint32: 4, int32: 4, uint64: 8, ulong: 8, int64: 8, double: 8, bool: 1 };
const types = { uint8: 'UInt8', uint32: 'UInt32', int32: 'Int32', uint64: 'UInt64', ulong: 'UInt64',
    int64: 'Int64', double: 'Float64', bool: 'Bool' };
const tagName = (name, tag) => `${name}_${tag.toUpperCase()}`;

// These fields are written but not consulted when reconstructing the graph.
const writeOnly = new Set(['CHIRPackage.path', 'CHIRPackage.phase', 'CustomTypeDef.customTypeDefID',
    'CustomTypeDef.kind', 'Value.kind', 'LiteralValue.literalKind', 'Expression.resultLocalVar', 'Lambda.body']);
const writeOnlyEnums = new Set(['Phase', 'CustomDefKind', 'ValueKind', 'ConstantValueKind']);
for (const [name, { arms, union }] of enums) {
    const tags = arms.map(([tag]) => tagName(name, tag));
    const result = union ? 'UInt8' : 'UInt64';
    emit(`\nenum ${cj(name)} {\n    ${tags.join(' |\n    ')}`);
    emit(`\n    func bits(): ${result} {\n        match (this) {`);
    tags.forEach((tag, i) => emit(`            case ${tag} => ${i}`));
    emit('        }\n    }');
    if (!writeOnlyEnums.has(name)) {
        emit(`\n    static func decode(bits: ${result}): ${cj(name)} {\n        match (bits) {`);
        tags.forEach((tag, i) => emit(`            case ${i} => ${tag}`));
        emit(`            case _ => throw CHIRException("Invalid ${name}: \${bits}")\n        }\n    }`);
    }
    emit('}');
    if (union) emit(`\nfunc Enum${cj(name)}Values(value: ${cj(name)}): UInt8 { value.bits() }`);
}

function scalar(type, value) {
    const e = enums.get(type);
    const width = widths[e?.repr ?? type];
    if (!width) throw new Error(`Unknown scalar ${type}`);
    let fallback = 0;
    if (e && value) fallback = e.arms.findIndex(([tag]) => tag === value);
    else if (value === 'true') fallback = 1;
    else if (value === '-1') fallback = 'UInt64.Max';
    else if (value === '1.0') fallback = '1.0.toBits()';
    else if (value && value !== 'false' && value !== '0') throw new Error(`Unknown default ${value}`);
    if (fallback === -1) throw new Error(`Unknown ${type}: ${value}`);
    const decode = v => e ? `${cj(type)}.decode(${v})` : type === 'bool' ? `${v} != 0` :
        type === 'int32' || type === 'int64' ? `chir${types[type]}(${v})` :
        type === 'double' ? `Float64.fromBits(${v})` : width === 8 && type !== 'int64' ? v : `${types[type]}(${v})`;
    const encode = v => e ? `${v}.bits()` : type === 'bool' ? `if (${v}) { 1u64 } else { 0u64 }` :
        type === 'int64' ? `chirBits(${v})` : type === 'double' ? `${v}.toBits()` :
        types[type] === 'UInt64' ? v : `UInt64(${v})`;
    return { width, decode, encode, args: fallback ? `${width}, fallback: ${fallback}` : width };
}

for (const [name, fields] of tables) {
    // InlineAsm has no corresponding expression in the stdx graph. Keep its tag.
    if (name === 'InlineAsm') continue;
    emit(`\nstruct ${cj(name)} {\n    private let table: CHIRWireTable`);
    const unions = fields.filter(f => enums.get(f.type)?.union);
    for (const { field } of unions) emit(`    private let ${field}Size: Int64`);
    emit('\n    init(table: CHIRWireTable) {');
    emit('        this.table = table');
    unions.forEach((f, i) => emit(`        this.${f.field}Size = table.unionSize(${fields.indexOf(f) + i})`));
    emit('    }\n');
    const params = ['builder: CHIRWireBuilder'];
    const writes = [];
    let slot = 0;
    for (const { field, vector, type, value } of fields) {
        const getter = `Get${cap(field)}`;
        const param = field === 'type' ? 'typeId' : field;
        const e = enums.get(type);
        const offset = vector || tables.has(type) || type === 'string';
        const t = types[type] ?? cj(type);
        const get = (result, expr) => {
            if (!writeOnly.has(`${name}.${field}`)) emit(`    func ${getter}(): ${result} { ${expr} }`);
        };
        if (e?.union) {
            if (!vector) throw new Error('Expected union vector');
            params.push(`${param}Type: UInt32`);
            writes.push(`builder.offset(${slot}, ${param}Type)`);
            if (name === 'Base' || field === 'values' || field === 'defs') {
                emit(`    func ${getter}Size(): Int64 { ${field}Size }`);
            }
            emit(`    func ${getter}Type(i: UInt32): ${t} {`);
            emit(`        if (Int64(i) >= ${field}Size) { throw CHIRException("Invalid ${field} index: \${i}") }`);
            emit(`        ${t}.decode(table.tag(${slot}, i))\n    }`);
            e.arms.forEach(([tag, arm], i) => {
                if (!i || arm === 'InlineAsm') return;
                emit(`    func ${getter}As${cap(tag)}(i: UInt32): ?${cj(arm)} {\n        table.arm(${slot}, i, ${i}, { child => ${cj(arm)}(child) })\n    }`);
            });
            slot++;
        } else if (type === 'string') {
            if (vector) get('Array<?String>', `table.strings(${slot})`);
            else get('String', `table.stringField(${slot})`);
        } else if (tables.has(type)) {
            if (vector) get(`Array<?${t}>`, `table.tables(${slot}, { child => ${t}(child) })`);
            else get(`?${t}`, `table.child(${slot}).map({ child => ${t}(child) })`);
        } else {
            const s = scalar(type, value);
            if (vector) get(`Array<${t}>`, `table.scalars(${slot}, ${s.width}, { v => ${s.decode('v')} })`);
            else get(t, s.decode(`table.scalar(${slot}, ${s.args})`));
        }
        params.push(`${param}: ${offset ? 'UInt32' : t}`);
        if (offset) writes.push(`builder.offset(${slot}, ${param})`);
        else {
            const s = scalar(type, value);
            writes.push(`builder.scalar(${slot}, ${s.encode(param)}, ${s.args})`);
        }
        slot++;
    }
    emit(`\n    static func create${name}(\n        ${params.join(',\n        ')}\n    ): UInt32 {`);
    emit(`        builder.beginTable(${slot})`);
    for (const write of writes.reverse()) emit(`        ${write}`);
    emit('        return builder.endTable()\n    }\n}');
}
const output = local('chir_format_codec.cj');
const result = lines.join('\n') + '\n';
if (mode === '--write') writeFileSync(output, result);
else if (read(output) !== result) throw new Error('CHIR bindings differ from the compiler schema');

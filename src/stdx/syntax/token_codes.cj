/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

// Token codes follow the declaration order of std.ast.TokenKind.
const TK_DOT: UInt16 = 0
const TK_COMMA: UInt16 = 1
const TK_LPAREN: UInt16 = 2
const TK_RPAREN: UInt16 = 3
const TK_LSQUARE: UInt16 = 4
const TK_RSQUARE: UInt16 = 5
const TK_LCURL: UInt16 = 6
const TK_RCURL: UInt16 = 7
const TK_EXP: UInt16 = 8
const TK_MUL: UInt16 = 9
const TK_MOD: UInt16 = 10
const TK_DIV: UInt16 = 11
const TK_ADD: UInt16 = 12
const TK_SUB: UInt16 = 13
const TK_INCR: UInt16 = 14
const TK_DECR: UInt16 = 15
const TK_AND: UInt16 = 16
const TK_OR: UInt16 = 17
const TK_COALESCING: UInt16 = 18
const TK_PIPELINE: UInt16 = 19
const TK_COMPOSITION: UInt16 = 20
const TK_NOT: UInt16 = 21
const TK_BITAND: UInt16 = 22
const TK_BITOR: UInt16 = 23
const TK_BITXOR: UInt16 = 24
const TK_BITNOT: UInt16 = 25
const TK_LSHIFT: UInt16 = 26
const TK_RSHIFT: UInt16 = 27
const TK_COLON: UInt16 = 28
const TK_SEMI: UInt16 = 29
const TK_ASSIGN: UInt16 = 30
const TK_ADD_ASSIGN: UInt16 = 31
const TK_SUB_ASSIGN: UInt16 = 32
const TK_MUL_ASSIGN: UInt16 = 33
const TK_EXP_ASSIGN: UInt16 = 34
const TK_DIV_ASSIGN: UInt16 = 35
const TK_MOD_ASSIGN: UInt16 = 36
const TK_AND_ASSIGN: UInt16 = 37
const TK_OR_ASSIGN: UInt16 = 38
const TK_BITAND_ASSIGN: UInt16 = 39
const TK_BITOR_ASSIGN: UInt16 = 40
const TK_BITXOR_ASSIGN: UInt16 = 41
const TK_LSHIFT_ASSIGN: UInt16 = 42
const TK_RSHIFT_ASSIGN: UInt16 = 43
const TK_ARROW: UInt16 = 44
const TK_BACKARROW: UInt16 = 45
const TK_DOUBLE_ARROW: UInt16 = 46
const TK_RANGEOP: UInt16 = 47
const TK_CLOSEDRANGEOP: UInt16 = 48
const TK_ELLIPSIS: UInt16 = 49
const TK_HASH: UInt16 = 50
const TK_AT: UInt16 = 51
const TK_QUEST: UInt16 = 52
const TK_LT: UInt16 = 53
const TK_GT: UInt16 = 54
const TK_LE: UInt16 = 55
const TK_GE: UInt16 = 56
const TK_IS: UInt16 = 57
const TK_AS: UInt16 = 58
const TK_NOTEQ: UInt16 = 59
const TK_EQUAL: UInt16 = 60
const TK_WILDCARD: UInt16 = 61
const TK_INT8: UInt16 = 62
const TK_INT16: UInt16 = 63
const TK_INT32: UInt16 = 64
const TK_INT64: UInt16 = 65
const TK_INTNATIVE: UInt16 = 66
const TK_UINT8: UInt16 = 67
const TK_UINT16: UInt16 = 68
const TK_UINT32: UInt16 = 69
const TK_UINT64: UInt16 = 70
const TK_UINTNATIVE: UInt16 = 71
const TK_FLOAT16: UInt16 = 72
const TK_FLOAT32: UInt16 = 73
const TK_FLOAT64: UInt16 = 74
const TK_RUNE: UInt16 = 75
const TK_BOOLEAN: UInt16 = 76
const TK_NOTHING: UInt16 = 77
const TK_UNIT: UInt16 = 78
const TK_STRUCT: UInt16 = 79
const TK_ENUM: UInt16 = 80
const TK_VARRAY: UInt16 = 81
const TK_THISTYPE: UInt16 = 82
const TK_PACKAGE: UInt16 = 83
const TK_IMPORT: UInt16 = 84
const TK_CLASS: UInt16 = 85
const TK_INTERFACE: UInt16 = 86
const TK_FUNC: UInt16 = 87
const TK_MACRO: UInt16 = 88
const TK_QUOTE: UInt16 = 89
const TK_DOLLAR: UInt16 = 90
const TK_LET: UInt16 = 91
const TK_VAR: UInt16 = 92
const TK_CONST: UInt16 = 93
const TK_TYPE: UInt16 = 94
const TK_INIT: UInt16 = 95
const TK_THIS: UInt16 = 96
const TK_SUPER: UInt16 = 97
const TK_IF: UInt16 = 98
const TK_ELSE: UInt16 = 99
const TK_CASE: UInt16 = 100
const TK_TRY: UInt16 = 101
const TK_CATCH: UInt16 = 102
const TK_FINALLY: UInt16 = 103
const TK_FOR: UInt16 = 104
const TK_DO: UInt16 = 105
const TK_WHILE: UInt16 = 106
const TK_THROW: UInt16 = 107
const TK_RETURN: UInt16 = 108
const TK_CONTINUE: UInt16 = 109
const TK_BREAK: UInt16 = 110
const TK_IN: UInt16 = 111
const TK_NOT_IN: UInt16 = 112
const TK_MATCH: UInt16 = 113
const TK_WHERE: UInt16 = 114
const TK_EXTEND: UInt16 = 115
const TK_WITH: UInt16 = 116
const TK_PROP: UInt16 = 117
const TK_STATIC: UInt16 = 118
const TK_PUBLIC: UInt16 = 119
const TK_PRIVATE: UInt16 = 120
const TK_INTERNAL: UInt16 = 121
const TK_PROTECTED: UInt16 = 122
const TK_OVERRIDE: UInt16 = 123
const TK_REDEF: UInt16 = 124
const TK_ABSTRACT: UInt16 = 125
const TK_SEALED: UInt16 = 126
const TK_OPEN: UInt16 = 127
const TK_FOREIGN: UInt16 = 128
const TK_INOUT: UInt16 = 129
const TK_MUT: UInt16 = 130
const TK_UNSAFE: UInt16 = 131
const TK_OPERATOR: UInt16 = 132
const TK_SPAWN: UInt16 = 133
const TK_SYNCHRONIZED: UInt16 = 134
const TK_UPPERBOUND: UInt16 = 135
const TK_MAIN: UInt16 = 136
const TK_IDENTIFIER: UInt16 = 137
const TK_PACKAGE_IDENTIFIER: UInt16 = 138
const TK_INTEGER_LITERAL: UInt16 = 139
const TK_RUNE_BYTE_LITERAL: UInt16 = 140
const TK_FLOAT_LITERAL: UInt16 = 141
const TK_COMMENT: UInt16 = 142
const TK_NL: UInt16 = 143
const TK_END: UInt16 = 144
const TK_SENTINEL: UInt16 = 145
const TK_RUNE_LITERAL: UInt16 = 146
const TK_STRING_LITERAL: UInt16 = 147
const TK_JSTRING_LITERAL: UInt16 = 148
const TK_MULTILINE_STRING: UInt16 = 149
const TK_MULTILINE_RAW_STRING: UInt16 = 150
const TK_BOOL_LITERAL: UInt16 = 151
const TK_UNIT_LITERAL: UInt16 = 152
const TK_DOLLAR_IDENTIFIER: UInt16 = 153
const TK_ANNOTATION: UInt16 = 154
const TK_AT_EXCL: UInt16 = 155
const TK_COMMON: UInt16 = 156
const TK_SPECIFIC: UInt16 = 157
const TK_PERFORM: UInt16 = 158
const TK_RESUME: UInt16 = 159
const TK_THROWING: UInt16 = 160
const TK_HANDLE: UInt16 = 161
const TK_ILLEGAL: UInt16 = 162
const TK_DOUBLE_COLON: UInt16 = 163
const TK_FEATURES: UInt16 = 164
const TK_EXCLAVE: UInt16 = 165
const TK_DEMODE: UInt16 = 166

let TOKEN_TEXTS: Array<String> = [
    ".", ",", "(", ")", "[", "]", "{", "}",
    "**", "*", "%", "/", "+", "-", "++", "--",
    "&&", "||", "??", "|>", "~>", "!", "&", "|",
    "^", "~", "<<", ">>", ":", ";", "=", "+=",
    "-=", "*=", "**=", "/=", "%=", "&&=", "||=", "&=",
    "|=", "^=", "<<=", ">>=", "->", "<-", "=>", "..",
    "..=", "...", "#", "@", "?", "<", ">", "<=",
    ">=", "is", "as", "!=", "==", "_", "Int8", "Int16",
    "Int32", "Int64", "IntNative", "UInt8", "UInt16", "UInt32", "UInt64", "UIntNative",
    "Float16", "Float32", "Float64", "Rune", "Bool", "Nothing", "Unit", "struct",
    "enum", "VArray", "This", "package", "import", "class", "interface", "func",
    "macro", "quote", "\$", "let", "var", "const", "type", "init",
    "this", "super", "if", "else", "case", "try", "catch", "finally",
    "for", "do", "while", "throw", "return", "continue", "break", "in",
    "!in", "match", "where", "extend", "with", "prop", "static", "public",
    "private", "internal", "protected", "override", "redef", "abstract", "sealed", "open",
    "foreign", "inout", "mut", "unsafe", "operator", "spawn", "synchronized", "<:",
    "main", "", "", "", "", "", "", "",
    "", "", "", "", "", "", "", "",
    "", "", "", "@!", "common", "specific", "", "",
    "", "", "", "::", "features", "exclave", ""
]

func tokenPrecedence(kind: UInt16): Int64 {
    match (kind) {
        case 8 => 16
        case 9 | 10 | 11 => 15
        case 12 | 13 => 14
        case 26 | 27 => 13
        case 47 | 48 => 11
        case 53 | 54 | 55 | 56 | 57 | 58 => 10
        case 59 | 60 => 9
        case 22 => 8
        case 24 => 7
        case 23 => 6
        case 16 => 5
        case 17 => 3
        case 18 => 2
        case 19 | 20 | 52 => 1
        case _ => 0
    }
}

func lookupKeyword(text: String): UInt16 {
    match (text) {
        case "is" => 57
        case "as" => 58
        case "_" => 61
        case "Int8" => 62
        case "Int16" => 63
        case "Int32" => 64
        case "Int64" => 65
        case "IntNative" => 66
        case "UInt8" => 67
        case "UInt16" => 68
        case "UInt32" => 69
        case "UInt64" => 70
        case "UIntNative" => 71
        case "Float16" => 72
        case "Float32" => 73
        case "Float64" => 74
        case "Rune" => 75
        case "Bool" => 76
        case "Nothing" => 77
        case "Unit" => 78
        case "struct" => 79
        case "enum" => 80
        case "VArray" => 81
        case "This" => 82
        case "package" => 83
        case "import" => 84
        case "class" => 85
        case "interface" => 86
        case "func" => 87
        case "macro" => 88
        case "quote" => 89
        case "let" => 91
        case "var" => 92
        case "const" => 93
        case "type" => 94
        case "init" => 95
        case "this" => 96
        case "super" => 97
        case "if" => 98
        case "else" => 99
        case "case" => 100
        case "try" => 101
        case "catch" => 102
        case "finally" => 103
        case "for" => 104
        case "do" => 105
        case "while" => 106
        case "throw" => 107
        case "return" => 108
        case "continue" => 109
        case "break" => 110
        case "in" => 111
        case "match" => 113
        case "where" => 114
        case "extend" => 115
        case "with" => 116
        case "prop" => 117
        case "static" => 118
        case "public" => 119
        case "private" => 120
        case "internal" => 121
        case "protected" => 122
        case "override" => 123
        case "redef" => 124
        case "abstract" => 125
        case "sealed" => 126
        case "open" => 127
        case "foreign" => 128
        case "inout" => 129
        case "mut" => 130
        case "unsafe" => 131
        case "operator" => 132
        case "spawn" => 133
        case "synchronized" => 134
        case "main" => 136
        case "common" => 156
        case "specific" => 157
        case "features" => 164
        case "exclave" => 165
        case "true" | "false" => TK_BOOL_LITERAL
        case _ => TK_IDENTIFIER
    }
}

/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.collection.*

extend SyntaxParser {
    /* Types */
    /* A type and the '@local!' or '@local?' qualifier it may carry. Like the one after a call, it has no node of its own. */
    func parseType(allowThis!: Bool = false): ParsedType {
        let result = parseUnqualifiedType(allowThis)
        if (skipLocality()) {
            result.end = last.end
        }
        result
    }

    func skipLocality(): Bool {
        let mark = ahead(2).kind
        if (!see(TK_AT) || ahead(1).value != "local" || (mark != TK_NOT && mark != TK_QUEST)) {
            return false
        }
        advance()
        advance()
        advance()
        true
    }

    func parseUnqualifiedType(allowThis: Bool): ParsedType {
        let begin = look.pos
        if (see(TK_QUEST)) {
            let option = ParsedOptionType()
            let marks = ArrayList<ParsePosition>()
            while (see(TK_QUEST)) {
                marks.add(advance().pos)
            }
            option.componentType = parseType(allowThis: allowThis)
            option.questNum = Int32(marks.size)
            option.questVector = marks.toArray()
            return span(option, begin)
        }
        if (see(TK_LPAREN)) {
            return parseParenthesisedType()
        }
        if (see(TK_THISTYPE)) {
            if (!allowThis) {
                sink.error(look.pos, look.end, "'This' type is not allowed here", "'This' type is not allowed here")
            }
            advance()
            return span(ParsedThisType(), begin)
        }
        if (see(TK_VARRAY)) {
            return parseVArrayType()
        }
        if (kind >= TK_INT8 && kind <= TK_UNIT) {
            let token = advance()
            let primitive = ParsedPrimitiveType()
            primitive.typeStr = token.value
            primitive.kind = primitiveCode(token.kind)
            return span(primitive, begin)
        }
        if (!seeName()) {
            throw report("expected type", "expected type here")
        }
        parseNamedType()
    }

    static func primitiveCode(kind: UInt16): UInt16 {
        if (kind == TK_UNIT) {
            1
        } else if (kind == TK_NOTHING) {
            18
        } else if (kind == TK_RUNE) {
            17
        } else if (kind == TK_BOOLEAN) {
            19
        } else if (kind >= TK_FLOAT16) {
            kind - TK_FLOAT16 + 13
        } else if (kind >= TK_UINT8) {
            kind - TK_UINT8 + 8
        } else {
            kind - TK_INT8 + 2
        }
    }

    func parseNamedType(): ParsedType {
        let begin = look.pos
        let name = advance()
        let reference = ParsedReference()
        reference.identifier = name.value
        reference.identifierPos = name.pos
        let simple = ParsedRefType()
        simple.ref = reference
        if (see(TK_LT)) {
            let (left, arguments, right) = parseTypeArguments()
            simple.leftAnglePos = left
            simple.typeArguments = arguments
            simple.rightAnglePos = right
        }
        var result: ParsedType = span(simple, begin)
        while (see(TK_DOT) || see(TK_DOUBLE_COLON)) {
            let qualified = ParsedQualifiedType()
            qualified.baseType = result
            qualified.dotPos = advance().pos
            let field = expectName("after '.' in qualified name")
            qualified.field = field.value
            qualified.fieldPos = field.pos
            if (see(TK_LT)) {
                let (left, arguments, right) = parseTypeArguments()
                qualified.leftAnglePos = left
                qualified.typeArguments = arguments
                qualified.rightAnglePos = right
            }
            result = span(qualified, begin)
        }
        result
    }

    func parseTypeArguments(): (ParsePosition, Array<?ParsedType>, ParsePosition) {
        let left = expect(TK_LT, "<")
        let arguments = ArrayList<?ParsedType>()
        while (true) {
            let argument = parseType()
            arguments.add(argument)
            if (!see(TK_COMMA)) {
                break
            }
            argument.typeBase.commaPos = advance().pos
        }
        let right = expect(TK_GT, ">")
        (left.pos, arguments.toArray(), right.pos)
    }

    func tryTypeArguments(): ?(ParsePosition, Array<?ParsedType>, ParsePosition) {
        let state = save()
        try {
            return parseTypeArguments()
        } catch (_: ParseFailure) {
            restore(state)
            return None
        }
    }

    func parseVArrayType(): ParsedType {
        let begin = look.pos
        let result = ParsedVArrayType()
        result.varrayPos = advance().pos
        result.leftAnglePos = expect(TK_LT, "<").pos
        let element = parseType()
        result.typeArgument = element
        element.typeBase.commaPos = expect(TK_COMMA, ",").pos
        let constant = ParsedConstantType()
        let dollar = expect(TK_DOLLAR, "$")
        constant.dollarPos = dollar.pos
        constant.constantExpr = parseLiteral()
        result.constantType = span(constant, dollar.pos)
        result.rightAnglePos = expect(TK_GT, ">").pos
        span(result, begin)
    }

    func parseParenthesisedType(): ParsedType {
        let open = advance()
        let elements = ArrayList<?ParsedType>()
        let commas = ArrayList<ParsePosition>()
        while (!see(TK_RPAREN)) {
            let element = if (seeName() && ahead(1).kind == TK_COLON) {
                let name = advance()
                let colon = advance()
                let named = parseType()
                named.typeBase.typeParameterName = name.value
                named.typeBase.colonPos = colon.pos
                named.typeBase.typePos = named.begin
                named.begin = name.pos
                named
            } else {
                parseType()
            }
            elements.add(element)
            if (!see(TK_COMMA)) {
                break
            }
            let comma = advance().pos
            element.typeBase.commaPos = comma
            commas.add(comma)
        }
        let close = expectClosing(open, TK_RPAREN, ")")
        if (see(TK_ARROW)) {
            let function = ParsedFuncType()
            function.leftParenPos = open.pos
            function.paramTypes = elements.toArray()
            function.rightParenPos = close.pos
            function.arrowPos = advance().pos
            function.retType = parseType()
            return span(function, open.pos)
        }
        if (elements.isEmpty()) {
            throw expected("'->'")
        }
        if (elements.size == 1) {
            let single = ParsedParenType()
            single.leftParenPos = open.pos
            single.typeNode = elements[0]
            single.rightParenPos = close.pos
            return span(single, open.pos)
        }
        let tuple = ParsedTupleType()
        tuple.leftParenPos = open.pos
        tuple.fieldTypes = elements.toArray()
        tuple.rightParenPos = close.pos
        tuple.commaPosVector = commas.toArray()
        span(tuple, open.pos)
    }

    /* Patterns */
    func parsePattern(declaring!: Bool = false): ParsedPattern {
        let begin = look.pos
        if (see(TK_WILDCARD)) {
            advance()
            let wildcard = span(ParsedWildcardPattern(), begin)
            if (!declaring && see(TK_COLON)) {
                return parseTypePattern(wildcard)
            }
            return wildcard
        }
        if (see(TK_LPAREN)) {
            if (ahead(1).kind == TK_RPAREN) {
                let constant = ParsedConstPattern()
                constant.literal = parseUnitLiteral()
                return span(constant, begin)
            }
            let (open, patterns, commas, close) = parsePatternList(declaring)
            let tuple = ParsedTuplePattern()
            tuple.leftParenPos = open
            tuple.patterns = patterns
            tuple.commaPosVec = commas
            tuple.rightParenPos = close
            return span(tuple, begin)
        }
        if (seeLiteral() || see(TK_SUB)) {
            let constant = ParsedConstPattern()
            constant.literal = if (see(TK_SUB)) {
                let minus = advance()
                let literal = parseLiteral()
                literal.literal = "-${literal.literal}"
                literal.begin = minus.pos
                literal
            } else {
                parseLiteral()
            }
            return span(constant, begin)
        }
        if (seeName()) {
            let next = ahead(1).kind
            if (next == TK_LPAREN || next == TK_DOT || next == TK_LT) {
                let next2 = if (next == TK_LT) {
                    ahead(2).kind
                } else {
                    TK_END
                }
                if (next2 != TK_SUB) {
                    return parseEnumPattern(declaring)
                }
            }
            let name = advance()
            if (next == TK_COLON && !declaring) {
                return parseTypePattern(makeVarPattern(name))
            }
            if (declaring) {
                return makeVarPattern(name)
            }
            let either = ParsedVarOrEnumPattern()
            either.identifier = name.value
            return span(either, begin)
        }
        throw expected("pattern")
    }

    func makeVarPattern(name: ParsedToken): ParsedPattern {
        let variable = ParsedVarDecl()
        variable.declBase.identifier = name.value
        variable.declBase.identifierPos = name.pos
        let pattern = ParsedVarPattern()
        pattern.varDecl = span(variable, name.pos)
        span(pattern, name.pos)
    }

    func parseTypePattern(inner: ParsedPattern): ParsedPattern {
        let typed = ParsedTypePattern()
        typed.pattern = inner
        typed.colonPos = advance().pos
        typed.typeNode = parseType()
        span(typed, inner.begin)
    }

    func parsePatternList(declaring: Bool): (ParsePosition, Array<?ParsedPattern>, Array<ParsePosition>,
        ParsePosition) {
        let open = advance()
        let patterns = ArrayList<?ParsedPattern>()
        let commas = ArrayList<ParsePosition>()
        while (true) {
            patterns.add(parsePattern(declaring: declaring))
            if (!see(TK_COMMA)) {
                break
            }
            commas.add(advance().pos)
        }
        let close = expectClosing(open, TK_RPAREN, ")")
        (open.pos, patterns.toArray(), commas.toArray(), close.pos)
    }

    func parseEnumPattern(declaring: Bool): ParsedPattern {
        let begin = look.pos
        var constructor: ParsedExpr = parseReference()
        while (see(TK_DOT)) {
            constructor = parseMemberAccess(constructor)
        }
        let pattern = ParsedEnumPattern()
        pattern.ref = constructor
        if (see(TK_LPAREN)) {
            let (open, patterns, commas, close) = parsePatternList(declaring)
            pattern.leftParenPos = open
            pattern.patterns = patterns
            pattern.commaPosVec = commas
            pattern.rightParenPos = close
        }
        span(pattern, begin)
    }

    func parseAlternatives(): (Array<?ParsedPattern>, Array<ParsePosition>) {
        let patterns = ArrayList<?ParsedPattern>()
        let bars = ArrayList<ParsePosition>()
        patterns.add(parsePattern())
        while (see(TK_BITOR)) {
            bars.add(advance().pos)
            patterns.add(parsePattern())
        }
        (patterns.toArray(), bars.toArray())
    }

    /* Literals */
    func seeLiteral(): Bool {
        let current = kind
        current == TK_INTEGER_LITERAL || current == TK_FLOAT_LITERAL || current == TK_RUNE_LITERAL ||
            current == TK_RUNE_BYTE_LITERAL || current == TK_BOOL_LITERAL || current == TK_STRING_LITERAL ||
            current == TK_JSTRING_LITERAL || current == TK_MULTILINE_STRING || current == TK_MULTILINE_RAW_STRING
    }

    func parseUnitLiteral(): ParsedLitConstExpr {
        let begin = advance().pos
        advance()
        let literal = ParsedLitConstExpr()
        literal.literal = "()"
        literal.literalConstKind = 7
        span(literal, begin)
    }

    static func literalKinds(kind: UInt16): (UInt16, UInt16) {
        if (kind == TK_INTEGER_LITERAL) {
            (0, 0)
        } else if (kind == TK_RUNE_BYTE_LITERAL) {
            (1, 0)
        } else if (kind == TK_FLOAT_LITERAL) {
            (2, 0)
        } else if (kind == TK_RUNE_LITERAL) {
            (3, 0)
        } else if (kind == TK_BOOL_LITERAL) {
            (6, 0)
        } else if (kind == TK_JSTRING_LITERAL) {
            (4, 1)
        } else if (kind == TK_MULTILINE_STRING) {
            (4, 2)
        } else if (kind == TK_MULTILINE_RAW_STRING) {
            (4, 3)
        } else {
            (4, 0)
        }
    }

    func parseLiteral(): ParsedLitConstExpr {
        if (!seeLiteral()) {
            throw expected("literal")
        }
        let token = advance()
        let literal = ParsedLitConstExpr()
        let (constKind, stringKind) = literalKinds(token.kind)
        literal.literal = token.value
        literal.literalConstKind = constKind
        literal.stringKind = stringKind
        literal.delimiterNum = UInt16(token.delimiterNum)
        literal.isSingleQuote = token.isSingleQuote
        span(literal, token.pos)
        if (let Some(pieces) <- token.pieces && hasInterpolation(pieces)) {
            let parts = ArrayList<?ParsedExpr>()
            for (piece in pieces) {
                if (piece.isExpr) {
                    parts.add(parseInterpolation(piece))
                } else {
                    let text = ParsedLitConstExpr()
                    text.literal = piece.value
                    text.literalConstKind = constKind
                    text.stringKind = stringKind
                    text.isSingleQuote = token.isSingleQuote
                    text.begin = piece.begin
                    text.end = piece.end
                    parts.add(text)
                }
            }
            literal.interpol = parts.toArray()
        }
        literal
    }

    static func hasInterpolation(pieces: ArrayList<StringPiece>): Bool {
        for (piece in pieces where piece.isExpr) {
            return true
        }
        false
    }

    func parseInterpolation(piece: StringPiece): ParsedExpr {
        let result = ParsedInterpolationExpr()
        result.dollarPos = piece.begin
        result.begin = piece.begin
        result.end = piece.end
        let nested = SyntaxParser.ofText(piece.value[1..], piece.begin.shift(1), sink)
        result.block = nested.parseBlock("string interpolation")
        nested.reportMisplacedWildcards()
        result
    }
}

/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.ParseResult
import cjsyntax.SyntaxKind as Green
import cjsyntax.TokenKind as K
import std.collection.*

extend LosslessBuilder {

    /* Patterns */
    func pattern(item: GreenItem): ParsedPattern {
        let cursor = GreenCursor(item.items)
        match (item.kind) {
            case Green.WildcardPattern => span(ParsedWildcardPattern(), item)
            case Green.VarPattern => varPattern(item.first.getOrThrow())
            case Green.VarOrEnumPattern =>
                let result = ParsedVarOrEnumPattern()
                result.identifier = item.first.getOrThrow().value
                span(result, item)
            case Green.ConstPattern =>
                let result = ParsedConstPattern()
                result.literal = expr(item.items[0])
                span(result, item)
            case Green.TuplePattern =>
                let result = ParsedTuplePattern()
                result.leftParenPos = cursor.position(K.LPAREN)
                let (patterns, commas) = patternList(cursor, K.COMMA)
                result.patterns = patterns
                result.commaPosVec = commas
                result.rightParenPos = cursor.position(K.RPAREN)
                span(result, item)
            case Green.EnumPattern =>
                let result = ParsedEnumPattern()
                result.ref = postfix(cursor.take())
                if (let Some(open) <- cursor.accept(K.LPAREN)) {
                    result.leftParenPos = open.pos
                    let (patterns, commas) = patternList(cursor, K.COMMA)
                    result.patterns = patterns
                    result.commaPosVec = commas
                    result.rightParenPos = cursor.position(K.RPAREN)
                }
                span(result, item)
            case Green.TypePattern =>
                let result = ParsedTypePattern()
                result.pattern = pattern(cursor.take())
                result.colonPos = cursor.position(K.COLON)
                result.typeNode = typeOf(cursor.take())
                span(result, item)
            case Green.ExceptTypePattern =>
                let result = ParsedExceptTypePattern()
                result.pattern = pattern(cursor.current)
                result.patternPos = cursor.take().begin
                result.colonPos = cursor.position(K.COLON)
                let (types, bars) = typeAlternatives(cursor)
                result.types = types
                result.bitOrPosVec = bars
                span(result, item)
            case Green.CommandTypePattern =>
                let result = ParsedCommandTypePattern()
                result.pattern = pattern(cursor.current)
                result.patternPos = cursor.take().begin
                result.colonPos = cursor.position(K.COLON)
                let (types, bars) = typeAlternatives(cursor)
                result.types = types
                result.bitOrPosVec = bars
                span(result, item)
            case _ => pattern(item.items[0])
        }
    }

    func varPattern(name: ParsedToken): ParsedPattern {
        let variable = ParsedVarDecl()
        variable.declBase.identifier = name.value
        variable.declBase.identifierPos = name.pos
        let result = ParsedVarPattern()
        result.varDecl = range(variable, name.pos, name.end)
        range(result, name.pos, name.end)
    }

    func patternList(cursor: GreenCursor, separator: K): (Array<?ParsedPattern>, Array<ParsePosition>) {
        let patterns = ArrayList<?ParsedPattern>()
        let separators = ArrayList<ParsePosition>()
        while (cursor.seesNode) {
            patterns.add(pattern(cursor.take()))
            match (cursor.accept(separator)) {
                case Some(found) => separators.add(found.pos)
                case None => break
            }
        }
        (patterns.toArray(), separators.toArray())
    }

    func typeAlternatives(cursor: GreenCursor): (Array<?ParsedType>, Array<ParsePosition>) {
        let types = ArrayList<?ParsedType>()
        let bars = ArrayList<ParsePosition>()
        while (cursor.more) {
            if (let Some(bar) <- cursor.accept(K.BITOR)) {
                bars.add(bar.pos)
            } else {
                types.add(typeOf(cursor.take()))
            }
        }
        (types.toArray(), bars.toArray())
    }

    /* Literals */
    static func literalKinds(token: ParsedToken): (UInt16, UInt16) {
        if (token.isKind(K.INTEGER_LITERAL)) {
            (0, 0)
        } else if (token.isKind(K.RUNE_BYTE_LITERAL)) {
            (1, 0)
        } else if (token.isKind(K.FLOAT_LITERAL)) {
            (2, 0)
        } else if (token.isKind(K.RUNE_LITERAL)) {
            (3, 0)
        } else if (token.isKind(K.BOOL_LITERAL)) {
            (6, 0)
        } else if (token.isKind(K.JSTRING_LITERAL)) {
            (4, 1)
        } else if (token.isKind(K.MULTILINE_STRING)) {
            (4, 2)
        } else if (token.isKind(K.MULTILINE_RAW_STRING)) {
            (4, 3)
        } else {
            (4, 0)
        }
    }

    func literal(token: ParsedToken): ParsedLitConstExpr {
        let result = ParsedLitConstExpr()
        let (constKind, stringKind) = literalKinds(token)
        result.literal = token.value
        result.literalConstKind = constKind
        result.stringKind = stringKind
        result.delimiterNum = UInt16(token.delimiterNum)
        result.isSingleQuote = token.isSingleQuote
        let parts = ArrayList<?ParsedExpr>()
        for (piece in token.pieces) {
            if (let Some(begin) <- piece.hole) {
                parts.add(interpolation(piece, holes[begin]))
                continue
            }
            let text = ParsedLitConstExpr()
            text.literal = piece.value
            text.literalConstKind = constKind
            text.stringKind = stringKind
            text.isSingleQuote = token.isSingleQuote
            parts.add(range(text, piece.begin, piece.end))
        }
        result.interpol = parts.toArray()
        range(result, token.pos, token.end)
        if (let Some(sign) <- minus && (constKind == 0 || constKind == 2)) {
            result.literal = "-" + result.literal
            result.begin = sign.pos
            minus = None
        }
        result
    }

    func interpolation(piece: StringPiece, hole: ParseResult): ParsedExpr {
        let result = ParsedInterpolationExpr()
        result.dollarPos = piece.begin
        let nested = LosslessBuilder(hole, positions, wildcards: wildcards)
        let block = ParsedBlock()
        block.leftCurlPos = piece.begin.shift(1)
        block.rightCurlPos = piece.end.shift(-1)
        block.body = nested.statements(GreenCursor(nested.top.items))
        result.block = range(block, block.leftCurlPos, piece.end)
        range(result, piece.begin, piece.end)
    }

}

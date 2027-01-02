/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.SyntaxKind as Green
import cjsyntax.TokenKind as K
import std.collection.*

extend LosslessBuilder {

    func lambda(item: GreenItem): ParsedLambdaExpr {
        let cursor = GreenCursor(item.items)
        while (cursor.seesNode) {
            cursor.take()
        }
        let result = ParsedLambdaExpr()
        let body = ParsedFuncBody()
        let open = cursor.token()
        let params = ParsedFuncParamList()
        params.begin = if (cursor.more) { cursor.current.begin } else { open.end }
        params.end = params.begin
        if (cursor.seesNode) {
            match (cursor.current.kind) {
                case Green.LambdaParameters =>
                    let list = GreenCursor(cursor.take().items)
                    params.params = lambdaParameters(list)
                    if (params.params.size > 0) {
                        params.end = params.params[params.params.size - 1].getOrThrow().end
                    } else if (cursor.more) {
                        params.begin = cursor.current.begin
                        params.end = params.begin
                    }
                    body.arrowPos = list.position(K.DOUBLE_ARROW)
                case _ => ()
            }
        }
        if (let Some(arrow) <- cursor.accept(K.DOUBLE_ARROW)) {
            body.arrowPos = arrow.pos
        }
        let block = ParsedBlock()
        block.leftCurlPos = open.pos
        block.body = statements(cursor)
        block.rightCurlPos = item.end.shift(-1)
        body.paramList = params
        body.hasBody = true
        body.body = range(block, open.pos, item.end)
        result.body = range(body, open.pos, item.end)
        range(result, open.pos, item.end)
    }

    func lambdaParameters(cursor: GreenCursor): Array<?ParsedFuncParam> {
        let params = ArrayList<?ParsedFuncParam>()
        var previous: ?ParsedFuncParam = None
        while (cursor.more && !cursor.see(K.DOUBLE_ARROW)) {
            if (let Some(comma) <- cursor.accept(K.COMMA)) {
                if (let Some(param) <- previous) {
                    param.commaPos = comma.pos
                }
                continue
            }
            if (cursor.seesNode) {
                previous = parameter(cursor.take())
                params.add(previous)
                continue
            }
            let param = ParsedFuncParam()
            let name = cursor.token()
            param.declBase.identifier = name.value
            param.declBase.identifierPos = name.pos
            var end = name.end
            if (let Some(colon) <- cursor.accept(K.COLON)) {
                param.colonPos = colon.pos
                let node = typeOf(cursor.take())
                param.typeNode = node
                end = node.end
            }
            previous = range(param, name.pos, end)
            params.add(previous)
        }
        params.toArray()
    }

    func macroExpr(item: GreenItem): ParsedExpr {
        let result = ParsedMacroExpandExpr()
        let call = invocation(item)
        if (item.items[0].isNode && item.items.size > 1) {
            let target = item.items[1]
            call.decl = declaration(target)
            call.args = declarationTokens(target)
        }
        result.invocation = call
        result.identifier = call.identifier
        result.identifierPos = call.identifierPos
        span(result, item)
    }

    func quoteExpr(item: GreenItem): ParsedExpr {
        let result = ParsedQuoteExpr()
        let cursor = GreenCursor(item.items)
        cursor.token()
        let open = cursor.token()
        let close = item.last.getOrThrow()
        result.leftParenPos = open.pos
        result.rightParenPos = close.pos
        let exprs = ArrayList<?ParsedExpr>()
        var from = open.row
        for (child in item.items where child.isNode) {
            match (child.kind) {
                case Green.Splice =>
                    quoted(from, child.first.getOrThrow().row, exprs)
                    exprs.add(splice(child))
                    from = child.last.getOrThrow().row
                case _ => ()
            }
        }
        quoted(from, close.row, exprs)
        result.exprs = exprs.toArray()
        span(result, item)
    }

    func quoted(from: Int64, to: Int64, exprs: ArrayList<?ParsedExpr>): Unit {
        let tokens = ArrayList<?ParsedToken>()
        let raw = tree.tokensBetween(from, to)
        var begin = ParsePosition()
        var end = ParsePosition()
        var i = 0
        while (i < raw.size) {
            var token = raw[i]
            if (token.isKind(K.ILLEGAL) && token.value == "\\" && i + 1 < raw.size) {
                i++
                token = ParsedToken(raw[i].kind, raw[i].value, token.pos, raw[i].end)
            }
            if (tokens.isEmpty()) {
                begin = token.pos
            }
            end = token.end
            tokens.add(token)
            i++
        }
        if (!tokens.isEmpty()) {
            let part = ParsedTokenPart()
            part.tokens = tokens.toArray()
            exprs.add(range(part, begin, end))
        }
    }

    func splice(item: GreenItem): ParsedExpr {
        let cursor = GreenCursor(item.items)
        let dollar = cursor.token()
        if (let Some(open) <- cursor.accept(K.LPAREN)) {
            let result = ParsedParenExpr()
            result.leftParenPos = open.pos
            result.expr = expr(cursor.take())
            result.rightParenPos = item.end.shift(-1)
            return span(result, item)
        }
        let name = ParsedReference()
        if (dollar.isKind(K.DOLLAR_IDENTIFIER)) {
            name.identifier = dollar.value.removePrefix("$")
            name.identifierPos = dollar.pos.shift(1)
        } else {
            let token = cursor.token()
            name.identifier = token.value
            name.identifierPos = token.pos
        }
        let result = ParsedRefExpr()
        result.ref = name
        result.isQuoteDollar = true
        range(result, name.identifierPos, item.end)
    }

    /* Control flow */
    func letCondition(item: GreenItem): ParsedExpr {
        let result = ParsedLetPatternDestructor()
        let cursor = GreenCursor(item.items)
        cursor.token()
        let (patterns, bars) = patternList(cursor, K.BITOR)
        result.patterns = patterns
        result.bitOrPosVec = bars
        result.backarrowPos = cursor.token().pos
        result.initializer = expr(cursor.take())
        span(result, item)
    }

    func guardOf(item: GreenItem): ParsedExpr {
        expr(item.items[item.items.size - 1])
    }

    func ifExpr(item: GreenItem, isElse: Bool): ParsedExpr {
        let result = ParsedIfExpr()
        let cursor = GreenCursor(item.items)
        result.isElseIf = isElse
        result.ifPos = cursor.token().pos
        result.leftParenPos = cursor.position(K.LPAREN)
        result.condExpr = expr(cursor.take())
        result.rightParenPos = cursor.position(K.RPAREN)
        result.body = block(cursor.take())
        if (let Some(word) <- cursor.accept(K.ELSE)) {
            result.hasElse = true
            result.elsePos = word.pos
            let other = cursor.take()
            match (other.kind) {
                case Green.IfExpr => result.elseBody = ifExpr(other, true)
                case _ => result.elseBody = block(other)
            }
        }
        span(result, item)
    }

    func whileExpr(item: GreenItem): ParsedExpr {
        let result = ParsedWhileExpr()
        let cursor = GreenCursor(item.items)
        result.whilePos = cursor.token().pos
        result.leftParenPos = cursor.position(K.LPAREN)
        result.condExpr = expr(cursor.take())
        result.rightParenPos = cursor.position(K.RPAREN)
        result.body = block(cursor.take())
        span(result, item)
    }

    func forExpr(item: GreenItem): ParsedExpr {
        let result = ParsedForInExpr()
        let cursor = GreenCursor(item.items)
        cursor.token()
        result.leftParenPos = cursor.position(K.LPAREN)
        result.pattern = pattern(cursor.take())
        result.inPos = cursor.position(K.IN)
        result.inExpr = expr(cursor.take())
        if (cursor.seesNode) {
            let guard = cursor.take()
            result.ifPos = guard.begin
            result.patternGuard = guardOf(guard)
        }
        result.rightParenPos = cursor.position(K.RPAREN)
        result.body = block(cursor.take())
        span(result, item)
    }

    func synchronizedExpr(item: GreenItem): ParsedExpr {
        let result = ParsedSynchronizedExpr()
        let cursor = GreenCursor(item.items)
        result.syncPos = cursor.token().pos
        result.leftParenPos = cursor.position(K.LPAREN)
        result.mutexExpr = expr(cursor.take())
        result.rightParenPos = cursor.position(K.RPAREN)
        result.body = block(cursor.take())
        span(result, item)
    }

    func doWhile(item: GreenItem): ParsedExpr {
        let result = ParsedDoWhileExpr()
        let cursor = GreenCursor(item.items)
        result.doPos = cursor.token().pos
        result.body = block(cursor.take())
        result.whilePos = cursor.token().pos
        result.leftParenPos = cursor.position(K.LPAREN)
        result.condExpr = expr(cursor.take())
        result.rightParenPos = cursor.position(K.RPAREN)
        span(result, item)
    }

    func matchExpr(item: GreenItem): ParsedExpr {
        let result = ParsedMatchExpr()
        let cursor = GreenCursor(item.items)
        cursor.token()
        if (let Some(open) <- cursor.accept(K.LPAREN)) {
            result.matchMode = true
            result.leftParenPos = open.pos
            result.selector = expr(cursor.take())
            result.rightParenPos = cursor.position(K.RPAREN)
        }
        result.leftCurlPos = cursor.position(K.LCURL)
        let cases = ArrayList<?ParsedMatchCase>()
        let others = ArrayList<?ParsedMatchCaseOther>()
        while (cursor.seesNode) {
            if (result.matchMode) {
                cases.add(matchCase(cursor.take()))
            } else {
                others.add(otherCase(cursor.take()))
            }
        }
        result.matchCases = cases.toArray()
        result.matchCaseOthers = others.toArray()
        result.rightCurlPos = cursor.position(K.RCURL)
        span(result, item)
    }

    func matchCase(item: GreenItem): ParsedMatchCase {
        let result = ParsedMatchCase()
        let cursor = GreenCursor(item.items)
        cursor.token()
        let (patterns, bars) = patternList(cursor, K.BITOR)
        result.patterns = patterns
        result.bitOrPosVec = bars
        if (cursor.seesNode) {
            let guard = cursor.take()
            result.ifPos = guard.begin
            result.patternguard = guardOf(guard)
        }
        result.arrowPos = cursor.position(K.DOUBLE_ARROW)
        result.exprOrDecls = caseBody(cursor)
        span(result, item)
    }

    func otherCase(item: GreenItem): ParsedMatchCaseOther {
        let result = ParsedMatchCaseOther()
        let cursor = GreenCursor(item.items)
        cursor.token()
        let condition = cursor.take()
        let value: ParsedExpr = match (condition.kind) {
            case Green.WildcardPattern => span(ParsedWildcardExpr(), condition)
            case _ => expr(condition)
        }
        allowWildcards(value)
        result.matchExpr = value
        result.arrowPos = cursor.position(K.DOUBLE_ARROW)
        result.exprOrDecls = caseBody(cursor)
        span(result, item)
    }

    func caseBody(cursor: GreenCursor): ParsedBlock {
        let result = ParsedBlock()
        let begin = if (cursor.more) { cursor.current.begin } else { ParsePosition() }
        result.body = statements(cursor)
        let size = result.body.size
        range(result, begin, if (size > 0) { result.body[size - 1].getOrThrow().end } else { begin })
    }
}

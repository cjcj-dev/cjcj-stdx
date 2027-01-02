/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.{EntryPoint, ParserOptions, parse as parseCore}
import cjsyntax.SyntaxKind as Green
import cjsyntax.TokenKind as K
import std.collection.*

extend LosslessBuilder {
    /* Expressions */
    func expr(item: GreenItem): ParsedExpr {
        let result = postfix(item)
        if (isPostfix(item) && hasOptionalLink(result)) {
            let chain = ParsedOptionalChainExpr()
            chain.expr = result
            return range(chain, result.begin, result.end)
        }
        result
    }

    static func isPostfix(item: GreenItem): Bool {
        match (item.kind) {
            case Green.Call | Green.Member | Green.Subscript | Green.OptionalChain | Green.Postfix => true
            case _ => false
        }
    }

    static func hasOptionalLink(node: ?ParsedExpr): Bool {
        match (node) {
            case Some(optional: ParsedOptionalExpr) => true
            case Some(member: ParsedMemberAccess) => hasOptionalLink(member.baseExpr)
            case Some(call: ParsedCallExpr) => hasOptionalLink(call.baseFunc)
            case Some(subscript: ParsedSubscriptExpr) => hasOptionalLink(subscript.baseExpr)
            case Some(closure: ParsedTrailingClosureExpr) => hasOptionalLink(closure.expr)
            case Some(step: ParsedIncOrDecExpr) => hasOptionalLink(step.expr)
            case _ => false
        }
    }

    /* An expression without the node that closes an optional chain. */
    func postfix(item: GreenItem): ParsedExpr {
        match (item.kind) {
            case Green.Literal => literalExpr(item)
            case Green.Reference => reference(item)
            case Green.InlineAsm => inlineAsm(item)
            case Green.Binary => binary(item)
            case Green.Assignment => assignment(item)
            case Green.Cast => cast(item)
            case Green.RangeExpr => rangeExpr(item)
            case Green.Prefix => prefix(item)
            case Green.Postfix =>
                let result = ParsedIncOrDecExpr()
                let base = postfix(item.items[0])
                result.expr = base
                let token = item.items[1].token.getOrThrow()
                result.operatorKind = token.kind
                result.operatorPos = token.pos
                range(result, base.begin, item.end)
            case Green.Call => call(item)
            case Green.Subscript => subscript(item)
            case Green.Member => member(item)
            case Green.OptionalChain =>
                let result = ParsedOptionalExpr()
                let base = postfix(item.items[0])
                result.baseExpr = base
                result.questPos = item.items[1].begin
                range(result, base.begin, item.end)
            case Green.Paren | Green.Tuple => parenthesised(item)
            case Green.ArrayExpr => arrayLiteral(item)
            case Green.Lambda => lambda(item)
            case Green.Exclave =>
                let result = ParsedExclaveExpr()
                result.body = block(item.items[1])
                span(result, item)
            case Green.MacroCall => macroExpr(item)
            case Green.Quote => quoteExpr(item)
            case Green.IfExpr => ifExpr(item, false)
            case Green.WhileExpr => whileExpr(item)
            case Green.ForExpr => forExpr(item)
            case Green.Synchronized => synchronizedExpr(item)
            case Green.DoWhile => doWhile(item)
            case Green.LetCondition => letCondition(item)
            case Green.MatchExpr => matchExpr(item)
            case Green.TryExpr => tryExpr(item)
            case Green.Spawn => spawnExpr(item)
            case Green.UnsafeBlock | Green.Block => block(item)
            case Green.Jump => jump(item)
            case Green.Effect => effect(item)
            case Green.Declaration where onlyMacroCall(item) => macroExpr(item.items[0])
            case _ =>
                if (item.isNode && item.items.size == 1) {
                    return expr(item.items[0])
                }
                throw IllegalStateException("The syntax tree has no expression where one belongs.")
        }
    }

    func literalExpr(item: GreenItem): ParsedExpr {
        if (item.items[0].isToken(K.LPAREN)) {
            let result = ParsedLitConstExpr()
            result.literal = "()"
            result.literalConstKind = 7
            return span(result, item)
        }
        if (item.items[0].isToken(K.SUB)) {
            minus = item.items[0].token
            return literal(item.items[1].token.getOrThrow())
        }
        literal(item.items[0].token.getOrThrow())
    }

    func reference(item: GreenItem): ParsedExpr {
        let cursor = GreenCursor(item.items)
        if (cursor.seesNode) {
            return postfix(cursor.take())
        }
        let name = cursor.token()
        if (name.isKind(K.WILDCARD)) {
            let result = ParsedWildcardExpr()
            wildcards.add(result)
            return span(result, item)
        }
        if (isPrimitive(name)) {
            let result = ParsedPrimitiveTypeExpr()
            result.kind = primitiveCode(name)
            return span(result, item)
        }
        let result = namedReference(name)
        result.isThis = name.isKind(K.THIS)
        result.isSuper = name.isKind(K.SUPER)
        if (cursor.seesNode) {
            let (left, arguments, right) = typeArguments(cursor.take())
            result.leftAnglePos = left
            result.typeArguments = arguments
            result.rightAnglePos = right
        }
        span(result, item)
    }

    func namedReference(name: ParsedToken): ParsedRefExpr {
        let result = ParsedRefExpr()
        let target = ParsedReference()
        target.identifier = name.value
        target.identifierPos = name.pos
        result.ref = target
        range(result, name.pos, name.end)
    }

    // The public tree represents asm as a call. The core leaves templates and option
    // groups opaque, so read their expressions from the original stream.
    func inlineAsm(item: GreenItem): ParsedExpr {
        let cursor = GreenCursor(item.items)
        let result = ParsedCallExpr()
        result.baseFunc = namedReference(cursor.token())
        result.leftParenPos = cursor.position(K.LPAREN)
        let args = ArrayList<?ParsedFuncArg>()
        let stream = tree.result.stream
        while (!cursor.see(K.RPAREN)) {
            let part = cursor.take()
            let arg = ParsedFuncArg()
            let first = part.first.getOrThrow()
            if (!part.isNode && first.pieces.isEmpty()) {
                arg.expr = literal(first)
            } else {
                let parsed = parseCore(stream, EntryPoint.Expression,
                    options: ParserOptions(effects: true, startFrom: stream.ordinal(first.row)))
                DiagnosticTranslator(parsed, positions, sink, textInput).report()
                if (sink.hasError) { return span(ParsedExpr(), item) }
                let nested = nestedBuilder(parsed)
                arg.expr = nested.expr(nested.top.items[0])
            }
            if (let Some(comma) <- cursor.accept(K.COMMA)) { arg.commaPos = comma.pos }
            args.add(span(arg, part))
        }
        result.args = args.toArray()
        result.rightParenPos = cursor.position(K.RPAREN)
        span(result, item)
    }

    /* The operator between two operands, which the stream may list one character at a time. */
    func operatorOf(cursor: GreenCursor): (UInt16, ParsePosition) {
        let first = cursor.token()
        let text = StringBuilder(first.value)
        while (cursor.seesToken) {
            text.append(cursor.token().value)
        }
        let kind = match (text.toString()) {
            case ">>" => K.RSHIFT
            case ">=" => K.GE
            case ">>=" => K.RSHIFT_ASSIGN
            case "??" => K.COALESCING
            case _ => return (first.kind, first.pos)
        }
        (UInt16(kind.code), first.pos)
    }

    func binary(item: GreenItem): ParsedExpr {
        let result = ParsedBinaryExpr()
        let cursor = GreenCursor(item.items)
        let left = expr(cursor.take())
        result.leftExpr = left
        let (kind, position) = operatorOf(cursor)
        result.operatorKind = kind
        result.operatorPos = position
        result.rightExpr = expr(cursor.take())
        range(result, left.begin, item.end)
    }

    static func allowWildcards(node: ?ParsedExpr): Unit {
        match (node) {
            case Some(wildcard: ParsedWildcardExpr) => wildcard.isAllowed = true
            case Some(paren: ParsedParenExpr) => allowWildcards(paren.expr)
            case Some(tuple: ParsedTupleLit) =>
                for (child in tuple.children) {
                    allowWildcards(child)
                }
            case _ => ()
        }
    }

    func assignment(item: GreenItem): ParsedExpr {
        let result = ParsedAssignExpr()
        let cursor = GreenCursor(item.items)
        let left = postfix(cursor.take())
        result.leftValue = left
        let (kind, position) = operatorOf(cursor)
        result.assignOp = kind
        result.assignPos = position
        if (Int64(kind) == K.ASSIGN.code) {
            allowWildcards(left)
        }
        result.rightExpr = expr(cursor.take())
        range(result, left.begin, item.end)
        if (hasOptionalLink(left)) {
            let chain = ParsedOptionalChainExpr()
            chain.expr = result
            return range(chain, result.begin, result.end)
        }
        result
    }

    func cast(item: GreenItem): ParsedExpr {
        let left = expr(item.items[0])
        let word = item.items[1].token.getOrThrow()
        let target = typeOf(item.items[2])
        if (word.isKind(K.IS)) {
            let result = ParsedIsExpr()
            result.expr = left
            result.isPos = word.pos
            result.isType = target
            return range(result, left.begin, item.end)
        }
        let result = ParsedAsExpr()
        result.expr = left
        result.asPos = word.pos
        result.asType = target
        range(result, left.begin, item.end)
    }

    func rangeExpr(item: GreenItem): ParsedExpr {
        let result = ParsedRangeExpr()
        let cursor = GreenCursor(item.items)
        var begin = item.begin
        if (cursor.seesNode) {
            let start = expr(cursor.take())
            result.startExpr = start
            begin = start.begin
        }
        let dots = cursor.token()
        result.rangePos = dots.pos
        result.isClosed = dots.isKind(K.CLOSEDRANGEOP)
        if (cursor.seesNode) {
            result.stopExpr = expr(cursor.take())
        }
        if (let Some(colon) <- cursor.accept(K.COLON)) {
            result.colonPos = colon.pos
            result.stepExpr = expr(cursor.take())
        }
        range(result, begin, item.end)
    }

    static func startsWithNumber(item: GreenItem): Bool {
        match (item.kind) {
            case Green.Literal => item.items[0].isToken(K.INTEGER_LITERAL) || item.items[0].isToken(K.FLOAT_LITERAL)
            case _ where isPostfix(item) => startsWithNumber(item.items[0])
            case _ => false
        }
    }

    func prefix(item: GreenItem): ParsedExpr {
        let sign = item.items[0].token.getOrThrow()
        if (sign.isKind(K.SUB) && startsWithNumber(item.items[1])) {
            minus = sign
            return expr(item.items[1])
        }
        let result = ParsedUnaryExpr()
        result.operatorKind = sign.kind
        result.operatorPos = sign.pos
        result.expr = expr(item.items[1])
        span(result, item)
    }

    func call(item: GreenItem): ParsedExpr {
        let target = item.items[0]
        let suffix = item.items[1]
        match (suffix.kind) {
            case Green.Lambda =>
                let result = ParsedTrailingClosureExpr()
                let callee = postfix(target)
                let body = lambda(suffix)
                result.expr = callee
                result.lambda = body
                result.leftLambda = body.begin
                result.rightLambda = body.end.shift(-1)
                return range(result, callee.begin, item.end)
            case Green.LocalMode =>
                let result = postfix(target)
                attachLocalMode(result, suffix)
                result.end = item.end
                return result
            case _ => ()
        }
        let cursor = GreenCursor(suffix.items)
        let left = cursor.position(K.LPAREN)
        let right = suffix.end.shift(-1)
        if (let Some(varray) <- varrayOf(target)) {
            let result = ParsedArrayExpr()
            result.typeNode = varrayType(varray)
            result.leftParenPos = left
            result.args = arguments(cursor, K.RPAREN)
            result.rightParenPos = right
            result.isValueArray = true
            return span(result, item)
        }
        let callee = postfix(target)
        if (callee is ParsedPrimitiveTypeExpr) {
            if (cursor.rest != 2) {
                sink.error(left, suffix.end, "expected one expression in type conversion", "expected one expression here")
                return span(ParsedExpr(), item)
            }
            let result = ParsedTypeConvExpr()
            result.typeNode = primitive(target.first.getOrThrow())
            result.leftParenPos = left
            result.expr = argumentValue(cursor.take())
            result.rightParenPos = right
            return span(result, item)
        }
        let result = ParsedCallExpr()
        result.baseFunc = callee
        result.leftParenPos = left
        result.args = arguments(cursor, K.RPAREN)
        result.rightParenPos = right
        range(result, callee.begin, item.end)
    }

    static func varrayOf(item: GreenItem): ?GreenItem {
        match (item.kind) {
            case Green.VArrayType => item
            case Green.Reference where item.items[0].isNode => varrayOf(item.items[0])
            case _ => None
        }
    }

    /* Bracketed expressions separated by commas; the cursor stops before the closing bracket. */
    func expressions(cursor: GreenCursor): (Array<?ParsedExpr>, Array<ParsePosition>) {
        let exprs = ArrayList<?ParsedExpr>()
        let commas = ArrayList<ParsePosition>()
        while (cursor.seesNode || cursor.see(K.COMMA)) {
            if (let Some(comma) <- cursor.accept(K.COMMA)) {
                commas.add(comma.pos)
            } else {
                exprs.add(argumentValue(cursor.take()))
            }
        }
        (exprs.toArray(), commas.toArray())
    }

    func subscript(item: GreenItem): ParsedExpr {
        let result = ParsedSubscriptExpr()
        let base = postfix(item.items[0])
        result.baseExpr = base
        let cursor = GreenCursor(item.items[1].items)
        result.leftSquarePos = cursor.position(K.LSQUARE)
        let (indexes, commas) = expressions(cursor)
        result.indexExprs = indexes
        result.commaPosVec = commas
        result.rightSquarePos = cursor.position(K.RSQUARE)
        range(result, base.begin, item.end)
    }

    func member(item: GreenItem): ParsedExpr {
        let result = ParsedMemberAccess()
        let cursor = GreenCursor(item.items)
        let base = postfix(cursor.take())
        result.baseExpr = base
        result.dotPos = cursor.token().pos
        let field = cursor.token()
        result.field = field.value
        result.fieldPos = field.pos
        if (cursor.seesNode) {
            let (left, arguments, right) = typeArguments(cursor.take())
            result.leftAnglePos = left
            result.typeArguments = arguments
            result.rightAnglePos = right
        }
        range(result, base.begin, item.end)
    }

    func parenthesised(item: GreenItem): ParsedExpr {
        let cursor = GreenCursor(item.items)
        let open = cursor.position(K.LPAREN)
        let (children, commas) = expressions(cursor)
        let close = cursor.position(K.RPAREN)
        if (children.size == 1) {
            let result = ParsedParenExpr()
            result.leftParenPos = open
            result.expr = children[0]
            result.rightParenPos = close
            return span(result, item)
        }
        let result = ParsedTupleLit()
        result.leftParenPos = open
        result.children = children
        result.commaPosVec = commas
        result.rightParenPos = close
        span(result, item)
    }

    func arrayLiteral(item: GreenItem): ParsedExpr {
        let result = ParsedArrayLit()
        let cursor = GreenCursor(if (item.items[0].isNode) { item.items[0].items } else { item.items })
        result.leftCurlPos = cursor.position(K.LSQUARE)
        let (children, commas) = expressions(cursor)
        result.children = children
        result.commaPosVec = commas
        result.rightCurlPos = cursor.position(K.RSQUARE)
        span(result, item)
    }
}

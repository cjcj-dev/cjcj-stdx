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
    func seeExpression(): Bool {
        let current = kind
        seeLiteral() || seeName() || current == TK_LPAREN || current == TK_LCURL || current == TK_LSQUARE ||
            current == TK_SUB || current == TK_NOT || current == TK_IF || current == TK_MATCH || current == TK_QUOTE ||
            current == TK_TRY || current == TK_THROW || current == TK_PERFORM || current == TK_RESUME ||
            current == TK_RETURN || current == TK_CONTINUE || current == TK_BREAK || current == TK_FOR ||
            current == TK_WHILE || current == TK_DO || current == TK_SPAWN || current == TK_SYNCHRONIZED ||
            current == TK_THIS || current == TK_SUPER || current == TK_UNSAFE || current == TK_EXCLAVE || current == TK_WILDCARD ||
            current == TK_VARRAY || seeMacroCall() || seeAnnotatedLambda() ||
            (current >= TK_INT8 && current <= TK_UNIT && (ahead(1).kind == TK_LPAREN || ahead(1).kind == TK_DOT))
    }

    static func isAssignment(operatorKind: UInt16): Bool {
        operatorKind >= TK_ASSIGN && operatorKind <= TK_RSHIFT_ASSIGN
    }

    static func isInfix(operatorKind: UInt16): Bool {
        isAssignment(operatorKind) ||
            (operatorKind != TK_QUEST && operatorKind != TK_NOT && tokenPrecedence(operatorKind) > 0)
    }

    func parseExpression(context!: ExprContext = ExprContext.Plain): ParsedExpr {
        parseInfix(-1, TK_SENTINEL, context)
    }

    static func inCondition(context: ExprContext): Bool {
        match (context) {
            case Condition => true
            case _ => false
        }
    }

    func parseInfix(outerLevel: Int64, outerKind: UInt16, context: ExprContext): ParsedExpr {
        var left: ParsedExpr = if (inCondition(context) && see(TK_LET)) {
            parseLetCondition()
        } else {
            parseUnary(context)
        }
        while (true) {
            let (operatorKind, width) = currentOperator()
            if (!isInfix(operatorKind) || (newlineSkipped && operatorKind == TK_SUB)) {
                return left
            }
            let level = tokenPrecedence(operatorKind)
            if (left is ParsedLetPatternDestructor && level < 11 && operatorKind != TK_AND && operatorKind != TK_OR) {
                return left
            }
            if (outerKind == TK_LET && level < 11) {
                return left
            }
            if (level < outerLevel || (level == outerLevel && operatorKind != TK_COALESCING && operatorKind != TK_EXP)) {
                return left
            }
            let position = look.pos
            if ((level == 9 || level == 10) && chainsWith(left, level)) {
                let text = TOKEN_TEXTS[Int64(operatorKind)]
                let family = if (level == 9) {
                    "equality"
                } else {
                    "comparison"
                }
                sink.error(position, position.shift(text.size), "${family} operators cannot be chained", "")
                throw ParseFailure()
            }
            if (isAssignment(operatorKind) && left is ParsedAssignExpr) {
                sink.error(position, look.end, "assignment operators cannot be chained", "")
                throw ParseFailure()
            }
            for (_ in 0..width) {
                advance()
            }
            left = parseRightSide(left, operatorKind, level, position, context)
        }
        left
    }

    static func chainsWith(left: ParsedExpr, level: Int64): Bool {
        match (left) {
            case binary: ParsedBinaryExpr => tokenPrecedence(binary.operatorKind) == level
            case _ => false
        }
    }

    func parseRightSide(left: ParsedExpr, operatorKind: UInt16, level: Int64, position: ParsePosition,
        context: ExprContext): ParsedExpr {
        let begin = left.begin
        if (operatorKind == TK_IS) {
            let result = ParsedIsExpr()
            result.expr = left
            result.isPos = position
            result.isType = parseType()
            return span(result, begin)
        }
        if (operatorKind == TK_AS) {
            let result = ParsedAsExpr()
            result.expr = left
            result.asPos = position
            result.asType = parseType()
            return span(result, begin)
        }
        if (operatorKind == TK_RANGEOP || operatorKind == TK_CLOSEDRANGEOP) {
            let result = ParsedRangeExpr()
            result.startExpr = left
            fillRange(result, operatorKind, position, context)
            return span(result, begin)
        }
        if (!seeExpression() && !(inCondition(context) && see(TK_LET))) {
            throw expectedAfter("expression", "after '${TOKEN_TEXTS[Int64(operatorKind)]}'", last, explained: false)
        }
        let right = parseInfix(level, operatorKind, context)
        if (isAssignment(operatorKind)) {
            let result = ParsedAssignExpr()
            result.leftValue = left
            if (operatorKind == TK_ASSIGN) {
                allowWildcards(left)
            }
            result.assignOp = operatorKind
            result.assignPos = position
            result.rightExpr = right
            span(result, begin)
            if (hasOptionalLink(left)) {
                let chain = ParsedOptionalChainExpr()
                chain.expr = result
                return span(chain, begin)
            }
            return result
        }
        let result = ParsedBinaryExpr()
        result.leftExpr = left
        result.rightExpr = right
        result.operatorKind = operatorKind
        result.operatorPos = position
        span(result, begin)
    }

    func fillRange(range: ParsedRangeExpr, operatorKind: UInt16, position: ParsePosition, context: ExprContext): Unit {
        range.rangePos = position
        range.isClosed = operatorKind == TK_CLOSEDRANGEOP
        if (see(TK_RSQUARE)) {
            return
        }
        if (!see(TK_COLON)) {
            range.stopExpr = parseInfix(11, operatorKind, context)
        }
        if (see(TK_COLON)) {
            range.colonPos = advance().pos
            range.stepExpr = parseInfix(11, operatorKind, context)
        }
    }

    func parseLetCondition(): ParsedExpr {
        let begin = advance().pos
        let result = ParsedLetPatternDestructor()
        let (patterns, bars) = parseAlternatives()
        result.patterns = patterns
        result.bitOrPosVec = bars
        match (acceptBackArrow()) {
            case Some(position) => result.backarrowPos = position
            case None => throw expected("'<-'")
        }
        result.initializer = parseInfix(-1, TK_LET, ExprContext.Plain)
        span(result, begin)
    }

    func parseUnary(context: ExprContext): ParsedExpr {
        if (see(TK_SUB) || see(TK_NOT)) {
            let sign = advance()
            if (sign.kind == TK_SUB && (see(TK_INTEGER_LITERAL) || see(TK_FLOAT_LITERAL))) {
                let literal = parseLiteral()
                literal.literal = "-${literal.literal}"
                literal.begin = sign.pos
                return parsePostfix(literal, context)
            }
            if (!seeExpression()) {
                throw expectedAfter("expression", "after '${sign.value}'", sign, explained: false)
            }
            let result = ParsedUnaryExpr()
            result.operatorKind = sign.kind
            result.operatorPos = sign.pos
            result.expr = parseUnary(context)
            return span(result, sign.pos)
        }
        parsePostfix(parseAtom(context), context)
    }

    static func hasOptionalLink(expr: ParsedExpr): Bool {
        let base = match (expr) {
            case _: ParsedOptionalExpr => return true
            case access: ParsedMemberAccess => access.baseExpr
            case call: ParsedCallExpr => call.baseFunc
            case subscript: ParsedSubscriptExpr => subscript.baseExpr
            case closure: ParsedTrailingClosureExpr => closure.expr
            case _ => return false
        }
        match (base) {
            case Some(inner) => hasOptionalLink(inner)
            case None => false
        }
    }

    func parsePostfix(atom: ParsedExpr, context: ExprContext): ParsedExpr {
        match (atom) {
            case _: ParsedReturnExpr | _: ParsedThrowExpr | _: ParsedJumpExpr | _: ParsedIfExpr | _: ParsedWhileExpr |
                _: ParsedDoWhileExpr | _: ParsedForInExpr => return atom
            case _ => ()
        }
        let begin = atom.begin
        var base = atom
        while (true) {
            if (see(TK_QUEST)) {
                let next = ahead(1)
                let follows = next.kind == TK_DOT ||
                    ((next.kind == TK_LPAREN || next.kind == TK_LSQUARE || next.kind == TK_LCURL) &&
                    next.pos.line == look.pos.line)
                if (!follows || newlineSkipped) {
                    break
                }
                let optional = ParsedOptionalExpr()
                optional.baseExpr = base
                optional.questPos = advance().pos
                base = span(optional, begin)
                continue
            }
            if (see(TK_DOT)) {
                base = parseMemberAccess(base, context: context)
                continue
            }
            if (newlineSkipped) {
                break
            }
            if (see(TK_LPAREN)) {
                base = parseCall(base)
                if (!newlineSkipped && skipLocality()) {
                    base.end = last.end
                }
            } else if (see(TK_LSQUARE)) {
                base = parseSubscript(base)
            } else if (see(TK_LCURL) && acceptsTrailingClosure(base)) {
                let closure = ParsedTrailingClosureExpr()
                closure.expr = base
                let lambda = parseLambda(arrowOptional: true)
                closure.lambda = lambda
                closure.leftLambda = lambda.begin
                closure.rightLambda = last.pos
                base = span(closure, begin)
            } else {
                break
            }
        }
        if ((see(TK_INCR) || see(TK_DECR)) && !newlineSkipped) {
            let step = ParsedIncOrDecExpr()
            step.expr = base
            step.operatorKind = kind
            step.operatorPos = advance().pos
            base = span(step, begin)
        }
        if (hasOptionalLink(base) && !isAssignment(currentOperator()[0])) {
            let chain = ParsedOptionalChainExpr()
            chain.expr = base
            base = span(chain, begin)
        }
        base
    }

    static func acceptsTrailingClosure(base: ParsedExpr): Bool {
        match (base) {
            case _: ParsedCallExpr | _: ParsedRefExpr | _: ParsedMemberAccess | _: ParsedArrayExpr |
                _: ParsedOptionalExpr | _: ParsedSubscriptExpr | _: ParsedTrailingClosureExpr => true
            case _ => false
        }
    }

    func parseMemberAccess(base: ParsedExpr, context!: ExprContext = ExprContext.Plain): ParsedExpr {
        let access = ParsedMemberAccess()
        access.baseExpr = base
        let dot = advance()
        access.dotPos = dot.pos
        if (see(TK_INTEGER_LITERAL)) {
            let field = advance()
            access.field = field.value
            access.fieldPos = field.pos
            return span(access, base.begin)
        }
        if (!seeName()) {
            throw expectedAfter("a member name", "after '.' in qualified name", dot)
        }
        let field = advance()
        access.field = field.value
        access.fieldPos = field.pos
        if (let Some((left, arguments, right)) <- parseGenericSuffix(context)) {
            access.leftAnglePos = left
            access.typeArguments = arguments
            access.rightAnglePos = right
        }
        span(access, base.begin)
    }

    func parseReference(context!: ExprContext = ExprContext.Plain): ParsedExpr {
        let name = advance()
        let reference = ParsedReference()
        reference.identifier = name.value
        reference.identifierPos = name.pos
        let result = ParsedRefExpr()
        result.ref = reference
        result.isThis = name.kind == TK_THIS
        result.isSuper = name.kind == TK_SUPER
        if (!result.isThis && !result.isSuper) {
            if (let Some((left, arguments, right)) <- parseGenericSuffix(context)) {
                result.leftAnglePos = left
                result.typeArguments = arguments
                result.rightAnglePos = right
            }
        }
        span(result, name.pos)
    }

    /* Type arguments after a name, unless the angle bracket turns out to be a comparison. */
    func parseGenericSuffix(context: ExprContext): ?(ParsePosition, Array<?ParsedType>, ParsePosition) {
        if (!see(TK_LT)) {
            return None
        }
        let state = save()
        let parsed = match (tryTypeArguments()) {
            case Some(value) => value
            case None => return None
        }
        let isList = match (context) {
            case CommaList => true
            case _ => false
        }
        if (isList && parsed[1].size > 1) {
            for (argument in parsed[1]) {
                if (let Some(value) <- argument && !readsAsExpression(value)) {
                    return parsed
                }
            }
            let next = kind
            let closes = next == TK_RPAREN || next == TK_RSQUARE
            let continues = next == TK_LPAREN || next == TK_LSQUARE || next == TK_COMMA || next == TK_DOT ||
                next == TK_LCURL || isInfix(currentOperator()[0])
            if (!closes && !continues) {
                restore(state)
                return None
            }
        }
        parsed
    }

    static func readsAsExpression(argument: ParsedType): Bool {
        let nested = match (argument) {
            case simple: ParsedRefType => simple.typeArguments
            case qualified: ParsedQualifiedType => qualified.typeArguments
            case tuple: ParsedTupleType => tuple.fieldTypes
            case single: ParsedParenType => [single.typeNode]
            case _ => return false
        }
        for (item in nested) {
            if (let Some(value) <- item && !readsAsExpression(value)) {
                return false
            }
        }
        true
    }

    func parseCall(base: ParsedExpr): ParsedExpr {
        let call = ParsedCallExpr()
        call.baseFunc = base
        let (open, arguments, close) = parseArguments(TK_RPAREN, ")")
        call.leftParenPos = open
        call.args = arguments
        call.rightParenPos = close
        span(call, base.begin)
    }

    func parseArguments(closing: UInt16, closingText: String): (ParsePosition, Array<?ParsedFuncArg>, ParsePosition) {
        let open = advance()
        let arguments = ArrayList<?ParsedFuncArg>()
        while (!see(closing) && !see(TK_END)) {
            let argument = ParsedFuncArg()
            let begin = look.pos
            if (seeName() && ahead(1).kind == TK_COLON) {
                let name = advance()
                argument.name = name.value
                argument.namePos = name.pos
                argument.colonPos = advance().pos
            }
            if (see(TK_INOUT)) {
                argument.withInout = true
                argument.inoutPos = advance().pos
            }
            if (!seeExpression()) {
                throw expectedAfter("expression", "after '${last.value}'", last, explained: false)
            }
            argument.expr = parseExpression(context: ExprContext.CommaList)
            span(argument, begin)
            arguments.add(argument)
            if (!see(TK_COMMA)) {
                break
            }
            argument.commaPos = advance().pos
            if (see(TK_END)) {
                throw expectedAfter("expression", "after ','", last, explained: false)
            }
        }
        let close = expectClosing(open, closing, closingText)
        (open.pos, arguments.toArray(), close.pos)
    }

    func parseSubscript(base: ParsedExpr): ParsedExpr {
        let result = ParsedSubscriptExpr()
        result.baseExpr = base
        let open = advance()
        result.leftSquarePos = open.pos
        let indexes = ArrayList<?ParsedExpr>()
        let commas = ArrayList<ParsePosition>()
        while (true) {
            if (see(TK_RANGEOP) || see(TK_CLOSEDRANGEOP)) {
                let sign = advance()
                let range = ParsedRangeExpr()
                fillRange(range, sign.kind, sign.pos, ExprContext.CommaList)
                indexes.add(span(range, sign.pos))
            } else {
                indexes.add(parseExpression(context: ExprContext.CommaList))
            }
            if (!see(TK_COMMA)) {
                break
            }
            commas.add(advance().pos)
        }
        result.indexExprs = indexes.toArray()
        result.commaPosVec = commas.toArray()
        result.rightSquarePos = expectClosing(open, TK_RSQUARE, "]").pos
        span(result, base.begin)
    }

    func parsePrimitiveHead(): ParsedExpr {
        let begin = look.pos
        if (ahead(1).kind == TK_LPAREN) {
            let result = ParsedTypeConvExpr()
            result.typeNode = parseType()
            let open = advance()
            result.leftParenPos = open.pos
            result.expr = parseExpression()
            result.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
            return span(result, begin)
        }
        if (ahead(1).kind != TK_DOT) {
            throw expected("expression")
        }
        let result = ParsedPrimitiveTypeExpr()
        result.kind = SyntaxParser.primitiveCode(advance().kind)
        span(result, begin)
    }

    func parseParenthesised(context: ExprContext): ParsedExpr {
        if (ahead(1).kind == TK_RPAREN) {
            return parseUnitLiteral()
        }
        let open = advance()
        let inner = if (inCondition(context)) {
            context
        } else {
            ExprContext.CommaList
        }
        let (items, commas) = parseExpressionList(TK_RPAREN, context: inner)
        let close = expectClosing(open, TK_RPAREN, ")")
        if (items.size == 1 && commas.isEmpty()) {
            let single = ParsedParenExpr()
            single.leftParenPos = open.pos
            single.expr = items[0]
            single.rightParenPos = close.pos
            return span(single, open.pos)
        }
        let tuple = ParsedTupleLit()
        tuple.leftParenPos = open.pos
        tuple.children = items
        tuple.commaPosVec = commas
        tuple.rightParenPos = close.pos
        span(tuple, open.pos)
    }

    func parseExpressionList(closing: UInt16, context!: ExprContext = ExprContext.CommaList):
        (Array<?ParsedExpr>, Array<ParsePosition>) {
        let items = ArrayList<?ParsedExpr>()
        let commas = ArrayList<ParsePosition>()
        while (!see(closing)) {
            if (!seeExpression() && !(inCondition(context) && see(TK_LET))) {
                throw expectedAfter("expression", "after '${last.value}'", last, explained: false)
            }
            items.add(parseExpression(context: context))
            if (!see(TK_COMMA)) {
                break
            }
            commas.add(advance().pos)
        }
        (items.toArray(), commas.toArray())
    }

    func parseArrayLiteral(): ParsedExpr {
        let open = advance()
        let (items, commas) = parseExpressionList(TK_RSQUARE)
        let result = ParsedArrayLit()
        result.leftCurlPos = open.pos
        result.children = items
        result.commaPosVec = commas
        result.rightCurlPos = expectClosing(open, TK_RSQUARE, "]").pos
        span(result, open.pos)
    }
}

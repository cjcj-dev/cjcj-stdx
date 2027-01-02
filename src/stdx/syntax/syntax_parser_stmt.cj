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
    func parseAtom(context: ExprContext): ParsedExpr {
        let begin = look.pos
        let current = kind
        if (seeLiteral()) {
            return parseLiteral()
        }
        if (current == TK_THIS || current == TK_SUPER || seeName()) {
            return parseReference(context: context)
        }
        if (current == TK_LPAREN) {
            return parseParenthesised(context)
        }
        if (current == TK_LSQUARE) {
            return parseArrayLiteral()
        }
        if (current == TK_LCURL) {
            return parseLambda()
        }
        if (current == TK_IF) {
            return parseIf()
        }
        if (current == TK_MATCH) {
            return parseMatch()
        }
        if (current == TK_TRY) {
            return parseTry()
        }
        if (current == TK_FOR) {
            return parseForIn()
        }
        if (current == TK_WHILE) {
            return parseWhile()
        }
        if (current == TK_DO) {
            return parseDoWhile()
        }
        if (current == TK_SPAWN) {
            return parseSpawn()
        }
        if (current == TK_SYNCHRONIZED) {
            return parseSynchronized()
        }
        if (current == TK_QUOTE) {
            return parseQuote()
        }
        if (current == TK_RETURN) {
            let result = ParsedReturnExpr()
            result.returnPos = advance().pos
            if (!newlineSkipped && seeExpression()) {
                result.expr = parseExpression(context: context)
            }
            return span(result, begin)
        }
        if (current == TK_THROW) {
            let result = ParsedThrowExpr()
            advance()
            result.expr = parseExpression(context: context)
            return span(result, begin)
        }
        if (current == TK_PERFORM) {
            let result = ParsedPerformExpr()
            advance()
            result.expr = parseExpression(context: context)
            return span(result, begin)
        }
        if (current == TK_RESUME) {
            return parseResume()
        }
        if (current == TK_BREAK || current == TK_CONTINUE) {
            let result = ParsedJumpExpr()
            result.isBreak = current == TK_BREAK
            advance()
            return span(result, begin)
        }
        if (current == TK_WILDCARD) {
            return parseWildcard()
        }
        if (current == TK_UNSAFE) {
            let position = advance().pos
            let block = parseBlock("unsafe")
            block.isUnsafe = true
            block.unsafePos = position
            block.begin = position
            return block
        }
        if (current == TK_EXCLAVE) {
            advance()
            let result = ParsedExclaveExpr()
            result.body = parseBlock("exclave")
            return span(result, begin)
        }
        if (current == TK_VARRAY) {
            let result = ParsedArrayExpr()
            result.isValueArray = true
            result.typeNode = parseType()
            if (!see(TK_LPAREN)) {
                throw report("expected '('", "expected '(' here")
            }
            let (open, arguments, close) = parseArguments(TK_RPAREN, ")")
            result.leftParenPos = open
            result.args = arguments
            result.rightParenPos = close
            return span(result, begin)
        }
        if (current >= TK_INT8 && current <= TK_UNIT) {
            return parsePrimitiveHead()
        }
        if (current == TK_AT || current == TK_AT_EXCL) {
            return parseAnnotatedExpression()
        }
        throw expected("expression")
    }

    func parseLambda(arrowOptional!: Bool = false): ParsedLambdaExpr {
        let open = advance()
        let state = save()
        let body = ParsedFuncBody()
        let parameters = ParsedFuncParamList()
        parameters.begin = look.pos
        parameters.end = look.pos
        var arrow: ?ParsePosition = None
        try {
            parameters.params = parseLambdaParameters()
            arrow = acceptDoubleArrow()
        } catch (_: ParseFailure) {
            arrow = None
        }
        if (let Some(position) <- arrow) {
            body.arrowPos = position
            if (parameters.params.size > 0) {
                parameters.begin = parameters.params[0].getOrThrow().begin
                parameters.end = parameters.params[parameters.params.size - 1].getOrThrow().end
            }
        } else {
            restore(state)
            parameters.params = []
            if (!arrowOptional) {
                let _ = expected("'=>' in lambda expression")
            }
        }
        body.paramList = parameters
        let inner = ParsedBlock()
        inner.leftCurlPos = open.pos
        inner.body = parseStatements()
        inner.rightCurlPos = expectClosing(open, TK_RCURL, "}").pos
        span(inner, open.pos)
        body.hasBody = true
        body.body = inner
        span(body, open.pos)
        let lambda = ParsedLambdaExpr()
        lambda.body = body
        span(lambda, open.pos)
    }

    func parseLambdaParameters(): Array<?ParsedFuncParam> {
        let parameters = ArrayList<?ParsedFuncParam>()
        while (!seeDoubleArrow()) {
            let parameter = ParsedFuncParam()
            let begin = look.pos
            let name = if (see(TK_WILDCARD)) {
                advance()
            } else {
                expectName("in lambda parameter")
            }
            parameter.declBase.identifier = name.value
            parameter.declBase.identifierPos = name.pos
            if (see(TK_COLON)) {
                parameter.colonPos = advance().pos
                parameter.typeNode = parseType()
            }
            span(parameter, begin)
            parameters.add(parameter)
            if (!see(TK_COMMA)) {
                break
            }
            parameter.commaPos = advance().pos
        }
        parameters.toArray()
    }

    /* Statements */
    func parseBlock(_: String): ParsedBlock {
        if (!see(TK_LCURL)) {
            throw report("expected '{'", "expected '{' here")
        }
        let open = advance()
        let block = ParsedBlock()
        block.leftCurlPos = open.pos
        block.body = parseStatements()
        block.rightCurlPos = expectClosing(open, TK_RCURL, "}").pos
        span(block, open.pos)
    }

    func parseStatements(untilCase!: Bool = false): Array<?ParsedNode> {
        let wasSkipping = skippingNewlines
        skippingNewlines = true
        let items = ArrayList<?ParsedNode>()
        skipTerminators()
        while (!see(TK_RCURL) && !see(TK_END) && !(untilCase && see(TK_CASE))) {
            let start = offset
            try {
                items.add(parseStatement())
                if (!skipTerminators() && !see(TK_RCURL) && !see(TK_END) && !(untilCase && see(TK_CASE))) {
                    throw expected("';' or '<NL>'")
                }
            } catch (_: ParseFailure) {
                let failed = offset
                recover(start)
                if (offset != failed && see(TK_RCURL)) {
                    let _ = expectedStatement()
                }
                skipTerminators()
            }
        }
        skippingNewlines = wasSkipping
        items.toArray()
    }

    func parseStatement(): ParsedNode {
        if (seeMacroCall()) {
            return parseMacroStatement()
        }
        if (seeDeclaration()) {
            return parseDeclaration(DeclScope.Local)
        }
        if (seeExpression()) {
            return parseExpression()
        }
        throw expectedStatement()
    }

    func expectedStatement(): ParseFailure {
        expected("expression or declaration")
    }

    func parseGuardedHead(keyword: String): (ParsedToken, ParsedExpr, ParsedToken) {
        if (!see(TK_LPAREN)) {
            throw expectedAfter("'('", "after '${keyword}'", last, explained: false)
        }
        let open = advance()
        let condition = parseExpression(context: ExprContext.Condition)
        (open, condition, expectClosing(open, TK_RPAREN, ")"))
    }

    func parseIf(): ParsedExpr {
        let result = ParsedIfExpr()
        let begin = advance().pos
        result.ifPos = begin
        let (open, condition, close) = parseGuardedHead("if")
        result.leftParenPos = open.pos
        result.condExpr = condition
        result.rightParenPos = close.pos
        result.body = parseBlock("if")
        if (see(TK_ELSE)) {
            result.hasElse = true
            result.elsePos = advance().pos
            if (see(TK_IF)) {
                let nested = parseIf()
                if (let Some(chained) <- (nested as ParsedIfExpr)) {
                    chained.isElseIf = true
                }
                result.elseBody = nested
            } else {
                result.elseBody = parseBlock("else")
            }
        }
        span(result, begin)
    }

    func parseWhile(): ParsedExpr {
        let result = ParsedWhileExpr()
        let begin = advance().pos
        result.whilePos = begin
        let (open, condition, close) = parseGuardedHead("while")
        result.leftParenPos = open.pos
        result.condExpr = condition
        result.rightParenPos = close.pos
        result.body = parseBlock("while")
        span(result, begin)
    }

    func parseDoWhile(): ParsedExpr {
        let result = ParsedDoWhileExpr()
        let begin = advance().pos
        result.doPos = begin
        result.body = parseBlock("do")
        result.whilePos = expect(TK_WHILE, "while").pos
        let (open, condition, close) = parseGuardedHead("while")
        result.leftParenPos = open.pos
        result.condExpr = condition
        result.rightParenPos = close.pos
        span(result, begin)
    }

    func parseForIn(): ParsedExpr {
        let result = ParsedForInExpr()
        let begin = advance().pos
        if (!see(TK_LPAREN)) {
            throw report("expected '('", "expected '(' here")
        }
        let open = advance()
        result.leftParenPos = open.pos
        result.pattern = parsePattern(declaring: true)
        result.inPos = expect(TK_IN, "in").pos
        result.inExpr = parseExpression()
        if (see(TK_WHERE)) {
            result.ifPos = advance().pos
            result.patternGuard = parseExpression()
        }
        result.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
        result.body = parseBlock("for")
        span(result, begin)
    }

    func parseMatch(): ParsedExpr {
        let result = ParsedMatchExpr()
        let begin = advance().pos
        if (see(TK_LPAREN)) {
            let open = advance()
            result.matchMode = true
            result.leftParenPos = open.pos
            result.selector = parseExpression()
            result.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
        }
        if (!see(TK_LCURL)) {
            throw report("expected '{'", "expected '{' here")
        }
        let open = advance()
        result.leftCurlPos = open.pos
        let cases = ArrayList<?ParsedMatchCase>()
        let others = ArrayList<?ParsedMatchCaseOther>()
        while (see(TK_CASE)) {
            let position = advance().pos
            if (result.matchMode) {
                let branch = ParsedMatchCase()
                let (patterns, bars) = parseAlternatives()
                branch.patterns = patterns
                branch.bitOrPosVec = bars
                if (see(TK_WHERE)) {
                    branch.ifPos = advance().pos
                    branch.patternguard = parseExpression()
                }
                branch.arrowPos = expectCaseArrow()
                branch.exprOrDecls = parseCaseBody()
                cases.add(span(branch, position))
            } else {
                let branch = ParsedMatchCaseOther()
                let condition = parseExpression()
                if (let wildcard: ParsedWildcardExpr <- condition) {
                    wildcard.isAllowed = true
                }
                branch.matchExpr = condition
                branch.arrowPos = expectCaseArrow()
                branch.exprOrDecls = parseCaseBody()
                others.add(span(branch, position))
            }
        }
        if (cases.isEmpty() && others.isEmpty()) {
            throw expected("keyword 'case'")
        }
        result.matchCases = cases.toArray()
        result.matchCaseOthers = others.toArray()
        result.rightCurlPos = expectClosing(open, TK_RCURL, "}").pos
        span(result, begin)
    }

    func expectCaseArrow(): ParsePosition {
        match (acceptDoubleArrow()) {
            case Some(position) => position
            case None => throw expected("'=>'")
        }
    }

    func parseCaseBody(): ParsedBlock {
        let body = ParsedBlock()
        body.body = parseStatements(untilCase: true)
        if (body.body.isEmpty()) {
            throw report("expected expression or declaration", "expected expression or declaration here")
        }
        span(body, body.body[0].getOrThrow().begin)
    }

    func parseResources(result: ParsedTryExpr): Unit {
        let open = advance()
        result.isResourceSpec = true
        result.resourceSpecLparenPos = open.pos
        let resources = ArrayList<?ParsedVarDecl>()
        let commas = ArrayList<ParsePosition>()
        while (true) {
            let resource = ParsedVarDecl()
            let name = expectName("in try-with-resources")
            resource.declBase.identifier = name.value
            resource.declBase.identifierPos = name.pos
            if (see(TK_COLON)) {
                resource.colonPos = advance().pos
                resource.typeNode = parseType()
            }
            resource.assignPos = expect(TK_ASSIGN, "=").pos
            resource.initializer = parseExpression(context: ExprContext.CommaList)
            resources.add(span(resource, name.pos))
            if (!see(TK_COMMA)) {
                break
            }
            commas.add(advance().pos)
        }
        result.resourceSpec = resources.toArray()
        result.resourceSpecCommaPosVec = commas.toArray()
        result.resourceSpecRparenPos = expectClosing(open, TK_RPAREN, ")").pos
    }

    func parseTry(): ParsedExpr {
        let result = ParsedTryExpr()
        let begin = advance().pos
        if (see(TK_LPAREN)) {
            parseResources(result)
        }
        result.tryBlock = parseBlock("try")
        let blocks = ArrayList<?ParsedBlock>()
        let patterns = ArrayList<?ParsedPattern>()
        let positions = ArrayList<ParsePosition>()
        let opens = ArrayList<ParsePosition>()
        let closes = ArrayList<ParsePosition>()
        let handlers = ArrayList<?ParsedHandler>()
        while (see(TK_CATCH) || see(TK_HANDLE)) {
            let isCatch = see(TK_CATCH)
            let position = advance().pos
            let open = expect(TK_LPAREN, "(")
            let pattern = parseCaughtPattern(isCatch)
            let close = expectClosing(open, TK_RPAREN, ")").pos
            let block = parseBlock("catch")
            if (isCatch) {
                positions.add(position)
                opens.add(open.pos)
                patterns.add(pattern)
                closes.add(close)
                blocks.add(block)
            } else {
                let handler = ParsedHandler()
                handler.handlerPos = position
                handler.commandPattern = pattern
                handler.handleBlock = block
                handlers.add(span(handler, position))
            }
        }
        result.catchBlocks = blocks.toArray()
        result.catchPatterns = patterns.toArray()
        result.catchPosVec = positions.toArray()
        result.catchLeftParenPosVec = opens.toArray()
        result.catchRightParenPosVec = closes.toArray()
        result.handlers = handlers.toArray()
        if (see(TK_FINALLY)) {
            result.finallyPos = advance().pos
            result.finallyBlock = parseBlock("finally")
        }
        span(result, begin)
    }

    func parseCaughtPattern(isCatch: Bool): ParsedPattern {
        let begin = look.pos
        if (see(TK_WILDCARD) && ahead(1).kind != TK_COLON) {
            advance()
            return span(ParsedWildcardPattern(), begin)
        }
        let binding = parsePattern(declaring: true)
        let colon = expect(TK_COLON, ":").pos
        let types = ArrayList<?ParsedType>()
        let bars = ArrayList<ParsePosition>()
        types.add(parseType())
        while (see(TK_BITOR)) {
            bars.add(advance().pos)
            types.add(parseType())
        }
        if (isCatch) {
            let result = ParsedExceptTypePattern()
            result.patternPos = begin
            result.pattern = binding
            result.colonPos = colon
            result.types = types.toArray()
            result.bitOrPosVec = bars.toArray()
            return span(result, begin)
        }
        let result = ParsedCommandTypePattern()
        result.patternPos = begin
        result.pattern = binding
        result.colonPos = colon
        result.types = types.toArray()
        result.bitOrPosVec = bars.toArray()
        span(result, begin)
    }

    func parseResume(): ParsedExpr {
        let result = ParsedResumeExpr()
        let begin = advance().pos
        if (see(TK_WITH)) {
            result.withPos = advance().pos
            result.withExpr = parseExpression()
        } else if (see(TK_THROWING)) {
            result.throwingPos = advance().pos
            result.throwingExpr = parseExpression()
        }
        span(result, begin)
    }

    func parseSpawn(): ParsedExpr {
        let result = ParsedSpawnExpr()
        let begin = advance().pos
        result.spawnPos = begin
        if (see(TK_LPAREN)) {
            let open = advance()
            result.hasArg = true
            result.leftParenPos = open.pos
            result.spawnArgExpr = parseExpression()
            result.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
        }
        if (!see(TK_LCURL)) {
            throw report("expected '{'", "expected '{' here")
        }
        result.taskExpr = parseLambda(arrowOptional: true)
        span(result, begin)
    }

    func parseSynchronized(): ParsedExpr {
        let result = ParsedSynchronizedExpr()
        let begin = advance().pos
        result.syncPos = begin
        let open = expect(TK_LPAREN, "(")
        result.leftParenPos = open.pos
        result.mutexExpr = parseExpression()
        result.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
        result.body = parseBlock("synchronized")
        span(result, begin)
    }

    /* Quotation */
    func parseQuote(): ParsedExpr {
        let result = ParsedQuoteExpr()
        let begin = advance().pos
        if (!see(TK_LPAREN)) {
            throw report("expected '('", "expected '(' here")
        }
        let wasSkipping = skippingNewlines
        let open = advance()
        skippingNewlines = false
        result.leftParenPos = open.pos
        let parts = ArrayList<?ParsedExpr>()
        let run = ArrayList<?ParsedToken>()
        var depth = 0
        while (!see(TK_END) && !(depth == 0 && see(TK_RPAREN))) {
            if (see(TK_DOLLAR_IDENTIFIER) || see(TK_DOLLAR) && (SyntaxParser.isNameKind(ahead(1).kind) || ahead(1).kind == TK_LPAREN)) {
                addTokenPart(parts, run)
                parts.add(parseSplice())
                continue
            }
            if (see(TK_LPAREN)) {
                depth++
            } else if (see(TK_RPAREN)) {
                depth--
            }
            run.add(takeQuotedToken())
        }
        addTokenPart(parts, run)
        result.exprs = parts.toArray()
        result.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
        skippingNewlines = wasSkipping
        span(result, begin)
    }

    func addTokenPart(parts: ArrayList<?ParsedExpr>, run: ArrayList<?ParsedToken>): Unit {
        if (run.isEmpty()) {
            return
        }
        let part = ParsedTokenPart()
        part.tokens = run.toArray()
        part.begin = run[0].getOrThrow().pos
        part.end = run[run.size - 1].getOrThrow().end
        parts.add(part)
        run.clear()
    }

    func parseSplice(): ParsedExpr {
        let dollar = advance()
        if (dollar.kind == TK_DOLLAR && see(TK_LPAREN)) {
            skippingNewlines = true
            let open = advance()
            let splice = ParsedParenExpr()
            splice.leftParenPos = open.pos
            splice.expr = parseExpression()
            splice.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
            skippingNewlines = false
            return span(splice, dollar.pos)
        }
        let reference = ParsedReference()
        if (dollar.kind == TK_DOLLAR_IDENTIFIER) {
            reference.identifier = dollar.value.removePrefix("$")
            reference.identifierPos = dollar.pos.shift(1)
        } else {
            let name = advance()
            reference.identifier = name.value
            reference.identifierPos = name.pos
        }
        let splice = ParsedRefExpr()
        splice.ref = reference
        splice.isQuoteDollar = true
        span(splice, reference.identifierPos)
    }

    func takeQuotedToken(): ParsedToken {
        let token = advance()
        if (token.kind != TK_ILLEGAL || token.value != "\\" || see(TK_END)) {
            return token
        }
        let escaped = advance()
        ParsedToken(escaped.kind, escaped.value, token.pos, escaped.end)
    }

    /* Raw tokens up to the matching closing bracket, which is left as the lookahead. */
    func collectTokens(open: UInt16, close: UInt16): Array<?ParsedToken> {
        let collected = ArrayList<?ParsedToken>()
        var depth = 0
        while (!see(TK_END)) {
            if (see(TK_ILLEGAL) && look.value == "\\") {
                let next = ahead(1)
                if (next.kind == TK_LPAREN || next.kind == TK_RPAREN || next.kind == TK_LSQUARE || next.kind == TK_RSQUARE) {
                    advance()
                }
                collected.add(advance())
                continue
            }
            if (see(open)) {
                depth++
            } else if (see(close)) {
                if (depth == 0) {
                    break
                }
                depth--
            }
            collected.add(advance())
        }
        collected.toArray()
    }
}

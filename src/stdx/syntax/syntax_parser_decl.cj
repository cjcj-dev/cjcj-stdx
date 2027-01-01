/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.collection.*

enum DeclScope {
    | TopLevel
    | Local
    | Member(String)
    | EnumMember

    prop isTopLevel: Bool {
        get() {
            match (this) {
                case TopLevel => true
                case _ => false
            }
        }
    }

    prop isLocal: Bool {
        get() {
            match (this) {
                case Local => true
                case _ => false
            }
        }
    }

    prop owner: String {
        get() {
            match (this) {
                case Member(name) => name
                case _ => ""
            }
        }
    }
}

let BUILTIN_ANNOTATIONS: HashSet<String> = HashSet<String>(
    ["JavaMirror", "JavaImpl", "JavaHasDefault", "ObjCMirror", "ObjCImpl", "ForeignGetterName", "ForeignSetterName",
        "ObjCInit", "ObjCOptional", "ForeignName", "CallingConv", "C", "Attribute", "Intrinsic", "OverflowThrowing",
        "OverflowWrapping", "OverflowSaturating", "When", "FastNative", "Annotation", "Deprecated", "Frozen",
        "EnsurePreparedToMock", "NonProduct", "NoHeapAlloc", "Java", "ObjC", "CompilerPlugin"])

extend SyntaxParser {
    func isBuiltinAnnotation(name: ParsedToken): Bool {
        name.kind == TK_IDENTIFIER && BUILTIN_ANNOTATIONS.contains(name.value)
    }

    func seeBuiltinAnnotation(): Bool {
        see(TK_AT) && isBuiltinAnnotation(ahead(1))
    }

    static func isOverflowAnnotation(name: String): Bool {
        name == "OverflowThrowing" || name == "OverflowWrapping" || name == "OverflowSaturating"
    }

    /* Overflow annotations apply to lambda expressions as well as to declarations. */
    func seeAnnotatedLambda(): Bool {
        see(TK_AT) && SyntaxParser.isOverflowAnnotation(ahead(1).value) && ahead(2).kind == TK_LCURL
    }

    func seeMacroCall(): Bool {
        see(TK_AT_EXCL) || (see(TK_AT) && SyntaxParser.isNameKind(ahead(1).kind) && !isBuiltinAnnotation(ahead(1)))
    }

    static func isDeclarationKeyword(kind: UInt16): Bool {
        kind == TK_FUNC || kind == TK_MACRO || kind == TK_LET || kind == TK_VAR || kind == TK_CONST || kind == TK_ENUM ||
            kind == TK_TYPE || kind == TK_STRUCT || kind == TK_CLASS || kind == TK_INTERFACE || kind == TK_MAIN ||
            kind == TK_EXTEND || kind == TK_PROP || kind == TK_INIT
    }

    func seeModifier(): Bool {
        let current = kind
        let next = ahead(1).kind
        if (current == TK_EXCLAVE) {
            return next != TK_LCURL
        }
        if (current == TK_UNSAFE || current == TK_FOREIGN) {
            return next != TK_LCURL || current == TK_FOREIGN
        }
        if (current == TK_CONST) {
            return isDeclarationKeyword(next) || (next >= TK_STATIC && next <= TK_OPERATOR) ||
                (SyntaxParser.isNameKind(next) && ahead(2).kind == TK_LPAREN)
        }
        if (isContextualKeywordKind(current)) {
            return !(next < TK_WILDCARD && next != TK_BITNOT && next != TK_AT) && next != TK_END &&
                current != TK_FEATURES
        }
        current >= TK_STATIC && current <= TK_OPERATOR && current != TK_INOUT
    }

    func seeDeclaration(): Bool {
        seeModifier() || isDeclarationKeyword(kind) || (seeBuiltinAnnotation() && !seeAnnotatedLambda()) ||
            (see(TK_BITNOT) && ahead(1).kind == TK_INIT)
    }

    /* Annotations and modifiers */
    func parseAnnotations(): Array<?ParsedAnnotation> {
        let annotations = ArrayList<?ParsedAnnotation>()
        while (seeBuiltinAnnotation()) {
            annotations.add(parseAnnotation())
            skipTerminators()
        }
        annotations.toArray()
    }

    func parseAnnotation(): ParsedAnnotation {
        let sign = advance()
        let name = advance()
        let annotation = ParsedAnnotation()
        annotation.identifier = name.value
        annotation.identPos = name.pos
        annotation.isCompileTimeVisible = sign.kind == TK_AT_EXCL
        if (see(TK_LSQUARE) && !newlineSkipped) {
            if (name.value == "Attribute") {
                parseAttributeTokens(annotation)
            } else if (name.value == "When") {
                let open = advance()
                annotation.leftSquarePos = open.pos
                annotation.condExpr = parseExpression()
                annotation.rightSquarePos = expectClosing(open, TK_RSQUARE, "]").pos
            } else {
                let (open, arguments, close) = parseArguments(TK_RSQUARE, "]")
                annotation.leftSquarePos = open
                annotation.args = arguments
                annotation.rightSquarePos = close
            }
        }
        span(annotation, sign.pos)
    }

    func parseAttributeTokens(annotation: ParsedAnnotation): Unit {
        let open = advance()
        annotation.leftSquarePos = open.pos
        let attributes = ArrayList<?ParsedToken>()
        let commas = ArrayList<ParsePosition>()
        while (true) {
            if (!seeName() && !see(TK_STRING_LITERAL)) {
                throw expected("identifier or string literal")
            }
            attributes.add(advance())
            if (!see(TK_COMMA)) {
                break
            }
            commas.add(advance().pos)
        }
        annotation.attrs = attributes.toArray()
        annotation.attrCommasPos = commas.toArray()
        annotation.rightSquarePos = expectClosing(open, TK_RSQUARE, "]").pos
    }

    /* The arguments of a custom annotation: `[...]` and nothing else. */
    func parseAnnotationArguments(): ParsedAnnotation {
        let annotation = ParsedAnnotation()
        let begin = look.pos
        if (see(TK_LSQUARE)) {
            let (open, arguments, close) = parseArguments(TK_RSQUARE, "]")
            annotation.leftSquarePos = open
            annotation.args = arguments
            annotation.rightSquarePos = close
        }
        span(annotation, begin)
    }

    func parseModifiers(): Array<?ParsedModifier> {
        let modifiers = ArrayList<?ParsedModifier>()
        while (seeModifier()) {
            let token = advance()
            let modifier = ParsedModifier()
            modifier.kind = token.kind
            modifier.isExplicit = true
            modifiers.add(span(modifier, token.pos))
            if (token.kind == TK_FOREIGN && see(TK_LCURL)) {
                break
            }
        }
        modifiers.toArray()
    }

    /* Macro calls */
    func parseInvocation(scope: DeclScope): ParsedMacroInvocation {
        let invocation = ParsedMacroInvocation()
        let sign = advance()
        invocation.atPos = sign.pos
        invocation.isCompileTimeVisible = sign.kind == TK_AT_EXCL
        let first = expectName("after '@'")
        var name = first
        var full = first.value
        while (see(TK_DOT) && !newlineSkipped) {
            advance()
            name = expectName("after '.' in qualified name")
            full = "${full}.${name.value}"
        }
        invocation.fullName = full
        invocation.identifier = name.value
        invocation.identifierPos = first.pos
        let wasSkipping = skippingNewlines
        if (see(TK_LSQUARE) && !newlineSkipped) {
            skippingNewlines = false
            let open = advance()
            invocation.leftSquarePos = open.pos
            invocation.attrs = collectTokens(TK_LSQUARE, TK_RSQUARE)
            invocation.rightSquarePos = expectClosing(open, TK_RSQUARE, "]").pos
            skippingNewlines = wasSkipping
        }
        if (see(TK_LPAREN) && !newlineSkipped) {
            skippingNewlines = false
            let open = advance()
            invocation.hasParenthesis = true
            invocation.leftParenPos = open.pos
            invocation.args = collectTokens(TK_LPAREN, TK_RPAREN)
            invocation.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
            skippingNewlines = wasSkipping
            return invocation
        }
        skipTerminators()
        let start = offset
        let declarations = ArrayList<?ParsedDecl>()
        if (!seeDeclaration() && !seeMacroCall() && !seeName()) {
            throw report("expected declaration", "expected declaration here")
        }
        parseDeclarationsInto(scope, declarations)
        invocation.decl = declarations[0]
        let arguments = ArrayList<?ParsedToken>()
        for (i in start..offset where tokens[i].kind != TK_COMMENT) {
            arguments.add(tokens[i])
        }
        invocation.args = arguments.toArray()
        invocation
    }

    func parseMacroDeclaration(scope: DeclScope, annotations: Array<?ParsedAnnotation>,
        modifiers: Array<?ParsedModifier>): ParsedDecl {
        let begin = look.pos
        let invocation = parseInvocation(scope)
        let result = ParsedMacroExpandDecl()
        result.invocation = invocation
        result.declBase.identifier = invocation.identifier
        result.declBase.identifierPos = invocation.identifierPos
        result.declBase.annotations = annotations
        result.declBase.modifiers = modifiers
        result.node.astKind = "macro_expand_decl"
        span(result, begin)
    }

    func parseMacroStatement(): ParsedNode {
        let state = save()
        let invocation = parseInvocation(DeclScope.Local)
        restore(state)
        if (invocation.hasParenthesis) {
            return parseExpression()
        }
        parseMacroDeclaration(DeclScope.Local, [], [])
    }

    func parseAnnotatedExpression(): ParsedExpr {
        let begin = look.pos
        if (!seeMacroCall()) {
            parseAnnotations()
            return parseLambda()
        }
        let invocation = parseInvocation(DeclScope.Local)
        let result = ParsedMacroExpandExpr()
        result.invocation = invocation
        result.identifier = invocation.identifier
        result.identifierPos = invocation.identifierPos
        span(result, begin)
    }

    /* Declarations */
    func parseDeclarationsInto(scope: DeclScope, sink: ArrayList<?ParsedDecl>): Unit {
        let annotations = parseAnnotations()
        let modifiers = parseModifiers()
        if (scope.isTopLevel && see(TK_LCURL) && modifiers.size > 0) {
            if (let Some(modifier) <- modifiers[modifiers.size - 1] && modifier.kind == TK_FOREIGN) {
                let open = advance()
                skipTerminators()
                while (!see(TK_RCURL) && !see(TK_END)) {
                    let inner = parseAnnotations()
                    let begin = look.pos
                    let inherited = ArrayList<?ParsedModifier>()
                    for (modifier in modifiers) {
                        let copy = ParsedModifier()
                        copy.kind = modifier.getOrThrow().kind
                        copy.isExplicit = true
                        copy.begin = begin
                        copy.end = begin
                        inherited.add(copy)
                    }
                    sink.add(parseSingle(scope, concat(annotations, inner), inherited.toArray()))
                    skipTerminators()
                }
                expectClosing(open, TK_RCURL, "}")
                return
            }
        }
        sink.add(parseSingle(scope, annotations, modifiers))
    }

    static func concat(first: Array<?ParsedAnnotation>, second: Array<?ParsedAnnotation>): Array<?ParsedAnnotation> {
        let all = ArrayList<?ParsedAnnotation>()
        all.add(all: first)
        all.add(all: second)
        all.toArray()
    }

    func parseDeclaration(scope: DeclScope): ParsedDecl {
        let declarations = ArrayList<?ParsedDecl>()
        parseDeclarationsInto(scope, declarations)
        declarations[0].getOrThrow()
    }

    func parseSingle(scope: DeclScope, annotations: Array<?ParsedAnnotation>,
        modifiers: Array<?ParsedModifier>): ParsedDecl {
        var begin = look.pos
        if (modifiers.size > 0) {
            begin = modifiers[0].getOrThrow().begin
        }
        if (annotations.size > 0 && annotations[0].getOrThrow().begin < begin) {
            begin = annotations[0].getOrThrow().begin
        }
        let current = kind
        let result = if (seeMacroCall()) {
            parseMacroDeclaration(scope, annotations, modifiers)
        } else if (current == TK_LET || current == TK_VAR || current == TK_CONST) {
            parseVariable()
        } else if (current == TK_FUNC) {
            parseFunction(scope, modifiers)
        } else if (current == TK_MACRO) {
            parseMacroDefinition()
        } else if (current == TK_CLASS) {
            parseClass()
        } else if (current == TK_INTERFACE) {
            parseInterface()
        } else if (current == TK_STRUCT) {
            parseStruct()
        } else if (current == TK_ENUM) {
            parseEnum()
        } else if (current == TK_TYPE) {
            parseTypeAlias()
        } else if (current == TK_EXTEND) {
            parseExtend()
        } else if (current == TK_MAIN) {
            parseMain()
        } else if (current == TK_PROP) {
            parseProperty()
        } else if (current == TK_INIT || (current == TK_BITNOT && ahead(1).kind == TK_INIT)) {
            parseInit()
        } else if (seeName() && look.value == scope.owner && !scope.owner.isEmpty()) {
            parsePrimaryConstructor()
        } else {
            for (item in annotations) {
                let annotation = item.getOrThrow()
                if (SyntaxParser.isOverflowAnnotation(annotation.identifier)) {
                    let target = look
                    sink.error(annotation.begin, annotation.end,
                        "unexpected annotation '@${annotation.identifier}' on ${target.value}", "unexpected annotation here",
                        related: RelatedRange(target.pos, target.end, "on ${target.value}"))
                }
            }
            throw expected("declaration")
        }
        result.declBase.annotations = annotations
        result.declBase.modifiers = if (result.declBase.isConst) {
            withConst(modifiers, result.declBase.keywordPos)
        } else {
            modifiers
        }
        if (begin < result.begin) {
            result.begin = begin
        }
        result
    }

    /* The `const` keyword of a constant counts as its last modifier. */
    static func withConst(modifiers: Array<?ParsedModifier>, position: ParsePosition): Array<?ParsedModifier> {
        let all = ArrayList<?ParsedModifier>()
        all.add(all: modifiers)
        let constant = ParsedModifier()
        constant.kind = TK_CONST
        constant.isExplicit = true
        constant.begin = position
        constant.end = position.shift(5)
        all.add(constant)
        all.toArray()
    }

    func named<T>(decl: T, name: ParsedToken): T where T <: ParsedDecl {
        decl.declBase.identifier = name.value
        decl.declBase.identifierPos = name.pos
        decl
    }

    func parseVariable(): ParsedDecl {
        let start = offset
        let keyword = advance()
        let next = ahead(1).kind
        if (see(TK_WILDCARD) || see(TK_LPAREN) || (seeName() && (next == TK_LPAREN || next == TK_DOT || next == TK_LT))) {
            let result = ParsedVarWithPatternDecl()
            result.declBase.keywordPos = keyword.pos
            result.declBase.isConst = keyword.kind == TK_CONST
            result.isVar = keyword.kind == TK_VAR
            result.pattern = parsePattern(declaring: true)
            if (see(TK_COLON)) {
                result.colonPos = advance().pos
                result.typeNode = parseType()
            }
            if (see(TK_ASSIGN)) {
                result.assignPos = advance().pos
                result.initializer = parseInitializer()
            }
            return span(result, keyword.pos)
        }
        if (!seeName()) {
            let failure = expectedAfter("identifier or pattern", "after '${keyword.value}'", keyword, explained: false)
            // Without a name the rest of the line says nothing about what follows it.
            recover(start)
            throw failure
        }
        let result = named(ParsedVarDecl(), advance())
        result.declBase.keywordPos = keyword.pos
        result.declBase.isConst = keyword.kind == TK_CONST
        result.isVar = keyword.kind == TK_VAR
        if (see(TK_COLON)) {
            result.colonPos = advance().pos
            result.typeNode = parseType()
        }
        if (see(TK_ASSIGN)) {
            result.assignPos = advance().pos
            result.initializer = parseInitializer()
        }
        if (result.typeNode.isNone() && result.initializer.isNone()) {
            sink.error(last.end, last.end.shift(1),
                "variable declaration '${result.declBase.identifier}' needs either type or initializer", "")
        }
        span(result, keyword.pos)
    }

    func parseInitializer(): ParsedExpr {
        if (!seeExpression()) {
            throw expectedAfter("expression", "after '='", last, explained: false)
        }
        parseExpression()
    }

    /* Functions */
    func expectDeclaredName(keyword: ParsedToken): ParsedToken {
        if (!seeName()) {
            throw expectedAfter("a ${keyword.value} name", "after keyword '${keyword.value}'", keyword)
        }
        advance()
    }

    func parseFunction(scope: DeclScope, modifiers: Array<?ParsedModifier>): ParsedDecl {
        let keyword = advance()
        var isOperator = false
        for (modifier in modifiers) {
            if (let Some(value) <- modifier && value.kind == TK_OPERATOR) {
                isOperator = true
            }
        }
        let result = ParsedFuncDecl()
        result.declBase.keywordPos = keyword.pos
        if (isOperator && !seeName()) {
            let position = look.pos
            let (operatorKind, width) = currentOperator()
            if (see(TK_LSQUARE) || see(TK_LPAREN)) {
                let isIndex = see(TK_LSQUARE)
                result.leftParenPos = advance().pos
                result.rightParenPos = if (isIndex) {
                    expect(TK_RSQUARE, "]").pos
                } else {
                    expect(TK_RPAREN, ")").pos
                }
                result.declBase.identifier = if (isIndex) {
                    "[]"
                } else {
                    "()"
                }
            } else {
                for (_ in 0..width) {
                    advance()
                }
                result.declBase.identifier = TOKEN_TEXTS[Int64(operatorKind)]
            }
            result.declBase.identifierPos = position
        } else {
            named(result, expectDeclaredName(keyword))
        }
        let isMember = !scope.isLocal && !scope.isTopLevel
        let (body, generic) = parseFunctionRest(allowThis: isMember)
        result.funcBody = body
        result.declBase.generic = generic
        span(result, keyword.pos)
    }

    func parseFunctionRest(allowThis!: Bool = false, hasResult!: Bool = true): (ParsedFuncBody, ?ParsedGeneric) {
        let body = ParsedFuncBody()
        let generic = parseGenericParameters()
        let parameters = parseParameters()
        body.paramList = parameters
        if (hasResult && see(TK_COLON)) {
            body.colonPos = advance().pos
            body.retType = parseType(allowThis: allowThis)
        }
        let constrained = parseConstraints(generic)
        body.generic = constrained
        if (see(TK_LCURL)) {
            body.body = parseBlock("function")
            body.hasBody = true
        }
        (span(body, parameters.begin), constrained)
    }

    func parseParameters(): ParsedFuncParamList {
        if (!see(TK_LPAREN)) {
            throw report("expected '('", "expected '(' here")
        }
        let open = advance()
        let list = ParsedFuncParamList()
        list.leftParenPos = open.pos
        let parameters = ArrayList<?ParsedFuncParam>()
        var hasNamed = false
        while (!see(TK_RPAREN)) {
            if (see(TK_ELLIPSIS)) {
                advance()
                break
            }
            if (see(TK_THIS) && ahead(1).kind == TK_AT) {
                advance()
                skipLocality()
                if (see(TK_COMMA)) {
                    advance()
                    continue
                }
                break
            }
            let parameter = try {
                parseParameter(open)
            } catch (_: ParseFailure) {
                break
            }
            if (!parameter.isNamedParam && hasNamed) {
                sink.error(parameter.begin, parameter.end, "unnamed parameters must come before named parameters", "")
            }
            hasNamed = hasNamed || parameter.isNamedParam
            parameters.add(parameter)
            if (!see(TK_COMMA)) {
                break
            }
            parameter.commaPos = advance().pos
        }
        list.params = parameters.toArray()
        list.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
        span(list, open.pos)
    }

    func parseParameter(open: ParsedToken): ParsedFuncParam {
        let begin = look.pos
        let annotations = parseAnnotations()
        if (seeMacroCall()) {
            let result = ParsedMacroExpandParam()
            result.declBase.annotations = annotations
            let invocation = ParsedMacroInvocation()
            let sign = advance()
            invocation.atPos = sign.pos
            invocation.isCompileTimeVisible = sign.kind == TK_AT_EXCL
            let name = expectName("after '@'")
            invocation.identifier = name.value
            invocation.fullName = name.value
            invocation.identifierPos = name.pos
            if (see(TK_LSQUARE)) {
                let open = advance()
                invocation.leftSquarePos = open.pos
                invocation.attrs = collectTokens(TK_LSQUARE, TK_RSQUARE)
                invocation.rightSquarePos = expectClosing(open, TK_RSQUARE, "]").pos
            }
            if (see(TK_LPAREN)) {
                let open = advance()
                invocation.hasParenthesis = true
                invocation.leftParenPos = open.pos
                invocation.args = collectTokens(TK_LPAREN, TK_RPAREN)
                invocation.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
            } else {
                invocation.decl = parseParameter(open)
            }
            result.invocation = invocation
            result.node.astKind = "macro_expand_param"
            return span(result, begin)
        }
        let result = ParsedFuncParam()
        result.declBase.annotations = annotations
        result.declBase.modifiers = parseModifiers()
        if (see(TK_LET) || see(TK_VAR)) {
            result.isVar = see(TK_VAR)
            result.declBase.keywordPos = advance().pos
            result.hasLetOrVar = true
            result.isMemberParam = true
        }
        let name = if (see(TK_WILDCARD)) {
            advance()
        } else if (seeName()) {
            advance()
        } else {
            let separator = if (last.kind == TK_COMMA) {
                last
            } else {
                open
            }
            throw expectedAfter("a argument name", "after '${separator.value}' in parameter list", separator)
        }
        named(result, name)
        if (see(TK_NOT)) {
            result.isNamedParam = true
            result.notMarkPos = advance().pos
        }
        if (!see(TK_COLON)) {
            throw expected("':'")
        }
        result.colonPos = advance().pos
        result.typeNode = parseType()
        if (see(TK_ASSIGN)) {
            result.assignPos = advance().pos
            result.assignment = parseExpression(context: ExprContext.CommaList)
        }
        span(result, begin)
    }

    func parseMain(): ParsedDecl {
        let keyword = advance()
        let result = named(ParsedMainDecl(), keyword)
        result.declBase.keywordPos = keyword.pos
        let (body, _) = parseFunctionRest()
        result.funcBody = body
        span(result, keyword.pos)
    }

    func parseMacroDefinition(): ParsedDecl {
        let keyword = advance()
        let result = named(ParsedMacroDecl(), expectDeclaredName(keyword))
        result.declBase.keywordPos = keyword.pos
        let (body, generic) = parseFunctionRest()
        result.funcBody = body
        result.declBase.generic = generic
        span(result, keyword.pos)
    }

    func parseInit(): ParsedDecl {
        let begin = look.pos
        let result = ParsedFuncDecl()
        let isFinalizer = accept(TK_BITNOT)
        let keyword = advance()
        result.declBase.identifier = if (isFinalizer) {
            "~init"
        } else {
            "init"
        }
        result.declBase.identifierPos = begin
        result.declBase.keywordPos = keyword.pos
        let (body, _) = parseFunctionRest(hasResult: false)
        result.funcBody = body
        span(result, begin)
    }

    func parsePrimaryConstructor(): ParsedDecl {
        let name = advance()
        let result = named(ParsedPrimaryCtorDecl(), name)
        let (body, _) = parseFunctionRest(hasResult: false)
        result.funcBody = body
        span(result, name.pos)
    }

    func parseProperty(): ParsedDecl {
        let keyword = advance()
        let result = named(ParsedPropDecl(), expectDeclaredName(keyword))
        result.declBase.keywordPos = keyword.pos
        result.colonPos = expect(TK_COLON, ":").pos
        result.typeNode = parseType()
        if (see(TK_LCURL)) {
            let open = advance()
            result.leftCurlPos = open.pos
            let getters = ArrayList<?ParsedFuncDecl>()
            let setters = ArrayList<?ParsedFuncDecl>()
            skipTerminators()
            while (!see(TK_RCURL) && !see(TK_END)) {
                let annotations = parseAnnotations()
                let name = expectName("in property")
                let accessor = named(ParsedFuncDecl(), name)
                accessor.declBase.keywordPos = name.pos
                accessor.declBase.annotations = annotations
                if (name.value == "get") {
                    accessor.isGetter = true
                    accessor.funcBody = parseFunctionRest()[0]
                    getters.add(span(accessor, name.pos))
                } else if (name.value == "set") {
                    accessor.isSetter = true
                    accessor.funcBody = parseSetterBody()
                    setters.add(span(accessor, name.pos))
                } else {
                    sink.error(name.pos, name.end, "expected 'get' or 'set', found '${name.value}'",
                        "expected 'get' or 'set' here")
                    throw ParseFailure()
                }
                skipTerminators()
            }
            result.getters = getters.toArray()
            result.setters = setters.toArray()
            result.rightCurlPos = expectClosing(open, TK_RCURL, "}").pos
        }
        span(result, keyword.pos)
    }

    func parseSetterBody(): ParsedFuncBody {
        let open = expect(TK_LPAREN, "(")
        let list = ParsedFuncParamList()
        list.leftParenPos = open.pos
        let name = expectName("in property setter")
        list.params = [span(named(ParsedFuncParam(), name), name.pos)]
        list.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
        span(list, open.pos)
        let body = ParsedFuncBody()
        body.paramList = list
        if (see(TK_LCURL)) {
            body.body = parseBlock("setter")
            body.hasBody = true
        }
        span(body, open.pos)
    }
}

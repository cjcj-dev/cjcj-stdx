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
    /* Generics */
    func parseGenericParameters(): ?ParsedGeneric {
        if (!see(TK_LT)) {
            return None
        }
        let open = advance()
        let generic = ParsedGeneric()
        generic.leftAnglePos = open.pos
        let parameters = ArrayList<?ParsedGenericParamDecl>()
        while (true) {
            let name = expectName("in generic parameter")
            let parameter = span(named(ParsedGenericParamDecl(), name), name.pos)
            parameters.add(parameter)
            if (!see(TK_COMMA)) {
                break
            }
            parameter.commaPos = advance().pos
        }
        generic.typeParameters = parameters.toArray()
        generic.rightAnglePos = expect(TK_GT, ">").pos
        span(generic, open.pos)
    }

    func parseConstraints(generic: ?ParsedGeneric): ?ParsedGeneric {
        if (!see(TK_WHERE)) {
            return generic
        }
        let target = generic ?? ParsedGeneric()
        let constraints = ArrayList<?ParsedGenericConstraint>()
        let position = advance().pos
        while (true) {
            let constraint = ParsedGenericConstraint()
            if (constraints.isEmpty()) {
                constraint.wherePos = position
            }
            let begin = if (constraints.isEmpty()) {
                position
            } else {
                look.pos
            }
            constraint.typeNode = (parseType() as ParsedRefType)
            constraint.operatorPos = expect(TK_UPPERBOUND, "<:").pos
            let bounds = ArrayList<?ParsedType>()
            let marks = ArrayList<ParsePosition>()
            bounds.add(parseType())
            while (see(TK_BITAND)) {
                marks.add(advance().pos)
                bounds.add(parseType())
            }
            constraint.upperBound = bounds.toArray()
            constraint.bitAndPosVec = marks.toArray()
            constraints.add(span(constraint, begin))
            if (!see(TK_COMMA)) {
                break
            }
            constraint.commaPos = advance().pos
        }
        target.genericConstraints = constraints.toArray()
        target
    }

    func parseSuperTypes(): (ParsePosition, Array<?ParsedType>) {
        if (!see(TK_UPPERBOUND)) {
            return (ParsePosition(), [])
        }
        let position = advance().pos
        let types = ArrayList<?ParsedType>()
        while (true) {
            let parent = parseType()
            types.add(parent)
            if (!see(TK_BITAND)) {
                break
            }
            parent.typeBase.bitAndPos = advance().pos
        }
        (position, types.toArray())
    }

    /* Type declarations */
    func parseMembers(scope: DeclScope): (ParsePosition, Array<?ParsedDecl>, ParsePosition) {
        if (!see(TK_LCURL)) {
            throw report("expected '{'", "expected '{' here")
        }
        let open = advance()
        let members = parseMemberList(scope)
        let close = expectClosing(open, TK_RCURL, "}")
        (open.pos, members, close.pos)
    }

    func parseMemberList(scope: DeclScope): Array<?ParsedDecl> {
        let members = ArrayList<?ParsedDecl>()
        skipTerminators()
        while (!see(TK_RCURL) && !see(TK_END)) {
            let start = offset
            try {
                parseDeclarationsInto(scope, members)
                skipTerminators()
            } catch (_: ParseFailure) {
                recover(start)
                skipTerminators()
            }
        }
        members.toArray()
    }

    func parseClass(): ParsedDecl {
        let keyword = advance()
        let name = expectDeclaredName(keyword)
        let result = named(ParsedClassDecl(), name)
        result.declBase.keywordPos = keyword.pos
        let generic = parseGenericParameters()
        let (bound, parents) = parseSuperTypes()
        result.upperBoundPos = bound
        result.superTypes = parents
        result.declBase.generic = parseConstraints(generic)
        let body = ParsedClassBody()
        let (open, members, close) = parseMembers(DeclScope.Member(name.value))
        body.leftCurlPos = open
        body.decls = members
        body.rightCurlPos = close
        result.body = span(body, open)
        span(result, keyword.pos)
    }

    func parseInterface(): ParsedDecl {
        let keyword = advance()
        let name = expectDeclaredName(keyword)
        let result = named(ParsedInterfaceDecl(), name)
        result.declBase.keywordPos = keyword.pos
        let generic = parseGenericParameters()
        let (bound, parents) = parseSuperTypes()
        result.upperBoundPos = bound
        result.superTypes = parents
        result.declBase.generic = parseConstraints(generic)
        let body = ParsedInterfaceBody()
        let (open, members, close) = parseMembers(DeclScope.Member(""))
        body.leftCurlPos = open
        body.decls = members
        body.rightCurlPos = close
        result.body = span(body, open)
        span(result, keyword.pos)
    }

    func parseStruct(): ParsedDecl {
        let keyword = advance()
        let name = expectDeclaredName(keyword)
        let result = named(ParsedStructDecl(), name)
        result.declBase.keywordPos = keyword.pos
        let generic = parseGenericParameters()
        let (bound, parents) = parseSuperTypes()
        result.upperBoundPos = bound
        result.superTypes = parents
        result.declBase.generic = parseConstraints(generic)
        result.generic = result.declBase.generic
        let body = ParsedStructBody()
        let (open, members, close) = parseMembers(DeclScope.Member(name.value))
        body.leftCurlPos = open
        body.decls = members
        body.rightCurlPos = close
        result.body = span(body, open)
        span(result, keyword.pos)
    }

    func parseEnum(): ParsedDecl {
        let keyword = advance()
        let result = named(ParsedEnumDecl(), expectDeclaredName(keyword))
        result.declBase.keywordPos = keyword.pos
        let generic = parseGenericParameters()
        let (bound, parents) = parseSuperTypes()
        result.upperBoundPos = bound
        result.superInterfaceTypes = parents
        result.declBase.generic = parseConstraints(generic)
        if (!see(TK_LCURL)) {
            throw report("expected '{'", "expected '{' here")
        }
        let open = advance()
        result.leftCurlPos = open.pos
        let constructors = ArrayList<?ParsedDecl>()
        let bars = ArrayList<ParsePosition>()
        skipTerminators()
        if (see(TK_BITOR)) {
            bars.add(advance().pos)
        }
        while (true) {
            if (see(TK_ELLIPSIS)) {
                result.hasEllipsis = true
                result.ellipsisPos = advance().pos
                break
            }
            if (constructors.isEmpty() && see(TK_RCURL)) {
                throw expectedAfter("a enum value name", "at beginning of enum body", open)
            }
            constructors.add(parseEnumConstructor(result))
            if (!see(TK_BITOR)) {
                break
            }
            bars.add(advance().pos)
        }
        result.constructors = constructors.toArray()
        result.bitOrPosVec = bars.toArray()
        result.members = parseMemberList(DeclScope.EnumMember)
        result.rightCurlPos = expectClosing(open, TK_RCURL, "}").pos
        span(result, keyword.pos)
    }

    func parseEnumConstructor(owner: ParsedEnumDecl): ParsedDecl {
        let annotations = parseAnnotations()
        let begin = look.pos
        if (seeMacroCall()) {
            let sign = advance()
            let invocation = ParsedMacroInvocation()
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
                invocation.decl = parseEnumConstructor(owner)
            }
            let result = ParsedMacroExpandDecl()
            result.invocation = invocation
            result.declBase.identifier = invocation.identifier
            result.declBase.identifierPos = invocation.identifierPos
            result.declBase.annotations = annotations
            result.node.astKind = "macro_expand_decl"
            return span(result, begin)
        }
        let start = if (annotations.size > 0) {
            annotations[0].getOrThrow().begin
        } else {
            begin
        }
        let name = expectName("in enum constructor")
        if (!see(TK_LPAREN)) {
            let result = named(ParsedVarDecl(), name)
            result.isEnumConstruct = true
            result.declBase.annotations = annotations
            return span(result, start)
        }
        owner.hasArguments = true
        let result = named(ParsedFuncDecl(), name)
        result.isEnumConstruct = true
        result.declBase.annotations = annotations
        let open = advance()
        let list = ParsedFuncParamList()
        list.leftParenPos = open.pos
        let parameters = ArrayList<?ParsedFuncParam>()
        while (!see(TK_RPAREN)) {
            let parameter = ParsedFuncParam()
            let position = look.pos
            parameter.typeNode = parseType()
            parameters.add(span(parameter, position))
            if (!see(TK_COMMA)) {
                break
            }
            parameter.commaPos = advance().pos
        }
        list.params = parameters.toArray()
        list.rightParenPos = expectClosing(open, TK_RPAREN, ")").pos
        span(list, open.pos)
        let body = ParsedFuncBody()
        body.paramList = list
        result.funcBody = span(body, open.pos)
        span(result, start)
    }

    func parseTypeAlias(): ParsedDecl {
        let keyword = advance()
        let result = named(ParsedTypeAliasDecl(), expectDeclaredName(keyword))
        result.declBase.keywordPos = keyword.pos
        let generic = parseGenericParameters()
        result.declBase.generic = generic
        result.generic = generic
        result.assignPos = expect(TK_ASSIGN, "=").pos
        result.typeNode = parseType()
        span(result, keyword.pos)
    }

    func parseExtend(): ParsedDecl {
        let keyword = advance()
        let result = ParsedExtendDecl()
        result.declBase.keywordPos = keyword.pos
        let generic = parseGenericParameters()
        result.extendedType = parseType()
        let (bound, parents) = parseSuperTypes()
        result.upperBoundPos = bound
        result.interfaces = parents
        if (see(TK_WHERE)) {
            result.wherePos = look.pos
        }
        result.declBase.generic = parseConstraints(generic)
        let (open, members, close) = parseMembers(DeclScope.Member(""))
        result.leftCurlPos = open
        result.members = members
        result.rightCurlPos = close
        span(result, keyword.pos)
    }

    /* Source files */
    func parseSourceFile(): ParsedFile {
        let file = ParsedFile()
        skipTerminators()
        try {
            if (see(TK_FEATURES) && ahead(1).kind == TK_LCURL) {
                file.feature = parseFeatures()
                skipTerminators()
            }
            if (seePackageHeader()) {
                file.packageSpec = parsePackageHeader()
                skipTerminators()
            }
        } catch (_: ParseFailure) {
            recover(offset)
            skipTerminators()
        }
        let imports = ArrayList<?ParsedImportSpec>()
        while (seeImport()) {
            let start = offset
            try {
                imports.add(parseImport())
                if (!skipTerminators() && !see(TK_END)) {
                    throw expected("';' or '<NL>'")
                }
            } catch (_: ParseFailure) {
                recover(start)
                skipTerminators()
            }
        }
        file.imports = imports.toArray()
        let declarations = ArrayList<?ParsedDecl>()
        while (!see(TK_END)) {
            let start = offset
            try {
                if (see(TK_RCURL)) {
                    sink.error(look.pos, look.end, "unmatched delimiter: '}'", "unmatched delimiter")
                    advance()
                    throw ParseFailure()
                }
                if (!seeDeclaration() && !seeMacroCall()) {
                    throw report("expected declaration", "expected declaration here")
                }
                parseDeclarationsInto(DeclScope.TopLevel, declarations)
                if (!skipTerminators() && !see(TK_END)) {
                    throw expected("';' or '<NL>'")
                }
            } catch (_: ParseFailure) {
                recover(start)
                skipTerminators()
            }
        }
        file.decls = declarations.toArray()
        file.begin = ParsePosition(1, 1)
        file.end = look.end
        reportMisplacedWildcards()
        file
    }

    func seePackageHeader(): Bool {
        see(TK_PACKAGE) || (see(TK_MACRO) && ahead(1).kind == TK_PACKAGE) ||
            (isVisibility(kind) && (ahead(1).kind == TK_PACKAGE ||
            (ahead(1).kind == TK_MACRO && ahead(2).kind == TK_PACKAGE)))
    }

    static func isVisibility(kind: UInt16): Bool {
        kind == TK_PUBLIC || kind == TK_PRIVATE || kind == TK_INTERNAL || kind == TK_PROTECTED
    }

    func seeImport(): Bool {
        see(TK_IMPORT) || (isVisibility(kind) && ahead(1).kind == TK_IMPORT)
    }

    func parsePackageHeader(): ParsedPackageSpec {
        let begin = look.pos
        let result = ParsedPackageSpec()
        if (isVisibility(kind)) {
            result.accessible = advance().kind
        }
        if (see(TK_MACRO)) {
            result.hasMacro = true
            result.macroPos = advance().pos
        }
        result.packagePos = advance().pos
        let paths = ArrayList<?String>()
        let positions = ArrayList<ParsePosition>()
        let dots = ArrayList<ParsePosition>()
        var name = expectName("after 'package'")
        while (see(TK_DOT) || see(TK_DOUBLE_COLON)) {
            paths.add(name.value)
            positions.add(name.pos)
            dots.add(advance().pos)
            name = expectName("after '.' in qualified name")
        }
        result.prefixPaths = paths.toArray()
        result.prefixPoses = positions.toArray()
        result.prefixDotPoses = dots.toArray()
        result.packageName = name.value
        result.packageNamePos = name.pos
        span(result, begin)
    }

    func parseImport(): ParsedImportSpec {
        let begin = look.pos
        let result = ParsedImportSpec()
        if (isVisibility(kind)) {
            result.reExport = advance().kind
        }
        result.importPos = advance().pos
        result.content = parseImportContent(true)
        span(result, begin)
    }

    func parseImportContent(allowGroup: Bool): ParsedImportContent {
        let begin = look.pos
        let result = ParsedImportContent()
        result.kind = ParsedImportKind.Single
        let paths = ArrayList<?String>()
        let positions = ArrayList<ParsePosition>()
        let dots = ArrayList<ParsePosition>()
        while (true) {
            if (see(TK_LCURL) && allowGroup) {
                result.kind = ParsedImportKind.Multi
                parseImportGroup(result)
                break
            }
            if (see(TK_MUL)) {
                result.kind = ParsedImportKind.All
                result.identifier = "*"
                result.identifierPos = advance().pos
                break
            }
            let name = expectName("in import")
            if (see(TK_DOT) || see(TK_DOUBLE_COLON)) {
                paths.add(name.value)
                positions.add(name.pos)
                dots.add(advance().pos)
                continue
            }
            result.identifier = name.value
            result.identifierPos = name.pos
            if (see(TK_AS)) {
                result.kind = ParsedImportKind.Alias
                result.asPos = advance().pos
                let alias = expectName("after 'as'")
                result.asIdentifier = alias.value
                result.asIdentifierPos = alias.pos
            }
            break
        }
        result.prefixPaths = paths.toArray()
        result.prefixPoses = positions.toArray()
        result.prefixDotPoses = dots.toArray()
        span(result, begin)
    }

    func parseImportGroup(result: ParsedImportContent): Unit {
        let open = advance()
        result.leftCurlPos = open.pos
        let items = ArrayList<?ParsedImportContent>()
        let commas = ArrayList<ParsePosition>()
        while (!see(TK_RCURL)) {
            items.add(parseImportContent(false))
            if (!see(TK_COMMA)) {
                break
            }
            commas.add(advance().pos)
        }
        result.items = items.toArray()
        result.commaPoses = commas.toArray()
        result.rightCurlPos = expectClosing(open, TK_RCURL, "}").pos
    }

    func parseFeatures(): ParsedFeaturesDirective {
        let result = ParsedFeaturesDirective()
        let begin = advance().pos
        result.featuresPos = begin
        let open = advance()
        let set = ParsedFeaturesSet()
        set.lCurlPos = open.pos
        let items = ArrayList<?ParsedFeatureId>()
        let commas = ArrayList<ParsePosition>()
        while (!see(TK_RCURL)) {
            let item = ParsedFeatureId()
            let names = ArrayList<?String>()
            let positions = ArrayList<ParsePosition>()
            let dots = ArrayList<ParsePosition>()
            let first = look.pos
            while (true) {
                let name = expectName("in feature name")
                names.add(name.value)
                positions.add(name.pos)
                if (!see(TK_DOT)) {
                    break
                }
                dots.add(advance().pos)
            }
            item.identifiers = names.toArray()
            item.identPoses = positions.toArray()
            item.dotPoses = dots.toArray()
            items.add(span(item, first))
            if (!see(TK_COMMA)) {
                break
            }
            commas.add(advance().pos)
        }
        set.content = items.toArray()
        set.commaPoses = commas.toArray()
        set.rCurlPos = expectClosing(open, TK_RCURL, "}").pos
        result.featuresSet = span(set, open.pos)
        span(result, begin)
    }

    /* A single declaration or expression. None when the text holds neither. */
    func parseFragment(): ?ParsedNode {
        skipTerminators()
        try {
            let node: ?ParsedNode = if ((see(TK_AT) && seeMacroCall()) || seePackageHeader()) {
                None
            } else if (see(TK_AT_EXCL) || (seeDeclaration() && !see(TK_EXCLAVE))) {
                parseDeclaration(DeclScope.Local)
            } else if (seeExpression()) {
                let expr = parseExpression()
                // On its own, a fragment such as '(_, a)' is the left side of an assignment.
                if (atEnd()) {
                    allowWildcards(expr)
                }
                expr
            } else {
                None
            }
            return node
        } catch (_: ParseFailure) {
            return None
        } finally {
            reportMisplacedWildcards()
        }
    }

    func atEnd(): Bool {
        skipTerminators()
        see(TK_END)
    }
}

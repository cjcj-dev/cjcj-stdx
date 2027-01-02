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
    /* Functions */
    func function(item: GreenItem, cursor: GreenCursor): ParsedDecl {
        let keyword = cursor.token()
        let first = cursor.token()
        let result = named(ParsedFuncDecl(), first)
        result.declBase.keywordPos = keyword.pos
        var name = first.value
        while (cursor.seesToken) {
            // An operator name may consist of several tokens: `[]`, `()` or a split `>>`.
            let part = cursor.token()
            if (first.isKind(K.LSQUARE) || first.isKind(K.LPAREN)) {
                result.leftParenPos = first.pos
                result.rightParenPos = part.pos
            }
            name += part.value
        }
        result.declBase.identifier = name
        let body = functionRest(cursor)
        result.funcBody = body
        result.declBase.generic = body.generic
        span(result, item)
    }

    func functionRest(cursor: GreenCursor): ParsedFuncBody {
        let result = ParsedFuncBody()
        let generic = genericParameters(cursor)
        let parameters = cursor.take()
        var end = parameters.end
        result.paramList = parameterList(parameters)
        if (let Some(colon) <- cursor.accept(K.COLON)) {
            result.colonPos = colon.pos
            end = cursor.current.end
            result.retType = typeOf(cursor.take())
        }
        if (cursor.seesNode && isConstraints(cursor.current)) {
            end = cursor.current.end
        }
        result.generic = constraints(generic, cursor)
        if (cursor.seesNode) {
            end = cursor.current.end
            result.body = block(cursor.take())
            result.hasBody = true
        }
        range(result, parameters.begin, end)
    }

    func parameterList(item: GreenItem): ParsedFuncParamList {
        let result = ParsedFuncParamList()
        let cursor = GreenCursor(item.items)
        result.leftParenPos = cursor.position(K.LPAREN)
        let parameters = ArrayList<?ParsedFuncParam>()
        while (cursor.seesNode) {
            let child = cursor.take()
            let comma = cursor.position(K.COMMA)
            if (isReceiver(child)) {
                continue
            }
            let value = parameter(child)
            value.commaPos = comma
            parameters.add(value)
        }
        result.params = parameters.toArray()
        result.rightParenPos = cursor.position(K.RPAREN)
        span(result, item)
    }

    /* `...` and a `this` with a mode say something about the call, not about a parameter. */
    static func isReceiver(item: GreenItem): Bool {
        for (child in item.items where !isAnnotation(child)) {
            return child.isToken(K.ELLIPSIS) || child.isToken(K.THIS)
        }
        false
    }

    func parameter(item: GreenItem): ParsedFuncParam {
        let cursor = GreenCursor(item.items)
        let annotations = ArrayList<?ParsedAnnotation>()
        while (cursor.seesNode) {
            let child = cursor.take()
            if (!isMacroCall(child)) {
                annotations.add(annotation(child))
                continue
            }
            let result = ParsedMacroExpandParam()
            let call = invocation(child)
            if (cursor.more) {
                call.decl = parameter(remainder(Green.Parameter, cursor))
            }
            result.invocation = call
            result.declBase.annotations = annotations.toArray()
            result.node.astKind = "macro_expand_param"
            return span(result, item)
        }
        let result = ParsedFuncParam()
        let modifiers = ArrayList<?ParsedModifier>()
        while (let Some(next) <- cursor.ahead(1) && !next.isNode && !next.isToken(K.NOT) && !next.isToken(K.COLON)) {
            let word = cursor.token()
            if (word.isKind(K.LET) || word.isKind(K.VAR)) {
                result.isVar = word.isKind(K.VAR)
                result.declBase.keywordPos = word.pos
                result.hasLetOrVar = true
                result.isMemberParam = true
            } else {
                modifiers.add(modifier(word))
            }
        }
        result.declBase.annotations = annotations.toArray()
        result.declBase.modifiers = modifiers.toArray()
        named(result, cursor.token())
        if (let Some(mark) <- cursor.accept(K.NOT)) {
            result.isNamedParam = true
            result.notMarkPos = mark.pos
        }
        if (let Some(colon) <- cursor.accept(K.COLON)) {
            result.colonPos = colon.pos
            result.typeNode = typeOf(cursor.take())
        }
        if (let Some(assign) <- cursor.accept(K.ASSIGN)) {
            result.assignPos = assign.pos
            result.assignment = expr(cursor.take())
        }
        span(result, item)
    }

    /* Generics */
    func genericParameters(cursor: GreenCursor): ?ParsedGeneric {
        if (!cursor.seesNode) {
            return None
        }
        match (cursor.current.kind) {
            case Green.TypeParameters => ()
            case _ => return None
        }
        let item = cursor.take()
        let inner = GreenCursor(item.items)
        let result = ParsedGeneric()
        result.leftAnglePos = inner.position(K.LT)
        let parameters = ArrayList<?ParsedGenericParamDecl>()
        while (inner.more && !inner.see(K.GT)) {
            let name = inner.token()
            let parameter = range(named(ParsedGenericParamDecl(), name), name.pos, name.end)
            parameter.commaPos = inner.position(K.COMMA)
            parameters.add(parameter)
        }
        result.typeParameters = parameters.toArray()
        result.rightAnglePos = inner.position(K.GT)
        span(result, item)
    }

    static func isConstraints(item: GreenItem): Bool {
        match (item.kind) {
            case Green.Constraints => true
            case _ => false
        }
    }

    func constraints(generic: ?ParsedGeneric, cursor: GreenCursor): ?ParsedGeneric {
        if (!cursor.seesNode || !isConstraints(cursor.current)) {
            return generic
        }
        let inner = GreenCursor(cursor.take().items)
        let result = generic ?? ParsedGeneric()
        let found = ArrayList<?ParsedGenericConstraint>()
        let keyword = inner.position(K.WHERE)
        while (inner.more) {
            let constraint = ParsedGenericConstraint()
            let name = inner.take()
            let target = GreenItem(Green.RefType, None)
            target.items.add(name)
            constraint.typeNode = (namedType(target) as ParsedRefType)
            let bounds = inner.take()
            let (position, types, marks) = boundTypes(bounds)
            constraint.operatorPos = position
            constraint.upperBound = types
            constraint.bitAndPosVec = marks
            constraint.commaPos = inner.position(K.COMMA)
            if (found.isEmpty()) {
                constraint.wherePos = keyword
                found.add(range(constraint, keyword, bounds.end))
            } else {
                found.add(range(constraint, name.begin, bounds.end))
            }
        }
        result.genericConstraints = found.toArray()
        result
    }

    func boundTypes(item: GreenItem): (ParsePosition, Array<?ParsedType>, Array<ParsePosition>) {
        let cursor = GreenCursor(item.items)
        let types = ArrayList<?ParsedType>()
        let marks = ArrayList<ParsePosition>()
        let position = cursor.position(K.UPPERBOUND)
        while (cursor.more) {
            types.add(typeOf(cursor.take()))
            if (let Some(mark) <- cursor.accept(K.BITAND)) {
                marks.add(mark.pos)
            }
        }
        (position, types.toArray(), marks.toArray())
    }

    func superTypes(cursor: GreenCursor): (ParsePosition, Array<?ParsedType>) {
        if (cursor.seesNode) {
            match (cursor.current.kind) {
                case Green.Bounds =>
                    let (position, types, marks) = boundTypes(cursor.take())
                    for (i in 0..marks.size) {
                        types[i].getOrThrow().typeBase.bitAndPos = marks[i]
                    }
                    return (position, types)
                case _ => ()
            }
        }
        (ParsePosition(), [])
    }

    /* Classes, interfaces, structs, enums and extensions */
    func nominal(item: GreenItem, cursor: GreenCursor): ParsedDecl {
        let keyword = cursor.token()
        if (keyword.isKind(K.EXTEND)) {
            return extension(item, cursor, keyword)
        }
        let name = cursor.token()
        let parameters = genericParameters(cursor)
        let (bound, parents) = superTypes(cursor)
        let generic = constraints(parameters, cursor)
        let list = cursor.take()
        let result: ParsedDecl = match (item.kind) {
            case Green.EnumDecl => enumDecl(list, bound, parents)
            case Green.ClassDecl =>
                let owner = ParsedClassDecl()
                owner.upperBoundPos = bound
                owner.superTypes = parents
                let body = ParsedClassBody()
                body.leftCurlPos = list.begin
                body.decls = members(list)
                body.rightCurlPos = list.end.shift(-1)
                owner.body = span(body, list)
                owner
            case Green.InterfaceDecl =>
                let owner = ParsedInterfaceDecl()
                owner.upperBoundPos = bound
                owner.superTypes = parents
                let body = ParsedInterfaceBody()
                body.leftCurlPos = list.begin
                body.decls = members(list)
                body.rightCurlPos = list.end.shift(-1)
                owner.body = span(body, list)
                owner
            case _ =>
                let owner = ParsedStructDecl()
                owner.upperBoundPos = bound
                owner.superTypes = parents
                owner.generic = generic
                let body = ParsedStructBody()
                body.leftCurlPos = list.begin
                body.decls = members(list)
                body.rightCurlPos = list.end.shift(-1)
                owner.body = span(body, list)
                owner
        }
        named(result, name)
        result.declBase.keywordPos = keyword.pos
        result.declBase.generic = generic
        span(result, item)
    }

    func extension(item: GreenItem, cursor: GreenCursor, keyword: ParsedToken): ParsedDecl {
        let result = ParsedExtendDecl()
        result.declBase.keywordPos = keyword.pos
        let parameters = genericParameters(cursor)
        result.extendedType = typeOf(cursor.take())
        let (bound, parents) = superTypes(cursor)
        result.upperBoundPos = bound
        result.interfaces = parents
        if (isConstraints(cursor.current)) {
            result.wherePos = cursor.current.begin
        }
        result.declBase.generic = constraints(parameters, cursor)
        let list = cursor.take()
        result.leftCurlPos = list.begin
        result.members = members(list)
        result.rightCurlPos = list.end.shift(-1)
        span(result, item)
    }

    func members(list: GreenItem): Array<?ParsedDecl> {
        let result = ArrayList<?ParsedDecl>()
        for (child in list.items where child.isNode) {
            match (child.kind) {
                case Green.EnumCase => ()
                case _ => declarations(child, result)
            }
        }
        result.toArray()
    }

    func enumDecl(list: GreenItem, bound: ParsePosition, parents: Array<?ParsedType>): ParsedDecl {
        let result = ParsedEnumDecl()
        result.upperBoundPos = bound
        result.superInterfaceTypes = parents
        result.leftCurlPos = list.begin
        result.rightCurlPos = list.end.shift(-1)
        let constructors = ArrayList<?ParsedDecl>()
        let bars = ArrayList<ParsePosition>()
        for (child in list.items) {
            if (child.isToken(K.BITOR)) {
                bars.add(child.begin)
                continue
            }
            match (child.kind) {
                case Green.EnumCase where child.items[0].isToken(K.ELLIPSIS) =>
                    result.hasEllipsis = true
                    result.ellipsisPos = child.begin
                case Green.EnumCase => constructors.add(enumCase(child, result))
                case _ => ()
            }
        }
        result.constructors = constructors.toArray()
        result.bitOrPosVec = bars.toArray()
        result.members = members(list)
        result
    }

    func enumCase(item: GreenItem, owner: ParsedEnumDecl): ParsedDecl {
        let cursor = GreenCursor(item.items)
        let annotations = ArrayList<?ParsedAnnotation>()
        while (cursor.seesNode) {
            let child = cursor.take()
            if (!isMacroCall(child)) {
                annotations.add(annotation(child))
                continue
            }
            let result = ParsedMacroExpandDecl()
            let call = invocation(child)
            if (cursor.more) {
                call.decl = enumCase(remainder(Green.EnumCase, cursor), owner)
            }
            result.invocation = call
            result.declBase.identifier = call.identifier
            result.declBase.identifierPos = call.identifierPos
            result.declBase.annotations = annotations.toArray()
            result.node.astKind = "macro_expand_decl"
            return range(result, child.begin, item.end)
        }
        let name = cursor.token()
        let open = match (cursor.accept(K.LPAREN)) {
            case Some(token) => token
            case None =>
                let result = named(ParsedVarDecl(), name)
                result.isEnumConstruct = true
                result.declBase.annotations = annotations.toArray()
                return span(result, item)
        }
        owner.hasArguments = true
        let result = named(ParsedFuncDecl(), name)
        result.isEnumConstruct = true
        result.declBase.annotations = annotations.toArray()
        let list = ParsedFuncParamList()
        list.leftParenPos = open.pos
        let parameters = ArrayList<?ParsedFuncParam>()
        while (cursor.seesNode) {
            let payload = cursor.take()
            let parameter = ParsedFuncParam()
            parameter.typeNode = typeOf(payload)
            parameter.commaPos = cursor.position(K.COMMA)
            parameters.add(span(parameter, payload))
        }
        list.params = parameters.toArray()
        list.rightParenPos = cursor.position(K.RPAREN)
        let body = ParsedFuncBody()
        body.paramList = range(list, open.pos, item.end)
        result.funcBody = range(body, open.pos, item.end)
        span(result, item)
    }
}

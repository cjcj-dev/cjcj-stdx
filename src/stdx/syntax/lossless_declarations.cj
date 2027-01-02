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
    /* Declarations */
    func declaration(item: GreenItem): ParsedDecl {
        let found = ArrayList<?ParsedDecl>()
        declarations(item, found)
        if (found.isEmpty()) {
            throw UnsupportedException("Unsupported node type.")
        }
        found[0].getOrThrow()
    }

    /* A foreign block contributes each of its members, every other node exactly one declaration. */
    func declarations(item: GreenItem, into: ArrayList<?ParsedDecl>): Unit {
        let cursor = GreenCursor(item.items)
        let annotations = ArrayList<?ParsedAnnotation>()
        let modifiers = ArrayList<?ParsedModifier>()
        while (cursor.more) {
            if (!cursor.seesNode) {
                if (!isModifier(item, cursor)) {
                    break
                }
                modifiers.add(modifier(cursor.token()))
                continue
            }
            match (cursor.current.kind) {
                case Green.Annotation => annotations.add(annotation(cursor.take()))
                case Green.LocalMode =>
                    let mode = cursor.take()
                    let prefix = span(ParsedModifier(), mode)
                    attachLocalMode(prefix, mode)
                    if (!prefix.localMode.isEmpty()) { modifiers.add(prefix) }
                case Green.MacroCall =>
                    into.add(finish(macroTarget(item, cursor), annotations, modifiers, item.begin))
                    return
                case Green.MemberList =>
                    foreignMembers(cursor.take(), annotations, modifiers, into)
                    return
                case _ => break
            }
        }
        into.add(finish(single(item, cursor), annotations, modifiers, item.begin))
    }

    func finish(result: ParsedDecl, annotations: ArrayList<?ParsedAnnotation>, modifiers: ArrayList<?ParsedModifier>,
        begin: ParsePosition): ParsedDecl {
        result.declBase.annotations = annotations.toArray()
        if (result.declBase.isConst) {
            // The `const` keyword of a constant counts as its last modifier.
            let constant = ParsedModifier()
            constant.kind = UInt16(K.CONST.code)
            constant.isExplicit = true
            modifiers.add(range(constant, result.declBase.keywordPos, result.declBase.keywordPos.shift(5)))
        }
        result.declBase.modifiers = modifiers.toArray()
        result.begin = begin
        result
    }

    func modifier(token: ParsedToken): ParsedModifier {
        let result = ParsedModifier()
        result.kind = if (token.value == "exclave") { UInt16(K.EXCLAVE.code) } else { token.kind }
        result.isExplicit = true
        range(result, token.pos, token.end)
    }

    /* A macro call without parentheses takes the rest of the declaration it stands in front of. */
    func macroTarget(item: GreenItem, cursor: GreenCursor): ParsedDecl {
        let call = cursor.take()
        if (!cursor.more) {
            return macroDecl(call, None)
        }
        macroDecl(call, remainder(item.kind, cursor))
    }

    static func remainder(kind: Green, cursor: GreenCursor): GreenItem {
        let rest = GreenItem(kind, None)
        while (cursor.more) {
            rest.items.add(cursor.take())
        }
        rest
    }

    func foreignMembers(list: GreenItem, annotations: ArrayList<?ParsedAnnotation>,
        modifiers: ArrayList<?ParsedModifier>, into: ArrayList<?ParsedDecl>): Unit {
        for (child in list.items where child.isNode) {
            let decl = declaration(child)
            var begin = child.begin
            for (part in child.items where !isAnnotation(part)) {
                begin = part.begin
                break
            }
            let inherited = ArrayList<?ParsedModifier>()
            for (item in modifiers) {
                let copy = ParsedModifier()
                copy.kind = item.getOrThrow().kind
                copy.isExplicit = true
                inherited.add(range(copy, begin, begin))
            }
            inherited.add(all: decl.declBase.modifiers)
            decl.declBase.modifiers = inherited.toArray()
            annotate(decl, annotations)
            into.add(decl)
        }
    }

    static func isModifier(item: GreenItem, cursor: GreenCursor): Bool {
        let keyword = match (item.kind) {
            case Green.FuncDecl => K.FUNC
            case Green.MacroDecl => K.MACRO
            case Green.MainDecl => K.MAIN
            case Green.ClassDecl => K.CLASS
            case Green.InterfaceDecl => K.INTERFACE
            case Green.StructDecl => K.STRUCT
            case Green.EnumDecl => K.ENUM
            case Green.ExtendDecl => K.EXTEND
            case Green.TypeAlias => K.TYPE
            case Green.PropDecl => K.PROP
            case Green.Constructor => K.INIT
            case Green.Finalizer => K.BITNOT
            case Green.ForeignBlock => return true
            case Green.VarDecl | Green.PrimaryConstructor | Green.PropertyMember =>
                // The word right before the pattern or the parameters is the keyword or the name.
                return match (cursor.ahead(1)) {
                    case Some(next) => !next.isNode || isAnnotation(next)
                    case None => false
                }
            case _ => return false
        }
        !cursor.see(keyword)
    }

    static func isAnnotation(item: GreenItem): Bool {
        match (item.kind) {
            case Green.Annotation => item.isNode
            case _ => false
        }
    }

    func named<T>(decl: T, name: ParsedToken): T where T <: ParsedDecl {
        decl.declBase.identifier = name.value
        decl.declBase.identifierPos = name.pos
        decl
    }

    func single(item: GreenItem, cursor: GreenCursor): ParsedDecl {
        match (item.kind) {
            case Green.VarDecl => variable(item, cursor)
            case Green.FuncDecl => function(item, cursor)
            case Green.MacroDecl =>
                let keyword = cursor.token()
                let result = named(ParsedMacroDecl(), cursor.token())
                result.declBase.keywordPos = keyword.pos
                let body = functionRest(cursor)
                result.funcBody = body
                result.declBase.generic = body.generic
                span(result, item)
            case Green.MainDecl =>
                let keyword = cursor.token()
                let result = named(ParsedMainDecl(), keyword)
                result.declBase.keywordPos = keyword.pos
                result.funcBody = functionRest(cursor)
                span(result, item)
            case Green.Constructor | Green.Finalizer =>
                let result = ParsedFuncDecl()
                result.declBase.identifierPos = cursor.current.begin
                let isFinalizer = cursor.accept(K.BITNOT).isSome()
                result.declBase.keywordPos = cursor.token().pos
                result.declBase.identifier = if (isFinalizer) { "~init" } else { "init" }
                result.funcBody = functionRest(cursor)
                span(result, item)
            case Green.PrimaryConstructor =>
                let result = named(ParsedPrimaryCtorDecl(), cursor.token())
                result.funcBody = functionRest(cursor)
                span(result, item)
            case Green.TypeAlias => typeAlias(item, cursor)
            case Green.PropDecl => property(item, cursor)
            case Green.ClassDecl | Green.InterfaceDecl | Green.StructDecl | Green.EnumDecl | Green.ExtendDecl =>
                nominal(item, cursor)
            case _ => throw UnsupportedException("Unsupported node type.")
        }
    }

    func variable(item: GreenItem, cursor: GreenCursor): ParsedDecl {
        let keyword = cursor.token()
        let target = cursor.take()
        var colon = ParsePosition()
        var typeNode: ?ParsedType = None
        if (let Some(mark) <- cursor.accept(K.COLON)) {
            colon = mark.pos
            typeNode = typeOf(cursor.take())
        }
        var assign = ParsePosition()
        var value: ?ParsedExpr = None
        if (let Some(mark) <- cursor.accept(K.ASSIGN)) {
            assign = mark.pos
            value = expr(cursor.take())
        }
        if (let Some(name) <- soleToken(target) && !name.isKind(K.WILDCARD)) {
            let result = named(ParsedVarDecl(), name)
            result.declBase.keywordPos = keyword.pos
            result.declBase.isConst = keyword.isKind(K.CONST)
            result.isVar = keyword.isKind(K.VAR)
            result.colonPos = colon
            result.typeNode = typeNode
            result.assignPos = assign
            result.initializer = value
            return span(result, item)
        }
        let result = ParsedVarWithPatternDecl()
        result.declBase.keywordPos = keyword.pos
        result.declBase.isConst = keyword.isKind(K.CONST)
        result.isVar = keyword.isKind(K.VAR)
        result.pattern = pattern(target)
        result.colonPos = colon
        result.typeNode = typeNode
        result.assignPos = assign
        result.initializer = value
        span(result, item)
    }

    static func soleToken(item: GreenItem): ?ParsedToken {
        var current = item
        while (current.items.size == 1) {
            current = current.items[0]
        }
        current.token
    }

    func typeAlias(item: GreenItem, cursor: GreenCursor): ParsedDecl {
        let keyword = cursor.token()
        let result = named(ParsedTypeAliasDecl(), cursor.token())
        result.declBase.keywordPos = keyword.pos
        result.declBase.generic = genericParameters(cursor)
        result.generic = result.declBase.generic
        result.assignPos = cursor.position(K.ASSIGN)
        result.typeNode = typeOf(cursor.take())
        span(result, item)
    }

    func property(item: GreenItem, cursor: GreenCursor): ParsedDecl {
        let keyword = cursor.token()
        let result = named(ParsedPropDecl(), cursor.token())
        result.declBase.keywordPos = keyword.pos
        result.colonPos = cursor.position(K.COLON)
        result.typeNode = typeOf(cursor.take())
        if (let Some(open) <- cursor.accept(K.LCURL)) {
            result.leftCurlPos = open.pos
            let getters = ArrayList<?ParsedFuncDecl>()
            let setters = ArrayList<?ParsedFuncDecl>()
            while (cursor.more && !cursor.see(K.RCURL)) {
                let member = cursor.take()
                if (!member.isNode) {
                    continue
                }
                let accessor = propertyMember(member)
                if (accessor.isSetter) {
                    setters.add(accessor)
                } else {
                    getters.add(accessor)
                }
            }
            result.getters = getters.toArray()
            result.setters = setters.toArray()
            result.rightCurlPos = cursor.position(K.RCURL)
        }
        span(result, item)
    }

    func propertyMember(item: GreenItem): ParsedFuncDecl {
        let cursor = GreenCursor(item.items)
        let annotations = ArrayList<?ParsedAnnotation>()
        let modifiers = ArrayList<?ParsedModifier>()
        while (cursor.seesNode) {
            annotations.add(annotation(cursor.take()))
        }
        while (isModifier(item, cursor)) {
            modifiers.add(modifier(cursor.token()))
        }
        let name = cursor.token()
        let result = named(ParsedFuncDecl(), name)
        result.declBase.keywordPos = name.pos
        result.declBase.annotations = annotations.toArray()
        result.declBase.modifiers = modifiers.toArray()
        result.isSetter = name.value == "set"
        result.isGetter = !result.isSetter
        result.funcBody = functionRest(cursor)
        span(result, item)
    }
}

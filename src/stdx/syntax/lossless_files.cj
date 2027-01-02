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
    /* File */
    func file(item: GreenItem): ParsedFile {
        let result = ParsedFile()
        let imports = ArrayList<?ParsedImportSpec>()
        let decls = ArrayList<?ParsedDecl>()
        for (child in item.items where child.isNode) {
            if (!header(child, result, imports)) {
                declarations(child, decls)
            }
        }
        result.imports = imports.toArray()
        result.decls = decls.toArray()
        range(result, ParsePosition(1, 1), tokens[tokens.size - 1].end)
    }

    func header(item: GreenItem, file: ParsedFile, imports: ArrayList<?ParsedImportSpec>): Bool {
        for (child in item.items where child.isNode) {
            match (child.kind) {
                case Green.PackageHeader =>
                    file.packageSpec = packageSpec(item, child)
                    return true
                case Green.Import =>
                    imports.add(importSpec(item, child))
                    return true
                case Green.Features =>
                    file.feature = features(item, child)
                    return true
                case Green.Annotation => ()
                case _ => return false
            }
        }
        false
    }

    func features(item: GreenItem, node: GreenItem): ParsedFeaturesDirective {
        let result = ParsedFeaturesDirective()
        let set = ParsedFeaturesSet()
        let content = ArrayList<?ParsedFeatureId>()
        let commas = ArrayList<ParsePosition>()
        let cursor = GreenCursor(node.items)
        result.featuresPos = cursor.token().pos
        while (cursor.more) {
            let child = cursor.take()
            if (child.isNode) {
                let (names, poses, dots) = path(GreenCursor(child.items))
                let feature = ParsedFeatureId()
                feature.identifiers = names
                feature.identPoses = poses
                feature.dotPoses = dots
                content.add(span(feature, child))
            } else if (child.isToken(K.LCURL)) {
                set.lCurlPos = child.begin
            } else if (child.isToken(K.RCURL)) {
                set.rCurlPos = child.begin
            } else {
                commas.add(child.begin)
            }
        }
        set.content = content.toArray()
        set.commaPoses = commas.toArray()
        result.featuresSet = range(set, set.lCurlPos, node.end)
        range(result, item.begin, node.end)
    }

    /* Names separated by '.' or '::', up to the first token that continues neither. */
    func path(cursor: GreenCursor): (Array<?String>, Array<ParsePosition>, Array<ParsePosition>) {
        let names = ArrayList<?String>()
        let poses = ArrayList<ParsePosition>()
        let dots = ArrayList<ParsePosition>()
        while (cursor.seesToken) {
            if (cursor.see(K.DOT) || cursor.see(K.DOUBLE_COLON)) {
                dots.add(cursor.token().pos)
                continue
            }
            if (cursor.see(K.MUL) || cursor.see(K.COMMA) || cursor.see(K.LCURL) || cursor.see(K.RCURL) ||
                names.size > dots.size) {
                break
            }
            let name = cursor.token()
            names.add(name.value)
            poses.add(name.pos)
        }
        (names.toArray(), poses.toArray(), dots.toArray())
    }

    func visibility(item: GreenItem, otherwise: UInt16): UInt16 {
        for (child in item.items where !child.isNode) {
            return child.token.getOrThrow().kind
        }
        otherwise
    }

    func packageSpec(item: GreenItem, node: GreenItem): ParsedPackageSpec {
        let result = ParsedPackageSpec()
        result.accessible = visibility(item, result.accessible)
        let cursor = GreenCursor(node.items)
        if (let Some(word) <- cursor.accept(K.MACRO)) {
            result.hasMacro = true
            result.macroPos = word.pos
        }
        result.packagePos = cursor.token().pos
        let (names, poses, dots) = path(cursor)
        let last = names.size - 1
        result.prefixPaths = names[0..last]
        result.prefixPoses = poses[0..last]
        result.prefixDotPoses = dots
        result.packageName = names[last] ?? ""
        result.packageNamePos = poses[last]
        span(result, item)
    }

    func importSpec(item: GreenItem, node: GreenItem): ParsedImportSpec {
        let result = ParsedImportSpec()
        result.reExport = visibility(item, result.reExport)
        let cursor = GreenCursor(node.items)
        result.importPos = cursor.token().pos
        let content = importContent(cursor)
        content.end = node.end
        result.content = content
        span(result, item)
    }

    func importContent(cursor: GreenCursor): ParsedImportContent {
        let result = ParsedImportContent()
        let begin = cursor.current.begin
        let (names, poses, dots) = path(cursor)
        var end = begin
        var prefix = names.size
        if (cursor.see(K.MUL)) {
            let star = cursor.token()
            result.kind = ParsedImportKind.All
            result.identifier = "*"
            result.identifierPos = star.pos
            end = star.end
        } else if (cursor.seesNode && isGroup(cursor.current)) {
            result.kind = ParsedImportKind.Multi
            end = importGroup(cursor.take(), result)
        } else {
            prefix--
            result.identifier = names[prefix] ?? ""
            result.identifierPos = poses[prefix]
            end = poses[prefix].shift(result.identifier.size)
            if (cursor.seesNode) {
                let words = GreenCursor(cursor.take().items)
                result.kind = ParsedImportKind.Alias
                result.asPos = words.token().pos
                let name = words.token()
                result.asIdentifier = name.value
                result.asIdentifierPos = name.pos
                end = name.end
            }
        }
        result.prefixPaths = names[0..prefix]
        result.prefixPoses = poses[0..prefix]
        result.prefixDotPoses = dots
        range(result, begin, end)
    }

    static func isGroup(item: GreenItem): Bool {
        match (item.kind) {
            case Green.ImportGroup => true
            case _ => false
        }
    }

    func importGroup(item: GreenItem, result: ParsedImportContent): ParsePosition {
        let items = ArrayList<?ParsedImportContent>()
        let commas = ArrayList<ParsePosition>()
        let cursor = GreenCursor(item.items)
        result.leftCurlPos = cursor.position(K.LCURL)
        while (cursor.more && !cursor.see(K.RCURL)) {
            if (let Some(comma) <- cursor.accept(K.COMMA)) {
                commas.add(comma.pos)
            } else {
                items.add(importContent(cursor))
            }
        }
        result.rightCurlPos = cursor.position(K.RCURL)
        result.items = items.toArray()
        result.commaPoses = commas.toArray()
        item.end
    }

    /* Annotations and macros */
    func annotation(item: GreenItem): ParsedAnnotation {
        let result = ParsedAnnotation()
        let cursor = GreenCursor(item.items)
        result.isCompileTimeVisible = cursor.token().isKind(K.AT_EXCL)
        let (names, poses, _) = path(nameOnly(cursor))
        result.identifier = names[names.size - 1] ?? ""
        result.identPos = poses[0]
        let inner = if (cursor.seesNode) { GreenCursor(cursor.take().items) } else { cursor }
        if (let Some(open) <- inner.accept(K.LSQUARE)) {
            result.leftSquarePos = open.pos
            result.rightSquarePos = item.end.shift(-1)
            if (result.identifier == "Attribute") {
                let attrs = ArrayList<?ParsedToken>()
                let commas = ArrayList<ParsePosition>()
                for (token in tree.tokensBetween(open.row, item.last.getOrThrow().row) where token.kind != TK_NL) {
                    if (token.isKind(K.COMMA)) {
                        commas.add(token.pos)
                    } else {
                        attrs.add(token)
                    }
                }
                result.attrs = attrs.toArray()
                result.attrCommasPos = commas.toArray()
            } else if (result.identifier == "When") {
                result.condExpr = argumentValue(inner.take())
            } else {
                result.args = arguments(inner, K.RSQUARE)
            }
        }
        span(result, item)
    }

    func argumentValue(item: GreenItem): ParsedExpr {
        match (item.kind) {
            case Green.Argument => expr(item.items[item.items.size - 1])
            case _ => expr(item)
        }
    }

    func nameOnly(cursor: GreenCursor): GreenCursor {
        let names = ArrayList<GreenItem>()
        while (cursor.seesToken && !cursor.see(K.LSQUARE) && !cursor.see(K.LPAREN)) {
            names.add(cursor.take())
        }
        GreenCursor(names)
    }

    func arguments(cursor: GreenCursor, close: K): Array<?ParsedFuncArg> {
        let args = ArrayList<?ParsedFuncArg>()
        var previous: ?ParsedFuncArg = None
        while (cursor.more && !cursor.see(close)) {
            if (let Some(comma) <- cursor.accept(K.COMMA)) {
                if (let Some(arg) <- previous) {
                    arg.commaPos = comma.pos
                }
                continue
            }
            previous = argument(cursor.take())
            args.add(previous)
        }
        args.toArray()
    }

    func annotationArguments(item: GreenItem): Array<?ParsedFuncArg> {
        let args = ArrayList<GreenItem>()
        collectArguments(item, args)
        arguments(GreenCursor(args), K.END)
    }

    func collectArguments(item: GreenItem, into: ArrayList<GreenItem>): Unit {
        for (child in item.items) {
            if (!child.isNode) {
                if (child.isToken(K.COMMA)) {
                    into.add(child)
                }
                continue
            }
            match (child.kind) {
                case Green.Argument => into.add(child)
                case _ => collectArguments(child, into)
            }
        }
    }

    func argument(item: GreenItem): ParsedFuncArg {
        let result = ParsedFuncArg()
        let cursor = GreenCursor(item.items)
        if (cursor.seesToken) {
            let name = cursor.token()
            if (name.isKind(K.INOUT)) {
                result.withInout = true
                result.inoutPos = name.pos
            } else {
                result.name = name.value
                result.namePos = name.pos
                result.colonPos = cursor.position(K.COLON)
            }
        }
        var value = cursor.take()
        match (value.kind) {
            case Green.Prefix where value.items[0].isToken(K.INOUT) =>
                result.withInout = true
                result.inoutPos = value.begin
                value = value.items[1]
            case _ => ()
        }
        result.expr = expr(value)
        span(result, item)
    }
}

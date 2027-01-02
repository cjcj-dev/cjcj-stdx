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
    /* Statements */
    func statements(cursor: GreenCursor): Array<?ParsedNode> {
        let result = ArrayList<?ParsedNode>()
        while (cursor.seesNode || cursor.see(K.SEMI)) {
            let item = cursor.take()
            if (item.isNode) {
                addStatement(item, result)
            }
        }
        result.toArray()
    }

    func addStatement(item: GreenItem, into: ArrayList<?ParsedNode>): Unit {
        match (item.kind) {
            case Green.Statement => ()
            case _ =>
                into.add(node(item))
                return
        }
        let annotations = ArrayList<?ParsedAnnotation>()
        for (child in item.items where child.isNode) {
            if (isAnnotation(child)) {
                annotations.add(annotation(child))
                continue
            }
            let parsed = node(child)
            match (parsed) {
                case decl: ParsedDecl => annotate(decl, annotations)
                case _ => ()
            }
            into.add(parsed)
        }
    }

    static func annotate(decl: ParsedDecl, annotations: ArrayList<?ParsedAnnotation>): Unit {
        if (annotations.isEmpty()) {
            return
        }
        let all = ArrayList<?ParsedAnnotation>(annotations)
        all.add(all: decl.declBase.annotations)
        decl.declBase.annotations = all.toArray()
        decl.begin = annotations[0].getOrThrow().begin
    }

    func node(item: GreenItem): ParsedNode {
        if (isDeclaration(item) && !onlyMacroCall(item)) {
            return declaration(item)
        }
        expr(item)
    }

    static func isDeclaration(item: GreenItem): Bool {
        match (item.kind) {
            case Green.Declaration | Green.VarDecl | Green.FuncDecl | Green.MacroDecl | Green.MainDecl | Green.ClassDecl |
                Green.InterfaceDecl | Green.StructDecl | Green.EnumDecl | Green.ExtendDecl | Green.TypeAlias |
                Green.PropDecl | Green.ForeignBlock | Green.Constructor | Green.Finalizer | Green.PrimaryConstructor |
                Green.GlobalAsm => true
            case _ => false
        }
    }

    static func onlyMacroCall(item: GreenItem): Bool {
        item.items.size == 1 && isMacroCall(item.items[0])
    }

    func block(item: GreenItem): ParsedBlock {
        let result = ParsedBlock()
        var cursor = GreenCursor(item.items)
        if (let Some(keyword) <- cursor.accept(K.UNSAFE)) {
            result.isUnsafe = true
            result.unsafePos = keyword.pos
            cursor = GreenCursor(cursor.take().items)
        }
        result.leftCurlPos = cursor.position(K.LCURL)
        result.body = statements(cursor)
        result.rightCurlPos = cursor.position(K.RCURL)
        span(result, item)
    }

    func jump(item: GreenItem): ParsedExpr {
        let cursor = GreenCursor(item.items)
        let keyword = cursor.token()
        let value = if (cursor.more) { Some(expr(cursor.take())) } else { Option<ParsedExpr>.None }
        if (keyword.isKind(K.RETURN)) {
            let result = ParsedReturnExpr()
            result.returnPos = keyword.pos
            result.expr = value
            return span(result, item)
        }
        if (keyword.isKind(K.THROW)) {
            let result = ParsedThrowExpr()
            result.expr = value
            return span(result, item)
        }
        let result = ParsedJumpExpr()
        result.isBreak = keyword.isKind(K.BREAK)
        span(result, item)
    }

    func effect(item: GreenItem): ParsedExpr {
        let cursor = GreenCursor(item.items)
        if (cursor.token().isKind(K.PERFORM)) {
            let result = ParsedPerformExpr()
            result.expr = expr(cursor.take())
            return span(result, item)
        }
        let result = ParsedResumeExpr()
        if (let Some(keyword) <- cursor.accept(K.WITH)) {
            result.withPos = keyword.pos
            result.withExpr = expr(cursor.take())
        } else if (let Some(keyword) <- cursor.accept(K.THROWING)) {
            result.throwingPos = keyword.pos
            result.throwingExpr = expr(cursor.take())
        }
        span(result, item)
    }

    func spawnExpr(item: GreenItem): ParsedExpr {
        let result = ParsedSpawnExpr()
        let cursor = GreenCursor(item.items)
        result.spawnPos = cursor.token().pos
        var body = cursor.take()
        if (cursor.more) {
            let inner = GreenCursor(body.items)
            result.hasArg = true
            result.leftParenPos = inner.position(K.LPAREN)
            result.rightParenPos = body.end.shift(-1)
            for (value in arguments(inner, K.RPAREN)) {
                result.spawnArgExpr = value.getOrThrow().expr
                break
            }
            body = cursor.take()
        }
        result.taskExpr = expr(body)
        span(result, item)
    }

    func tryExpr(item: GreenItem): ParsedExpr {
        let result = ParsedTryExpr()
        let cursor = GreenCursor(item.items)
        cursor.token()
        if (let Some(open) <- cursor.accept(K.LPAREN)) {
            result.isResourceSpec = true
            result.resourceSpecLparenPos = open.pos
            resources(cursor, result)
            result.resourceSpecRparenPos = cursor.position(K.RPAREN)
        }
        result.tryBlock = block(cursor.take())
        let blocks = ArrayList<?ParsedBlock>()
        let patterns = ArrayList<?ParsedPattern>()
        let keywords = ArrayList<ParsePosition>()
        let opens = ArrayList<ParsePosition>()
        let closes = ArrayList<ParsePosition>()
        let handlers = ArrayList<?ParsedHandler>()
        while (cursor.more) {
            let clause = cursor.take()
            let inner = GreenCursor(clause.items)
            let keyword = inner.token()
            if (keyword.isKind(K.FINALLY)) {
                result.finallyPos = keyword.pos
                result.finallyBlock = block(inner.take())
                continue
            }
            let open = inner.position(K.LPAREN)
            let caught = pattern(inner.take())
            let close = inner.position(K.RPAREN)
            let body = block(inner.take())
            if (keyword.isKind(K.HANDLE)) {
                let handler = ParsedHandler()
                handler.handlerPos = keyword.pos
                handler.commandPattern = caught
                handler.handleBlock = body
                handlers.add(span(handler, clause))
            } else {
                keywords.add(keyword.pos)
                opens.add(open)
                patterns.add(caught)
                closes.add(close)
                blocks.add(body)
            }
        }
        result.catchBlocks = blocks.toArray()
        result.catchPatterns = patterns.toArray()
        result.catchPosVec = keywords.toArray()
        result.catchLeftParenPosVec = opens.toArray()
        result.catchRightParenPosVec = closes.toArray()
        result.handlers = handlers.toArray()
        span(result, item)
    }

    func resources(cursor: GreenCursor, result: ParsedTryExpr): Unit {
        let specs = ArrayList<?ParsedVarDecl>()
        let commas = ArrayList<ParsePosition>()
        while (cursor.seesNode) {
            let target = cursor.take()
            let resource = named(ParsedVarDecl(), target.first.getOrThrow())
            let binding = GreenCursor(target.items)
            while (binding.more && !binding.see(K.COLON)) {
                binding.take()
            }
            if (let Some(colon) <- binding.accept(K.COLON)) {
                resource.colonPos = colon.pos
                resource.typeNode = typeOf(binding.take())
            }
            resource.assignPos = cursor.position(K.ASSIGN)
            let value = cursor.take()
            resource.initializer = expr(value)
            specs.add(range(resource, target.begin, value.end))
            if (let Some(comma) <- cursor.accept(K.COMMA)) {
                commas.add(comma.pos)
            }
        }
        result.resourceSpec = specs.toArray()
        result.resourceSpecCommaPosVec = commas.toArray()
    }
}

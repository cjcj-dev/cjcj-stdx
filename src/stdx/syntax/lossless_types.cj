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
    /* Types */
    func typeOf(item: GreenItem): ParsedType {
        if (!item.isNode) {
            let token = item.token.getOrThrow()
            return if (isPrimitive(token)) { primitive(token) } else { namedType(item) }
        }
        match (item.kind) {
            case Green.OptionalType =>
                let result = ParsedOptionType()
                let marks = ArrayList<ParsePosition>()
                for (child in item.items) {
                    if (child.isToken(K.QUEST)) {
                        marks.add(child.begin)
                    } else if (isLocalMode(child)) {
                        attachLocalMode(result, child)
                    } else {
                        result.componentType = typeOf(child)
                    }
                }
                result.questNum = Int32(marks.size)
                result.questVector = marks.toArray()
                span(result, item)
            case Green.PrimitiveType =>
                let token = item.first.getOrThrow()
                if (token.isKind(K.THISTYPE)) {
                    return span(ParsedThisType(), item)
                }
                primitive(token)
            case Green.VArrayType => varrayType(item)
            case Green.RefType => namedType(item)
            case Green.TupleType | Green.FunctionType | Green.Paren => parenthesisedType(item)
            case _ =>
                let result = typeOf(item.items[0])
                if (item.items.size > 1) { attachLocalMode(result, item.items[1]) }
                result.end = item.end
                result
        }
    }

    static func isLocalMode(item: GreenItem): Bool {
        match (item.kind) {
            case Green.LocalMode => true
            case _ => false
        }
    }

    static func isPrimitive(token: ParsedToken): Bool {
        Int64(token.kind) >= K.INT8.code && Int64(token.kind) <= K.UNIT.code
    }

    func primitive(token: ParsedToken): ParsedPrimitiveType {
        let result = ParsedPrimitiveType()
        result.typeStr = token.value
        result.kind = primitiveCode(token)
        range(result, token.pos, token.end)
    }

    static func primitiveCode(token: ParsedToken): UInt16 {
        let code = Int64(token.kind)
        let value = if (token.isKind(K.UNIT)) {
            1
        } else if (token.isKind(K.NOTHING)) {
            18
        } else if (token.isKind(K.RUNE)) {
            17
        } else if (token.isKind(K.BOOLEAN)) {
            19
        } else if (code >= K.FLOAT16.code) {
            code - K.FLOAT16.code + 13
        } else if (code >= K.UINT8.code) {
            code - K.UINT8.code + 8
        } else {
            code - K.INT8.code + 2
        }
        UInt16(value)
    }

    func typeArguments(item: GreenItem): (ParsePosition, Array<?ParsedType>, ParsePosition) {
        let result = ArrayList<?ParsedType>()
        var previous: ?ParsedType = None
        let cursor = GreenCursor(item.items)
        let left = cursor.position(K.LT)
        while (cursor.more && !cursor.see(K.GT)) {
            if (let Some(comma) <- cursor.accept(K.COMMA)) {
                if (let Some(argument) <- previous) {
                    argument.typeBase.commaPos = comma.pos
                }
                continue
            }
            previous = typeOf(cursor.take())
            result.add(previous)
        }
        (left, result.toArray(), cursor.position(K.GT))
    }

    func namedType(item: GreenItem): ParsedType {
        let cursor = GreenCursor(if (item.isNode) { item.items } else { ArrayList<GreenItem>([item]) })
        let name = cursor.token()
        let reference = ParsedReference()
        reference.identifier = name.value
        reference.identifierPos = name.pos
        let simple = ParsedRefType()
        simple.ref = reference
        var end = name.end
        if (cursor.seesNode) {
            let node = cursor.take()
            let (left, arguments, right) = typeArguments(node)
            simple.leftAnglePos = left
            simple.typeArguments = arguments
            simple.rightAnglePos = right
            end = node.end
        }
        var result: ParsedType = range(simple, name.pos, end)
        while (cursor.seesToken) {
            let qualified = ParsedQualifiedType()
            qualified.baseType = result
            qualified.dotPos = cursor.token().pos
            let field = cursor.token()
            qualified.field = field.value
            qualified.fieldPos = field.pos
            end = field.end
            if (cursor.seesNode) {
                let node = cursor.take()
                let (left, arguments, right) = typeArguments(node)
                qualified.leftAnglePos = left
                qualified.typeArguments = arguments
                qualified.rightAnglePos = right
                end = node.end
            }
            result = range(qualified, name.pos, end)
        }
        result
    }

    func varrayType(item: GreenItem): ParsedVArrayType {
        let result = ParsedVArrayType()
        let cursor = GreenCursor(item.items)
        result.varrayPos = cursor.token().pos
        result.leftAnglePos = cursor.position(K.LT)
        let element = typeOf(cursor.take())
        element.typeBase.commaPos = cursor.position(K.COMMA)
        result.typeArgument = element
        let constant = ParsedConstantType()
        constant.dollarPos = cursor.position(K.DOLLAR)
        let size = cursor.take()
        constant.constantExpr = if (size.isNode) { expr(size) } else { literal(size.token.getOrThrow()) }
        result.constantType = range(constant, constant.dollarPos, size.end)
        result.rightAnglePos = cursor.position(K.GT)
        span(result, item)
    }

    func parenthesisedType(item: GreenItem): ParsedType {
        let elements = ArrayList<?ParsedType>()
        var previous: ?ParsedType = None
        let commas = ArrayList<ParsePosition>()
        let cursor = GreenCursor(item.items)
        let open = cursor.position(K.LPAREN)
        while (cursor.more && !cursor.see(K.RPAREN)) {
            if (let Some(comma) <- cursor.accept(K.COMMA)) {
                if (let Some(element) <- previous) {
                    element.typeBase.commaPos = comma.pos
                }
                commas.add(comma.pos)
                continue
            }
            if (cursor.seesToken && (cursor.ahead(1)?.isToken(K.COLON) ?? false)) {
                let name = cursor.token()
                let colonPos = cursor.token().pos
                let named = typeOf(cursor.take())
                named.typeBase.typeParameterName = name.value
                named.typeBase.colonPos = colonPos
                named.typeBase.typePos = named.begin
                named.begin = name.pos
                previous = named
            } else {
                previous = typeOf(cursor.take())
            }
            elements.add(previous)
        }
        let close = cursor.position(K.RPAREN)
        if (let Some(arrow) <- cursor.accept(K.ARROW)) {
            let function = ParsedFuncType()
            function.leftParenPos = open
            function.paramTypes = elements.toArray()
            function.rightParenPos = close
            function.arrowPos = arrow.pos
            function.retType = typeOf(cursor.take())
            return span(function, item)
        }
        if (elements.size == 1) {
            let single = ParsedParenType()
            single.leftParenPos = open
            single.typeNode = elements[0]
            single.rightParenPos = close
            return span(single, item)
        }
        let tuple = ParsedTupleType()
        tuple.leftParenPos = open
        tuple.fieldTypes = elements.toArray()
        tuple.rightParenPos = close
        tuple.commaPosVector = commas.toArray()
        span(tuple, item)
    }
}

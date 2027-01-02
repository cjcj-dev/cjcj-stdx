/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.ast.{getTokenKind, Token, TokenKind, Tokens}
import std.collection.*

// Emits the lossless green tree from a parse tree, restoring whitespace from token positions.
class SyntaxTreeEmitter {
    // The intermediate table is required even when its NodeBase is absent.
    private func typeNodeBase(base: ?ParsedTypeBase): ?ParsedNodeBase {
        (base ?? throw NoneValueException()).base
    }

    private func declNodeBase(base: ?ParsedDeclBase): ?ParsedNodeBase {
        (base ?? throw NoneValueException()).base
    }

    private let builder = SyntaxNodeBuilder()
    private var cursorLine: Int32 = 1 // default (line: 1, column: 1)
    private var cursorColumn: Int32 = 1
    private var curChildren = ArrayList<SyntaxNodeImpl>() // record current context node
    private var innerComments = Array<Option<ParsedCommentGroup>>()
    private var leadCommentNodes = ArrayList<SyntaxNodeImpl>()
    private var trailComments = Array<Option<ParsedCommentGroup>>()

    static func translate(root: ParsedNode, preChildren!: Array<SyntaxNodeImpl> = []): ?SyntaxNodeImpl {
        SyntaxTreeEmitter().transRoot(root, preChildren)
    }

    private func transRoot(root: ParsedNode, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        match (root) {
            case v: ParsedFile => transFile(v)
            case v: ParsedDecl => transDecl(v, preChildren)
            case v: ParsedExpr => transExpr(v, preChildren)
            case v: ParsedImportSpec => transImportList(v)
            case v: ParsedFeaturesDirective => transFeaturesDirective(v)
            case _ => throw UnsupportedException("The current version does not support this node.")
        }
    }

    /* util funcs*/
    // add a child into parent
    private func addChild(children: ArrayList<SyntaxNodeImpl>, node: ?SyntaxNodeImpl) {
        if (let Some(child) <- node) {
            children.add(child)
        }
    }

    private func isBetweenCursorAndDest(cursorLine: Int32, cursorColumn: Int32, desLine: Int32, desColumn: Int32,
        commentLine: Int32, commentColumn: Int32): Bool {
        // check if the comments locate between the Cursor and the Destination position
        let afterCursor: Bool = cursorLine < commentLine || (cursorLine == commentLine && cursorColumn <= commentColumn)
        let beforeDest: Bool = commentLine < desLine || (commentLine == desLine && commentColumn < desColumn)
        if (afterCursor && beforeDest) {
            return true
        }
        return false
    }

    private func addInnerComments(line: Int32, column: Int32, needNewLine!: Bool = true): Unit {
        for (commentGroup in innerComments) {
            let tmpGroupList = [commentGroup]
            if (let Some(cmtStartPos) <- getCommentGroupListBeginPos(tmpGroupList) && isBetweenCursorAndDest(cursorLine,
                cursorColumn, line, column, cmtStartPos.line, cmtStartPos.column)) {
                /*
                if comments exist, and the comments locate between the Cursor and the Destination position,
                addWhitespace before the comment, then addComments, addWhitespace before the Destination position at last
                 */
                addWhitespaceWithoutComment(cmtStartPos.line, cmtStartPos.column, needNewLine: needNewLine)
                moveCursorColumn(cmtStartPos, 0)

                let tmpChildren = curChildren
                addChild(curChildren, transCommentGroupList(tmpGroupList))
                curChildren = tmpChildren
            }
        }
    }

    // add whitespace into curNode by [(cursorLine, cursorColumn) -- (line, column)]
    // needNewLine == false indicates that no newline is added.
    private func addWhitespace(line: Int32, column: Int32, needNewLine!: Bool = true): Unit {
        if (innerComments.size > 0) {
            addInnerComments(line, column, needNewLine: needNewLine)
        }
        addWhitespaceWithoutComment(line, column, needNewLine: needNewLine)
    }

    private func addWhitespaceWithoutComment(line: Int32, column: Int32, needNewLine!: Bool = true): Unit {
        var scol = column // default no spaces needed
        if (cursorLine == line) {
            scol = cursorColumn // the same line
        } else if (cursorLine < line) {
            scol = 1 // add current column - 1 spaces
            if (needNewLine) {
                addChild(curChildren, builder.buildNewline(Int64(line - cursorLine)))
            }
        }
        if (column - scol > 0) {
            addChild(curChildren, builder.buildSpace(Int64(column - scol)))
        }
        if (cursorLine < line || (cursorLine == line && cursorColumn <= column)) {
            (cursorLine, cursorColumn) = (line, column)
        }
    }

    private func addWhitespace(curPos: ParsePosition, needNewLine!: Bool = true) {
        addWhitespace(curPos.line, curPos.column, needNewLine: needNewLine)
    }

    private func moveCursorColumn(pos: ParsePosition, offset: Int64) {
        (cursorLine, cursorColumn) = (pos.line, pos.column + Int32(offset))
    }

    private func moveCursorColumn(col!: Int32 = 1) {
        cursorColumn += col
    }

    private func moveCursorLine(line!: Int32 = 1) {
        cursorColumn = 1
        cursorLine += line
    }

    private func moveCursorToBegin(base: ?ParsedNodeBase) {
        if (let Some(node) <- base) {
            let begin = node.begin
            // move cursor
            (cursorLine, cursorColumn) = (begin.line, begin.column)
        }
    }

    private func addWhitespaceAndMoveCursorToBegin(base: ?ParsedNodeBase) {
        if (let Some(node) <- base) {
            let begin = getNodeCommentBeginPos(node)
            addWhitespaceAndMoveCursor(begin)
        }
    }

    private func getNodeCommentBeginPos(base: ParsedNodeBase) {
        var begin = base.begin
        if (let Some(comments) <- base.comments) {
            let leadComments = comments.leadingComments
            if (let Some(startPos) <- getCommentGroupListBeginPos(leadComments)) {
                begin = startPos
            }
        }
        begin
    }

    private func moveCursorToEnd(base: ?ParsedNodeBase) {
        if (let Some(node) <- base) {
            let end = node.end
            // Prevent position rollback
            if (cursorLine < end.line || (cursorLine == end.line && cursorColumn < end.column)) {
                (cursorLine, cursorColumn) = (end.line, end.column)
            }
        }
    }

    private func addWhitespaceAndMoveCursorToEnd(base: ?ParsedNodeBase) {
        if (let Some(node) <- base) {
            let end = node.end
            addWhitespace(end.line, end.column - 1)
            // move cursor
            (cursorLine, cursorColumn) = (end.line, end.column)
        }
    }

    private func addWhitespaceAndMoveCursor(curPos: ParsePosition, needNewLine!: Bool = true) {
        addWhitespace(curPos, needNewLine: needNewLine)
        if (cursorLine < curPos.line || (cursorLine == curPos.line && cursorColumn <= curPos.column)) {
            (cursorLine, cursorColumn) = (curPos.line, curPos.column)
        }
    }

    private func moveCursorString(pos: ParsePosition, str: String) {
        var strSplit = str.replace("\r\n", "\n").split("\n")
        if (strSplit.size > 1) {
            // The string contains newline characters; first, move the cursor line,
            // and the column position is determined by the last line of the string.
            cursorLine = pos.line + Int32(strSplit.size) - 1
            cursorColumn = Int32(strSplit[strSplit.size - 1].size + 1)
        } else {
            // The string is single line, simply move the column.
            (cursorLine, cursorColumn) = (pos.line, pos.column + Int32(str.size))
        }
    }

    private func resetGlobalVariables(ret: ArrayList<SyntaxNodeImpl>, innerCmts: Array<Option<ParsedCommentGroup>>) {
        curChildren = ret
        innerComments = innerCmts
    }

    private func getSyntaxImplKind(num: UInt16): SyntaxNodeKind {
        match (num) {
            case 8 /*EXP*/ => SyntaxNodeKind.ExpToken
            case 9 /*MUL*/ => SyntaxNodeKind.MulToken
            case 10 /*MOD*/ => SyntaxNodeKind.ModToken
            case 11 /*DIV*/ => SyntaxNodeKind.DivToken
            case 12 /*ADD*/ => SyntaxNodeKind.AddToken
            case 13 /*SUB*/ => SyntaxNodeKind.SubToken
            case 14 /*INCR*/ => SyntaxNodeKind.IncrToken
            case 15 /*DECR*/ => SyntaxNodeKind.DecrToken
            case 16 /*AND*/ => SyntaxNodeKind.AndToken
            case 17 /*OR*/ => SyntaxNodeKind.OrToken
            case 18 /*COALESCING  */ => SyntaxNodeKind.CoalescingToken
            case 19 /*PIPELINE*/ => SyntaxNodeKind.PipelineToken
            case 20 /*COMPOSITION */ => SyntaxNodeKind.CompositionToken
            case 21 /*NOT*/ => SyntaxNodeKind.NotToken
            case 22 /*BITAND*/ => SyntaxNodeKind.BitAndToken
            case 23 /*BITOR */ => SyntaxNodeKind.BitOrToken
            case 24 /*BITXOR*/ => SyntaxNodeKind.BitXorToken
            case 25 /*BITNOT*/ => SyntaxNodeKind.BitNotToken
            case 26 /*LSHIFT*/ => SyntaxNodeKind.LShiftToken
            case 27 /*RSHIFT*/ => SyntaxNodeKind.RShiftToken
            case 30 /*ASSIGN*/ => SyntaxNodeKind.AssignToken
            case 31 /*ADDASSIGN*/ => SyntaxNodeKind.AddAssignToken
            case 32 /*SUBASSIGN*/ => SyntaxNodeKind.SubAssignToken
            case 34 /*EXPASSIGN*/ => SyntaxNodeKind.ExpAssignToken
            case 33 /*MULASSIGN*/ => SyntaxNodeKind.MulAssignToken
            case 35 /*DIVASSIGN*/ => SyntaxNodeKind.DivAssignToken
            case 36 /*MODASSIGN*/ => SyntaxNodeKind.ModAssignToken
            case 37 /*ANDASSIGN*/ => SyntaxNodeKind.AndAssignToken
            case 38 /*ORASSIGN*/ => SyntaxNodeKind.OrAssignToken
            case 39 /*BITANDASSIGN*/ => SyntaxNodeKind.BitAndAssignToken
            case 40 /*BITORASSIGN*/ => SyntaxNodeKind.BitOrAssignToken
            case 41 /*BITXORASSIGN*/ => SyntaxNodeKind.BitXorAssignToken
            case 42 /*LSHIFTASSIGN*/ => SyntaxNodeKind.LShiftAssignToken
            case 43 /*RSHIFTASSIGN*/ => SyntaxNodeKind.RShiftAssignToken
            case 53 /*LT*/ => SyntaxNodeKind.LtToken
            case 54 /*GT*/ => SyntaxNodeKind.GtToken
            case 55 /*LE*/ => SyntaxNodeKind.LeToken
            case 56 /*GE*/ => SyntaxNodeKind.GeToken
            case 59 /*NOTEQ*/ => SyntaxNodeKind.NotEqToken
            case 60 /*EQUAL*/ => SyntaxNodeKind.EqualToken
            case 93 /*CONST*/ => SyntaxNodeKind.ConstToken
            case 118 /*STATIC*/ => SyntaxNodeKind.StaticToken
            case 119 /*PUBLIC*/ => SyntaxNodeKind.PublicToken
            case 120 /*PRIVATE*/ => SyntaxNodeKind.PrivateToken
            case 121 /*INTERNAL*/ => SyntaxNodeKind.InternalToken
            case 122 /*PROTECTED*/ => SyntaxNodeKind.ProtectedToken
            case 123 /*OVERRIDE*/ => SyntaxNodeKind.OverrideToken
            case 124 /*REDEF*/ => SyntaxNodeKind.RedefToken
            case 125 /*ABSTRACT*/ => SyntaxNodeKind.AbstractToken
            case 126 /*SEALED*/ => SyntaxNodeKind.SealedToken
            case 127 /*OPEN*/ => SyntaxNodeKind.OpenToken
            case 128 /*FOREIGN*/ => SyntaxNodeKind.ForeignToken
            case 129 /*INOUT*/ => SyntaxNodeKind.InoutToken
            case 130 /*MUT*/ => SyntaxNodeKind.MutToken
            case 131 /*UNSAFE*/ => SyntaxNodeKind.UnsafeToken
            case 132 /*OPERATOR*/ => SyntaxNodeKind.OperatorToken
            case _ => SyntaxNodeKind.Invalid
        }
    }

    private func isValidPosition(pos: ParsePosition): Bool {
        if (pos.line == 0 && pos.column == 0) {
            return false
        }
        return true
    }

    private func isSamePosition(pos1: ParsePosition, pos2: ParsePosition) {
        return pos1.fileId == pos2.fileId && pos1.line == pos2.line && pos1.column == pos2.column
    }

    // add expr to curNode
    private func transNoTerminalExpr(expr: ParsedExpr, isInterpol!: Bool = false) {
        addWhitespaceAndMoveCursorToBegin(expr.base)
        addChild(curChildren, transExpr(expr, [], isInterpol: isInterpol))
        moveCursorToEnd(expr.base)
    }

    // add type to curNode,  startFromBegin = false indicates translate from the TypePos of the type.
    private func transType(ty: ParsedType, startFromBegin!: Bool = true) {
        if (let Some(tyBase) <- ty.base) {
            if (!startFromBegin) {
                let beginPos = tyBase.typePos
                addWhitespaceAndMoveCursor(beginPos)
            } else {
                addWhitespaceAndMoveCursorToBegin(tyBase.base)
            }
            addChild(curChildren, transTypeAnnotation(ty))
            moveCursorToEnd(tyBase.base)
        }
    }

    // add basic terminal to curNode
    private func transBasicTerminal(begin: ParsePosition, kind: SyntaxNodeKind) {
        if (isValidPosition(begin)) {
            // add prefix whitespace
            addWhitespace(begin)
            // add basic terminal
            addChild(curChildren, builder.buildBasicTerminal(kind))
            // move cursor
            moveCursorColumn(begin, kind.toString().size)
        }
    }

    private func transTokenTerminal(begin: ParsePosition, kind: TokenKind, value: String,
        needNewLine!: Bool = true, delimiterNum!: UInt32 = 0, isSingleQuote!: Bool = false, hasEscape!: Bool = false) {
        if (!isValidPosition(begin)) {
            return
        }
        // add prefix whitespace
        addWhitespace(begin, needNewLine: needNewLine)
        var quoteToken = builder.buildQuote(isSingleQuote)
        let tokenValue = builder.buildTokenTerminal(kind, value, hasEscape: hasEscape)
        let valueEscaped = tokenValue.toString()
        var moveStr = valueEscaped
        // add Token terminal, handle strings and character types separately.
        if (kind == TokenKind.MULTILINE_RAW_STRING) {
            let hashToken = builder.buildHash(Int64(delimiterNum))
            curChildren.add(all: [hashToken, quoteToken, tokenValue, quoteToken, hashToken])
            moveStr = '#' * Int64(delimiterNum) + '"' + valueEscaped + '"' + '#' * Int64(delimiterNum)
        } else if (kind == TokenKind.MULTILINE_STRING) {
            quoteToken = builder.buildTripleQuote(isSingleQuote)
            curChildren.add(all: [quoteToken, builder.buildNewline(1), tokenValue, quoteToken])
            moveStr = "'''\n" + valueEscaped + "'''"
        } else if (kind == TokenKind.STRING_LITERAL || kind == TokenKind.SINGLE_QUOTED_STRING_LITERAL) {
            curChildren.add(all: [quoteToken, tokenValue, quoteToken])
            moveStr = "'" + valueEscaped + "'"
        } else if (kind == RUNE_LITERAL) {
            let prefix = builder.buildBasicTerminal(SyntaxNodeKind.RunePrefixToken)
            curChildren.add(all: [prefix, quoteToken, tokenValue, quoteToken])
            moveStr = "r'" + valueEscaped + "'"
        } else {
            curChildren.add(tokenValue)
        }

        // move cursor
        moveCursorString(begin, moveStr)
    }

    // add identifier to curNode
    private func transIdentifier(idPos: ParsePosition, id: String) {
        if (isValidPosition(idPos)) {
            addWhitespace(idPos)
            addChild(curChildren, builder.buildValuedTerminal(SyntaxNodeKind.IdentToken, id))
            moveCursorColumn(idPos, id.size)
        }
    }

    private func transImportContent(content: ParsedImportContent): ?SyntaxNodeImpl {
        let (kind, nodeKind) = match (content.kind) {
            case ParsedImportKind.Single => (ImportKind.Single, SyntaxNodeKind.ImportSingle)
            case ParsedImportKind.Alias => (ImportKind.Alias, SyntaxNodeKind.ImportAlias)
            case ParsedImportKind.All => (ImportKind.All, SyntaxNodeKind.ImportAll)
            case ParsedImportKind.Multi => (ImportKind.Multi, SyntaxNodeKind.ImportMulti)
        }
        addWhitespaceAndMoveCursorToBegin(content.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = content.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)

        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        let prefixPaths = content.prefixPaths
        let prefixPoses = content.prefixPoses
        let prefixDotPoses = content.prefixDotPoses
        for (i in 0..prefixPaths.size) {
            if (let Some(path) <- prefixPaths[i]) {
                transIdentifier(prefixPoses[i], path)
            }
            transBasicTerminal(prefixDotPoses[i], SyntaxNodeKind.DotToken)
        }
        let identPos = content.identifierPos
        if (let ImportKind.All <- kind) {
            transBasicTerminal(identPos, SyntaxNodeKind.MulToken)
        } else if (let ImportKind.Multi <- kind) {
            transBasicTerminal(content.leftCurlPos, SyntaxNodeKind.LCurlToken)

            let vItems = content.items
            let commaPoses = content.commaPoses
            for (i in 0..vItems.size) {
                if (let Some(content) <- vItems[i]) {
                    addChild(ret, transImportContent(content))
                    resetGlobalVariables(ret, innerCmts)
                }
                if (i < commaPoses.size) {
                    transBasicTerminal(commaPoses[i], SyntaxNodeKind.CommaToken)
                }
            }
            transBasicTerminal(content.rightCurlPos, SyntaxNodeKind.RCurlToken)
        } else {
            transIdentifier(identPos, content.identifier)
            if (let ImportKind.Alias <- kind) {
                transBasicTerminal(content.asPos, SyntaxNodeKind.AsToken)
                transIdentifier(content.asIdentifierPos, content.asIdentifier)
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(nodeKind, ret.toArray())
    }

    private func transImportList(imports: ParsedImportSpec): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(imports.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = imports.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        let kind = match (imports.reExport) {
            case 119 => SyntaxNodeKind.PublicToken
            case 122 => SyntaxNodeKind.ProtectedToken
            case 121 => SyntaxNodeKind.InternalToken
            case _ => SyntaxNodeKind.PrivateToken
        }
        if (let Some(base) <- imports.base) {
            if (!isSamePosition(imports.importPos, base.begin)) {
                addChild(ret, transModifier(base.begin, kind))
                resetGlobalVariables(ret, innerCmts)
            }
        }
        transBasicTerminal(imports.importPos, SyntaxNodeKind.ImportToken)
        if (let Some(v) <- imports.content) {
            addChild(ret, transImportContent(v))
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ImportSpec, ret.toArray())
    }

    private func getPrimitiveTypeKind(num: UInt16): SyntaxNodeKind {
        match (num) {
            case 1 /*UNIT*/ => SyntaxNodeKind.UnitToken
            case 2 /*INT8*/ => SyntaxNodeKind.Int8Token
            case 3 /*INT16*/ => SyntaxNodeKind.Int16Token
            case 4 /*INT32*/ => SyntaxNodeKind.Int32Token
            case 5 /*INT64*/ => SyntaxNodeKind.Int64Token
            case 6 /*INTNATIVE*/ => SyntaxNodeKind.IntNativeToken
            case 8 /*UINT8*/ => SyntaxNodeKind.UInt8Token
            case 9 /*UINT16*/ => SyntaxNodeKind.UInt16Token
            case 10 /*UINT32*/ => SyntaxNodeKind.UInt32Token
            case 11 /*UINT64*/ => SyntaxNodeKind.UInt64Token
            case 12 /*UINTNATIVE*/ => SyntaxNodeKind.UIntNativeToken
            case 13 /*FLOAT16*/ => SyntaxNodeKind.Float16Token
            case 14 /*FLOAT32*/ => SyntaxNodeKind.Float32Token
            case 15 /*FLOAT64*/ => SyntaxNodeKind.Float64Token
            case 17 /*RUNE*/ => SyntaxNodeKind.RuneToken
            case 18 /*NOTHING*/ => SyntaxNodeKind.NothingToken
            case 19 /*BOOLEAN*/ => SyntaxNodeKind.BooleanToken
            case _ => return SyntaxNodeKind.Invalid
        }
    }

    private func transPrimitiveTypeExpr(primitiveType: ParsedPrimitiveTypeExpr): ?SyntaxNodeImpl {
        return transPrimitiveTypeNode(primitiveType.base, primitiveType.kind, false)
    }

    private func transPrimitiveType(primitiveType: ParsedPrimitiveType): ?SyntaxNodeImpl {
        return transPrimitiveTypeNode(typeNodeBase(primitiveType.base), primitiveType.kind, true)
    }

    private func transPrimitiveTypeNode(nodeBase: ?ParsedNodeBase, primitiveKind: UInt16,
        addPendingTrailComments: Bool): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        let ty = getPrimitiveTypeKind(primitiveKind)
        addChild(ret, builder.buildBasicTerminal(ty))
        moveCursorColumn(col: Int32(ty.size))
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        if (addPendingTrailComments) {
            addTrailCommentNodesToRet(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.PrimitiveType, ret.toArray())
    }

    private func transRefType(ty: ParsedRefType): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = typeNodeBase(ty.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(ref) <- ty.ref) {
            transIdentifier(ref.identifierPos, ref.identifier)
        }
        let typeArguments = ty.typeArguments
        if (typeArguments.size != 0) {
            addChild(ret, transTypeArguments(typeArguments, ty.leftAnglePos, ty.rightAnglePos))
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        addTrailCommentNodesToRet(ret, innerCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.RefType, ret.toArray())
    }

    private func transTypeElementWithOptionalLabel(type_: ParsedType, ret: ArrayList<SyntaxNodeImpl>,
        innerCmts: Array<Option<ParsedCommentGroup>>) {
        if (let Some(db) <- type_.base) {
            var startFromBegin = true
            if (isValidPosition(db.colonPos) && let Some(base) <- db.base) {
                transIdentifier(base.begin, db.typeParameterName)
                transBasicTerminal(db.colonPos, SyntaxNodeKind.ColonToken)
                startFromBegin = false
            }
            transType(type_, startFromBegin: startFromBegin)
            resetGlobalVariables(ret, innerCmts)
            transBasicTerminal(db.commaPos, SyntaxNodeKind.CommaToken)
        }
    }

    private func transFuncType(ty: ParsedFuncType): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = typeNodeBase(ty.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(ty.leftParenPos, SyntaxNodeKind.LParenToken)
        let types = ty.paramTypes
        for (t in types) {
            if (let Some(type_) <- t) {
                transTypeElementWithOptionalLabel(type_, ret, innerCmts)
            }
        }
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(ty.rightParenPos, SyntaxNodeKind.RParenToken)
        transBasicTerminal(ty.arrowPos, SyntaxNodeKind.ArrowToken)
        if (let Some(t) <- ty.retType) {
            transType(t)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        addTrailCommentNodesToRet(ret, innerCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.FuncType, ret.toArray())
    }

    private func transThisType(ty: ParsedThisType): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = typeNodeBase(ty.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        addChild(ret, builder.buildBasicTerminal(SyntaxNodeKind.ThisTypeToken))
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        addTrailCommentNodesToRet(ret, innerCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.PrimitiveType, ret.toArray())
    }

    private func transTupleType(ty: ParsedTupleType): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = typeNodeBase(ty.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(ty.leftParenPos, SyntaxNodeKind.LParenToken)
        let types = ty.fieldTypes
        for (t in 0..types.size) {
            if (let Some(type_) <- types[t]) {
                transTypeElementWithOptionalLabel(type_, ret, innerCmts)
            }
        }
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(ty.rightParenPos, SyntaxNodeKind.RParenToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        addTrailCommentNodesToRet(ret, innerCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.TupleType, ret.toArray())
    }

    private func transInnerOptionType(questVec: Array<ParsePosition>, i: Int64, ty: ParsedType): ?SyntaxNodeImpl {
        if (questVec.size == i) {
            if (let Some(tyBase) <- ty.base) {
                addWhitespaceAndMoveCursorToBegin(tyBase.base)
                let ret = transTypeAnnotation(ty)
                return ret
            }
            return None
        } else {
            addWhitespace(questVec[i])
            let ret = ArrayList<SyntaxNodeImpl>()
            addLeadCommentNodesToRet(ret)
            curChildren = ret

            let nodeBase = typeNodeBase(ty.base)
            let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
            addLeadingComments(nodeBase, ret, leadCmts)
            innerComments = innerCmts

            ret.add(builder.buildBasicTerminal(SyntaxNodeKind.QuestToken))
            moveCursorColumn(questVec[i], 1)
            addChild(ret, transInnerOptionType(questVec, i + 1, ty))
            if (trailCmts.size > 0) {
                addChild(ret, transCommentGroupList(trailCmts))
                curChildren = ret
            }
            addTrailCommentNodesToRet(ret, innerCmts)
            return builder.buildNonTerminal(SyntaxNodeKind.OptionType, ret.toArray())
        }
    }

    private func transOptionType(ty: ParsedOptionType): ?SyntaxNodeImpl {
        let questVec = ty.questVector
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        addWhitespace(questVec[0])
        curChildren = ret

        let nodeBase = typeNodeBase(ty.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        ret.add(builder.buildBasicTerminal(SyntaxNodeKind.QuestToken))
        moveCursorColumn(questVec[0], 1)
        if (let Some(t) <- ty.componentType) {
            if (let Some(tyBase) <- t.base) {
                addChild(ret, transInnerOptionType(questVec, 1, t))
                moveCursorToEnd(tyBase.base)
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        addTrailCommentNodesToRet(ret, innerCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        return builder.buildNonTerminal(SyntaxNodeKind.OptionType, ret.toArray())
    }

    private func transParenType(parenType: ParsedParenType): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = typeNodeBase(parenType.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(parenType.leftParenPos, SyntaxNodeKind.LParenToken)
        if (let Some(ty) <- parenType.typeNode) {
            transType(ty)
        }
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(parenType.rightParenPos, SyntaxNodeKind.RParenToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        addTrailCommentNodesToRet(ret, innerCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ParenType, ret.toArray())
    }

    private func transBaseIdentTokens(ty: ParsedType): Unit {
        let ret = curChildren
        match (ty) {
            case v: ParsedRefType =>
                if (let Some(ref) <- v.ref) {
                    transIdentifier(ref.identifierPos, ref.identifier)
                }
            case v: ParsedQualifiedType =>
                let qualifiedType = v
                if (let Some(baseTy) <- qualifiedType.baseType) {
                    transBaseIdentTokens(baseTy)
                    curChildren = ret
                }
                transBasicTerminal(qualifiedType.dotPos, SyntaxNodeKind.DotToken)
                transIdentifier(qualifiedType.fieldPos, qualifiedType.field)
            case _ => throw UnsupportedException("The current version does not support this node.")
        }
    }

    private func transQualifiedType(qualifiedType: ParsedQualifiedType): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = typeNodeBase(qualifiedType.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(baseTy) <- qualifiedType.baseType) {
            transBaseIdentTokens(baseTy)
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(qualifiedType.dotPos, SyntaxNodeKind.DotToken)
        transIdentifier(qualifiedType.fieldPos, qualifiedType.field)
        let typeArguments = qualifiedType.typeArguments
        if (typeArguments.size != 0) {
            addChild(ret,
                transTypeArguments(typeArguments, qualifiedType.leftAnglePos, qualifiedType.rightAnglePos))
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        addTrailCommentNodesToRet(ret, innerCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.QualifiedType, ret.toArray())
    }

    // only use in transVArrayType
    private func transConstantType(constantTy: ParsedConstantType): ?SyntaxNodeImpl {
        transBasicTerminal(constantTy.dollarPos, SyntaxNodeKind.DollarToken)
        if (let Some(constantExpr) <- constantTy.constantExpr) {
            transNoTerminalExpr(constantExpr)
        }
        None
    }

    private func transVArrayType(vArrayType: ParsedVArrayType): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = typeNodeBase(vArrayType.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(vArrayType.varrayPos, SyntaxNodeKind.VArrayToken)
        transBasicTerminal(vArrayType.leftAnglePos, SyntaxNodeKind.LtToken)
        if (let Some(ty) <- vArrayType.typeArgument) {
            transType(ty)
            resetGlobalVariables(ret, innerCmts)
            if (let Some(tb) <- ty.base) {
                transBasicTerminal(tb.commaPos, SyntaxNodeKind.CommaToken)
            }
        }
        if (let Some(constantTy) <- vArrayType.constantType) {
            transTypeAnnotation(constantTy)
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(vArrayType.rightAnglePos, SyntaxNodeKind.GtToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        addTrailCommentNodesToRet(ret, innerCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.VArrayType, ret.toArray())
    }

    private func emitLocalMode(mode: Array<ParsedToken>, children: ArrayList<SyntaxNodeImpl>): Unit {
        curChildren = children
        for (token in mode) {
            addWhitespace(token.pos)
            children.add(TokenTerminal(getTokenKind(token.kind), token.value, isLocalMode: true))
            moveCursorColumn(token.pos, token.value.size)
        }
    }

    private func withLocalMode(node: ?SyntaxNodeImpl, parsed: ParsedNode): ?SyntaxNodeImpl {
        if (parsed.localMode.isEmpty()) { return node }
        let base = node.getOrThrow().requireNonTerminal()
        let children = ArrayList<SyntaxNodeImpl>(base.children)
        emitLocalMode(parsed.localMode, children)
        builder.buildNonTerminal(base.kind, children.toArray(), preChildren: base.preWhiteSpace)
    }

    private func transTypeAnnotation(ty: ParsedType): ?SyntaxNodeImpl {
        let node = match (ty) {
            case v: ParsedPrimitiveType => transPrimitiveType(v)
            case v: ParsedRefType => transRefType(v)
            case v: ParsedFuncType => transFuncType(v)
            case v: ParsedThisType => transThisType(v)
            case v: ParsedParenType => transParenType(v)
            case v: ParsedQualifiedType => transQualifiedType(v)
            case v: ParsedOptionType => transOptionType(v)
            case v: ParsedTupleType => transTupleType(v)
            case v: ParsedConstantType => transConstantType(v)
            case v: ParsedVArrayType => transVArrayType(v)
            case _ => throw UnsupportedException("The current version does not support this node.")
        }
        withLocalMode(node, ty)
    }

    /* translate funcs*/
    private func transFile(file: ParsedFile): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = file.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(featuresNode) <- file.feature) {
            addChild(ret, transFeaturesDirective(featuresNode))
            resetGlobalVariables(ret, innerCmts)
        }

        if (let Some(packageNode) <- file.packageSpec) {
            addChild(ret, transPackageSpec(packageNode))
            resetGlobalVariables(ret, innerCmts)
        }
        let imports = file.imports
        for (imp in imports) {
            if (let Some(import1) <- imp) {
                addChild(ret, transImportList(import1))
                resetGlobalVariables(ret, innerCmts)
            }
        }

        let decls: Array<Option<ParsedDecl>> = file.decls
        for (node in decls) {
            resetGlobalVariables(ret, innerCmts) // set context node
            if (let Some(decl) <- node) {
                addChild(ret, transDecl(decl))
            }
        }
        resetGlobalVariables(ret, innerCmts)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.File, ret.toArray())
    }

    private func transFeatureId(ftr: ParsedFeatureId): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(ftr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let idents = ftr.identifiers
        let identPoses = ftr.identPoses
        let dotPoses = ftr.dotPoses
        for (i in 0..idents.size) {
            if (let Some(item) <- idents[i]) {
                transIdentifier(identPoses[i], item)
            }
            if (i < dotPoses.size) {
                transBasicTerminal(dotPoses[i], SyntaxNodeKind.DotToken)
            }
        }
        builder.buildNonTerminal(SyntaxNodeKind.FeatureId, ret.toArray())
    }

    private func transFeaturesSet(ftrSet: ParsedFeaturesSet): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(ftrSet.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let lCurlPos = ftrSet.lCurlPos
        let rCurlPos = ftrSet.rCurlPos
        let content = ftrSet.content
        let commaPoses = ftrSet.commaPoses
        transBasicTerminal(lCurlPos, SyntaxNodeKind.LCurlToken)
        for (i in 0..content.size) {
            if (let Some(item) <- content[i]) {
                addChild(ret, transFeatureId(item))
                curChildren = ret
            }
            if (i < commaPoses.size) {
                transBasicTerminal(commaPoses[i], SyntaxNodeKind.CommaToken)
            }
        }
        transBasicTerminal(rCurlPos, SyntaxNodeKind.RCurlToken)
        builder.buildNonTerminal(SyntaxNodeKind.FeaturesSet, ret.toArray())
    }

    private func transFeaturesDirective(ftr: ParsedFeaturesDirective): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(ftr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        curChildren = ret

        let annos = ftr.annotations
        if (annos.size != 0) {
            addChild(ret, transAnnotations(annos))
        } else {
            addWhitespaceAndMoveCursorToBegin(ftr.base)
        }
        transBasicTerminal(ftr.featuresPos, SyntaxNodeKind.FeaturesToken)
        if (let Some(ftrSet) <- ftr.featuresSet) {
            addChild(ret, transFeaturesSet(ftrSet))
        }
        builder.buildNonTerminal(SyntaxNodeKind.FeaturesDirective, ret.toArray())
    }

    private func getPackageIndentKind(s: String): SyntaxNodeKind {
        let isPkgIdent = s.contains(".") || s.contains("-") || s.contains(" ")
        if (isPkgIdent) {
            return SyntaxNodeKind.PackageIdentifierToken
        } else {
            return SyntaxNodeKind.IdentToken
        }
    }

    private func transPackagePrefixes(prefixPaths: Array<Option<String>>, prefixPoses: Array<ParsePosition>,
        prefixDotPoses: Array<ParsePosition>): ?SyntaxNodeImpl {
        if (prefixPaths.size != prefixPoses.size || prefixPaths.size != prefixDotPoses.size) {
            return None
        }
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        for (i in 0..prefixPaths.size) {
            addWhitespace(prefixPoses[i])
            curChildren = ret
            if (let Some(prefixPath) <- prefixPaths[i]) {
                ret.add(builder.buildValuedTerminal(getPackageIndentKind(prefixPath), prefixPath))
                moveCursorColumn(prefixPoses[i], prefixPath.size)
            }
            transBasicTerminal(prefixDotPoses[i], SyntaxNodeKind.DotToken)
        }
        builder.buildNonTerminal(SyntaxNodeKind.PackagePrefixes, ret.toArray())
    }

    private func transPackageSpec(pkg: ParsedPackageSpec): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(pkg.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = pkg.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(nodeBase) <- pkg.base) {
            let beginPos = nodeBase.begin
            if (!isSamePosition(pkg.macroPos, beginPos) && !isSamePosition(pkg.packagePos, beginPos)) {
                let kind = match (pkg.accessible) {
                    case 119 => SyntaxNodeKind.PublicToken
                    case 122 => SyntaxNodeKind.ProtectedToken
                    case _ => SyntaxNodeKind.InternalToken
                }
                addChild(ret, transModifier(beginPos, kind))
                resetGlobalVariables(ret, innerCmts)
            }
        }
        transBasicTerminal(pkg.macroPos, SyntaxNodeKind.MacroToken)
        transBasicTerminal(pkg.packagePos, SyntaxNodeKind.PackageToken)
        let prefixPaths = pkg.prefixPaths
        if (prefixPaths.size != 0) {
            addChild(ret, transPackagePrefixes(prefixPaths, pkg.prefixPoses, pkg.prefixDotPoses))
        }
        resetGlobalVariables(ret, innerCmts)
        addWhitespace(pkg.packageNamePos)
        let packageName = pkg.packageName
        ret.add(builder.buildValuedTerminal(getPackageIndentKind(packageName), packageName))
        moveCursorColumn(pkg.packageNamePos, packageName.size)

        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.PackageSpec, ret.toArray())
    }

    // Decls:
    private func transDecl(decl: ParsedDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        match (decl) {
            case v: ParsedPropDecl => transPropDecl(v, preChildren)
            case v: ParsedFuncParam => transFuncParam(v, preChildren)
            case v: ParsedVarDecl => transVarDecl(v, preChildren)
            case v: ParsedMainDecl => transMainDecl(v, preChildren)
            case v: ParsedFuncDecl => transFuncDecl(v, preChildren)
            case v: ParsedTypeAliasDecl => transTypeAlias(v, preChildren)
            case v: ParsedClassDecl => transClassDecl(v, preChildren)
            case v: ParsedStructDecl => transStructDecl(v, preChildren)
            case v: ParsedEnumDecl => transEnumDecl(v, preChildren)
            case v: ParsedExtendDecl => transExtendDecl(v, preChildren)
            case v: ParsedInterfaceDecl => transInterfaceDecl(v, preChildren)
            case v: ParsedPrimaryCtorDecl => transPrimaryCtorDecl(v,
                preChildren)
            case v: ParsedMacroDecl => transMacroDecl(v, preChildren)
            case v: ParsedVarWithPatternDecl => transVarWithPatternDecl(
                v, preChildren)
            case v: ParsedMacroExpandDecl => transMacroExpandDecl(v,
                preChildren)
            case _ => throw UnsupportedException("The current version does not support this node.")
        }
    }

    private func transAnnotation(annotation: ParsedAnnotation): ?SyntaxNodeImpl {
        /* frist node add space to parentNode,*/
        addWhitespaceAndMoveCursorToBegin(annotation.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = annotation.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(nb) <- annotation.base) {
            if (annotation.isCompileTimeVisible) {
                transBasicTerminal(nb.begin, SyntaxNodeKind.AtExclToken)
            } else {
                transBasicTerminal(nb.begin, SyntaxNodeKind.AtToken)
            }
        }
        transIdentifier(annotation.identPos, annotation.identifier)
        transBasicTerminal(annotation.leftSquarePos, SyntaxNodeKind.LSquareToken)
        for (p in annotation.args) {
            if (let Some(arg) <- p) {
                addWhitespaceAndMoveCursorToBegin(arg.base)
                addChild(ret, transFuncArg(arg))
                resetGlobalVariables(ret, innerCmts)
                transBasicTerminal(arg.commaPos, SyntaxNodeKind.CommaToken)
            }
        }
        if (let Some(cond) <- annotation.condExpr) {
            addWhitespaceAndMoveCursorToBegin(cond.base)
            let argRet = ArrayList<SyntaxNodeImpl>()
            curChildren = argRet
            transNoTerminalExpr(cond)
            resetGlobalVariables(ret, innerCmts)
            addChild(ret, builder.buildNonTerminal(SyntaxNodeKind.Argument, argRet.toArray()))
        }
        let attrs = annotation.attrs
        let attrCommasPos = annotation.attrCommasPos
        for (i in 0..attrs.size) {
            if (let Some(v) <- attrs[i]) {
                let curPos = v.pos
                addWhitespaceAndMoveCursor(curPos)
                let cur = match (getTokenKind(v.kind)) {
                    case TokenKind.IDENTIFIER =>
                        moveCursorString(curPos, v.value)
                        builder.buildNonTerminal(SyntaxNodeKind.RefExpr,
                            [builder.buildValuedTerminal(SyntaxNodeKind.IdentToken, v.value)])
                    case TokenKind.STRING_LITERAL => buildLineStringLiteral(nodeBase,
                        builder.buildValuedTerminal(SyntaxNodeKind.StringLiteralToken, v.value),
                        v.isSingleQuote, [])
                    case _ => builder.buildInvalidTerminal()
                }
                addChild(ret, builder.buildNonTerminal(SyntaxNodeKind.Argument, [cur]))
                if (i < attrCommasPos.size) {
                    transBasicTerminal(attrCommasPos[i], SyntaxNodeKind.CommaToken)
                }
            }
        }
        transBasicTerminal(annotation.rightSquarePos, SyntaxNodeKind.RSquareToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.Annotation, ret.toArray())
    }

    private func transAnnotations(annotations: Array<Option<ParsedAnnotation>>): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        for (annotation in annotations) {
            if (let Some(anno) <- annotation) {
                addChild(ret, transAnnotation(anno))
                curChildren = ret
            }
        }
        builder.buildNonTerminal(SyntaxNodeKind.AnnotationList, ret.toArray())
    }

    private func transModifier(begin: ParsePosition, kind: SyntaxNodeKind): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        transBasicTerminal(begin, kind)

        builder.buildNonTerminal(SyntaxNodeKind.Modifier, ret.toArray())
    }

    private func transModifier(modifier: ParsedModifier): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(modifier.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = modifier.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        let kind = getSyntaxImplKind(modifier.kind)
        addChild(ret, builder.buildBasicTerminal(kind))
        moveCursorToEnd(modifier.base)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.Modifier, ret.toArray())
    }

    private func transModifiers(modifiers: Array<Option<ParsedModifier>>, omitConst!: Bool = false): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        for (modifier in modifiers) {
            if (let Some(mod) <- modifier && (!omitConst || getSyntaxImplKind(mod.kind) != SyntaxNodeKind.ConstToken)) {
                if (!mod.localMode.isEmpty()) {
                    emitLocalMode(mod.localMode, ret)
                    continue
                }
                addChild(ret, transModifier(mod))
                curChildren = ret
            }
        }
        builder.buildNonTerminal(SyntaxNodeKind.ModifierList, ret.toArray())
    }

    private func transVarPattern4VarDecl(varDecl: ParsedVarDecl): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()
        if (let Some(db) <- varDecl.base) {
            addWhitespaceAndMoveCursor(db.identifierPos)
            curChildren = ret
            transIdentifier(db.identifierPos, db.identifier)
        }
        builder.buildNonTerminal(SyntaxNodeKind.VarBindingPattern, ret.toArray())
    }

    private func prepareVarDeclPrefix(base: Option<ParsedDeclBase>) {
        let ret = ArrayList<SyntaxNodeImpl>()

        let nodeBase = declNodeBase(base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(db) <- base) {
            // annotation
            let annos = db.annotations
            if (annos.size != 0) {
                addChild(ret, transAnnotations(db.annotations))
            } else {
                // The begin of variable declaration is not begin of annotations.
                addWhitespaceAndMoveCursorToBegin(db.base)
            }
            resetGlobalVariables(ret, innerCmts)

            // modifier
            let modifiers = db.modifiers
            if (modifiers.size != 0) {
                addChild(ret, transModifiers(modifiers, omitConst: true))
                resetGlobalVariables(ret, innerCmts)
            }
        }

        return (ret, innerCmts, trailCmts)
    }

    private func appendVarDeclInitializer(initializer: Option<ParsedExpr>, assignPos: ParsePosition) {
        if (let Some(initializerExpr) <- initializer) {
            transBasicTerminal(assignPos, SyntaxNodeKind.AssignToken)
            transNoTerminalExpr(initializerExpr)
        }
    }

    private func appendTrailingComments(ret: ArrayList<SyntaxNodeImpl>,
        innerCmts: Array<Option<ParsedCommentGroup>>, trailCmts: Array<Option<ParsedCommentGroup>>) {
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
    }

    private func transDeclIdentifierAndTypeParams(db: ParsedDeclBase, ret: ArrayList<SyntaxNodeImpl>,
        innerCmts: Array<Option<ParsedCommentGroup>>) {
        transIdentifier(db.identifierPos, db.identifier)

        if (let Some(generic) <- db.generic) {
            let typeParameters = generic.typeParameters
            if (typeParameters.size != 0) {
                addChild(ret, transTypeArguments(typeParameters, generic.leftAnglePos, generic.rightAnglePos))
            }
        }
        resetGlobalVariables(ret, innerCmts)
    }

    private func transDeclAnnotationsAndModifiers(db: ParsedDeclBase, ret: ArrayList<SyntaxNodeImpl>,
        innerCmts: Array<Option<ParsedCommentGroup>>) {
        let annos = db.annotations
        if (annos.size != 0) {
            addChild(ret, transAnnotations(annos))
        } else {
            addWhitespaceAndMoveCursorToBegin(db.base)
        }
        resetGlobalVariables(ret, innerCmts)

        let modifiers = db.modifiers
        if (modifiers.size != 0) {
            addChild(ret, transModifiers(modifiers))
            resetGlobalVariables(ret, innerCmts)
        }
    }

    private func finishFuncBodyBlockAndComments(body: Option<ParsedFuncBody>, ret: ArrayList<SyntaxNodeImpl>,
        innerCmts: Array<Option<ParsedCommentGroup>>, trailCmts: Array<Option<ParsedCommentGroup>>) {
        if (let Some(funcBody) <- body) {
            resetGlobalVariables(ret, innerCmts)
            if (let Some(block) <- funcBody.body) {
                addChild(ret, transBlock(block))
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
    }

    private func transBitAndSeparatedTypes(types: Array<Option<ParsedType>>, ret: ArrayList<SyntaxNodeImpl>,
        innerCmts: Array<Option<ParsedCommentGroup>>) {
        for (i in 0..types.size) {
            if (let Some(ty) <- types[i]) {
                transType(ty)
                resetGlobalVariables(ret, innerCmts)
                if (i < types.size - 1 && let Some(base) <- ty.base) {
                    transBasicTerminal(base.bitAndPos, SyntaxNodeKind.BitAndToken)
                }
            }
        }
        resetGlobalVariables(ret, innerCmts)
    }

    private func transVarDecl(varDecl: ParsedVarDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        let (ret, innerCmts, trailCmts) = prepareVarDeclPrefix(varDecl.base)

        if (let Some(db) <- varDecl.base) {
            if (!varDecl.emptyKeyword) {
                if (varDecl.isVar) {
                    transBasicTerminal(db.keywordPos, SyntaxNodeKind.VarToken)
                } else if (db.isConst) {
                    transBasicTerminal(db.keywordPos, SyntaxNodeKind.ConstToken)
                } else {
                    transBasicTerminal(db.keywordPos, SyntaxNodeKind.LetToken)
                }
            }
            addChild(ret, transVarPattern4VarDecl(varDecl))
            resetGlobalVariables(ret, innerCmts)
            if (let Some(ty) <- varDecl.typeNode) {
                transBasicTerminal(varDecl.colonPos, SyntaxNodeKind.ColonToken)
                transType(ty)
                curChildren = ret
            }
        }
        resetGlobalVariables(ret, innerCmts)
        appendVarDeclInitializer(varDecl.initializer, varDecl.assignPos)
        appendTrailingComments(ret, innerCmts, trailCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.VarDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transVarWithPatternDecl(varDecl: ParsedVarWithPatternDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        let (ret, innerCmts, trailCmts) = prepareVarDeclPrefix(varDecl.base)

        if (let Some(db) <- varDecl.base) {
            if (varDecl.isVar) {
                transBasicTerminal(db.keywordPos, SyntaxNodeKind.VarToken)
            } else if (db.isConst) {
                transBasicTerminal(db.keywordPos, SyntaxNodeKind.ConstToken)
            } else {
                transBasicTerminal(db.keywordPos, SyntaxNodeKind.LetToken)
            }
            if (let Some(pattern) <- varDecl.pattern) {
                addChild(ret, transPattern(pattern))
            }
            resetGlobalVariables(ret, innerCmts)
            if (let Some(ty) <- varDecl.typeNode) {
                transBasicTerminal(varDecl.colonPos, SyntaxNodeKind.ColonToken)
                transType(ty)
                resetGlobalVariables(ret, innerCmts)
            }
        }
        resetGlobalVariables(ret, innerCmts)
        appendVarDeclInitializer(varDecl.initializer, varDecl.assignPos)
        appendTrailingComments(ret, innerCmts, trailCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.VarDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transMainDecl(mainDecl: ParsedMainDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()

        let nodeBase = declNodeBase(mainDecl.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(db) <- mainDecl.base) {
            addWhitespaceAndMoveCursorToBegin(db.base)
            resetGlobalVariables(ret, innerCmts)
            transBasicTerminal(db.keywordPos, SyntaxNodeKind.MainToken)
        }
        if (let Some(body) <- mainDecl.funcBody) {
            // functionParameters
            if (let Some(paramList) <- body.paramList) {
                addChild(ret, transParamList(paramList))
                moveCursorToEnd(paramList.base)
            }
            resetGlobalVariables(ret, innerCmts)
            if (let Some(ty) <- body.retType) {
                transBasicTerminal(body.colonPos, SyntaxNodeKind.ColonToken)
                transType(ty)
                resetGlobalVariables(ret, innerCmts)
            }
            // block
            if (let Some(block) <- body.body) {
                addChild(ret, transBlock(block))
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.MainDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transTypeAlias(typeAlias: ParsedTypeAliasDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()

        let nodeBase = declNodeBase(typeAlias.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(db) <- typeAlias.base) {
            // annotation
            let annos = db.annotations
            if (annos.size != 0) {
                addChild(ret, transAnnotations(db.annotations))
            } else {
                // The begin of TypeAlias is not begin of annotations
                addWhitespaceAndMoveCursorToBegin(db.base)
            }
            resetGlobalVariables(ret, innerCmts)
            // modifier
            let modifiers = db.modifiers
            if (modifiers.size != 0) {
                if (!db.isConst || modifiers.size > 1) {
                    addChild(ret, transModifiers(modifiers))
                    resetGlobalVariables(ret, innerCmts)
                }
            }

            transBasicTerminal(db.keywordPos, SyntaxNodeKind.TypeToken)
            transDeclIdentifierAndTypeParams(db, ret, innerCmts)
        }

        transBasicTerminal(typeAlias.assignPos, SyntaxNodeKind.AssignToken)
        if (let Some(ty) <- typeAlias.typeNode) {
            transType(ty)
        }
        resetGlobalVariables(ret, innerCmts)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.TypeAlias, ret.toArray(), preChildren: preChildren)
    }

    private func transClassBody(nodeBase: ?ParsedNodeBase, decls: Array<Option<ParsedDecl>>,
        lcurlPos: ParsePosition, rcurlPos: ParsePosition): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        addWhitespaceAndMoveCursor(lcurlPos)
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(lcurlPos, SyntaxNodeKind.LCurlToken)

        for (decl in decls) {
            if (let Some(dl) <- decl) {
                addChild(ret, transDecl(dl))
                resetGlobalVariables(ret, innerCmts)
            }
        }
        innerComments = innerCmts
        transBasicTerminal(rcurlPos, SyntaxNodeKind.RCurlToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.Body, ret.toArray())
    }

    private func transClassBody(decls: Array<Option<ParsedDecl>>, lcurlPos: ParsePosition,
        rcurlPos: ParsePosition): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        // add prefix whitespace and move cursor
        addWhitespaceAndMoveCursor(lcurlPos)
        curChildren = ret
        transBasicTerminal(lcurlPos, SyntaxNodeKind.LCurlToken)

        for (decl in decls) {
            if (let Some(dl) <- decl) {
                addChild(ret, transDecl(dl))
                curChildren = ret
            }
        }
        transBasicTerminal(rcurlPos, SyntaxNodeKind.RCurlToken)
        builder.buildNonTerminal(SyntaxNodeKind.Body, ret.toArray())
    }

    private func transPrimaryCtorDecl(primaryCtorDecl: ParsedPrimaryCtorDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()

        let nodeBase = declNodeBase(primaryCtorDecl.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(db) <- primaryCtorDecl.base) {
            transDeclAnnotationsAndModifiers(db, ret, innerCmts)

            // identifier
            transIdentifier(db.identifierPos, db.identifier)
        }

        if (let Some(body) <- primaryCtorDecl.funcBody) {
            if (let Some(paramList) <- body.paramList) {
                addChild(ret, transParamList(paramList))
                moveCursorToEnd(paramList.base)
            }
        }
        finishFuncBodyBlockAndComments(primaryCtorDecl.funcBody, ret, innerCmts, trailCmts)
        builder.buildNonTerminal(SyntaxNodeKind.FuncDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transClassDecl(classDecl: ParsedClassDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()

        let nodeBase = declNodeBase(classDecl.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(db) <- classDecl.base) {
            // annotation
            if (db.annotations.size != 0) {
                addChild(ret, transAnnotations(db.annotations))
            } else {
                addWhitespaceAndMoveCursorToBegin(db.base)
            }
            resetGlobalVariables(ret, innerCmts)
            // modifier
            if (db.modifiers.size != 0) {
                addChild(ret, transModifiers(db.modifiers))
                resetGlobalVariables(ret, innerCmts)
            }
            // ClassToken
            transBasicTerminal(db.keywordPos, SyntaxNodeKind.ClassToken)

            // identifier
            transIdentifier(db.identifierPos, db.identifier)

            if (let Some(generic) <- db.generic && generic.typeParameters.size != 0) {
                addChild(ret,
                    transTypeArguments(generic.typeParameters, generic.leftAnglePos,
                        generic.rightAnglePos))
            }
            resetGlobalVariables(ret, innerCmts)
        }

        transBasicTerminal(classDecl.upperBoundPos, SyntaxNodeKind.UpperBoundToken)

        let superTypes = classDecl.superTypes
        transBitAndSeparatedTypes(superTypes, ret, innerCmts)

        if (let Some(db) <- classDecl.base && let Some(generic) <- db.generic &&
            generic.genericConstraints.size != 0) {
            addChild(ret, transGenericConstraints(generic.genericConstraints))
            resetGlobalVariables(ret, innerCmts)
        }

        if (let Some(body) <- classDecl.body) {
            addChild(ret, transClassBody(body.base, body.decls, body.leftCurlPos, body.rightCurlPos))
            resetGlobalVariables(ret, innerCmts)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ClassDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transStructDecl(structDecl: ParsedStructDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()

        let nodeBase = declNodeBase(structDecl.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(db) <- structDecl.base) {
            // annotation
            let annos = db.annotations
            if (annos.size != 0) {
                addChild(ret, transAnnotations(db.annotations))
            } else {
                addWhitespaceAndMoveCursorToBegin(db.base)
            }
            resetGlobalVariables(ret, innerCmts)
            // modifier
            if (db.modifiers.size != 0) {
                addChild(ret, transModifiers(db.modifiers))
                resetGlobalVariables(ret, innerCmts)
            }
            // func
            transBasicTerminal(db.keywordPos, SyntaxNodeKind.StructToken)

            // identifier
            transIdentifier(db.identifierPos, db.identifier)

            if (let Some(generic) <- db.generic && generic.typeParameters.size != 0) {
                addChild(ret,
                    transTypeArguments(generic.typeParameters, generic.leftAnglePos,
                        generic.rightAnglePos))
            }
            resetGlobalVariables(ret, innerCmts)
        }

        transBasicTerminal(structDecl.upperBoundPos, SyntaxNodeKind.UpperBoundToken)

        let superTypes = structDecl.superTypes
        transBitAndSeparatedTypes(superTypes, ret, innerCmts)

        if (let Some(db) <- structDecl.base && let Some(generic) <- db.generic &&
            generic.genericConstraints.size > 0) {
            addChild(ret, transGenericConstraints(generic.genericConstraints))
            resetGlobalVariables(ret, innerCmts)
        }

        if (let Some(body) <- structDecl.body) {
            addChild(ret, transClassBody(body.base, body.decls, body.leftCurlPos, body.rightCurlPos))
            resetGlobalVariables(ret, innerCmts)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.StructDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transInterfaceDecl(interfaceDecl: ParsedInterfaceDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()

        let nodeBase = declNodeBase(interfaceDecl.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(db) <- interfaceDecl.base) {
            transDeclAnnotationsAndModifiers(db, ret, innerCmts)
            // func
            transBasicTerminal(db.keywordPos, SyntaxNodeKind.InterfaceToken)
            transDeclIdentifierAndTypeParams(db, ret, innerCmts)
        }

        transBasicTerminal(interfaceDecl.upperBoundPos, SyntaxNodeKind.UpperBoundToken)

        let superTypes = interfaceDecl.superTypes
        for (i in 0..superTypes.size) {
            if (let Some(anno) <- superTypes[i]) {
                transType(anno)
                resetGlobalVariables(ret, innerCmts)
                if (let Some(base) <- anno.base) {
                    transBasicTerminal(base.bitAndPos, SyntaxNodeKind.BitAndToken)
                }
            }
        }

        if (let Some(db) <- interfaceDecl.base) {
            if (let Some(generic) <- db.generic) {
                let genericConstraints = generic.genericConstraints;
                if (genericConstraints.size != 0) {
                    addChild(ret, transGenericConstraints(genericConstraints))
                }
                resetGlobalVariables(ret, innerCmts)
            }
        }

        if (let Some(body) <- interfaceDecl.body) {
            let declList = body.decls
            addChild(ret, transClassBody(body.base, declList, body.leftCurlPos, body.rightCurlPos))
            resetGlobalVariables(ret, innerCmts)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.InterfaceDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transExtendDecl(extendDecl: ParsedExtendDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()

        let nodeBase = declNodeBase(extendDecl.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(db) <- extendDecl.base) {
            transDeclAnnotationsAndModifiers(db, ret, innerCmts)
            // extend
            transBasicTerminal(db.keywordPos, SyntaxNodeKind.ExtendToken)

            if (let Some(generic) <- db.generic) {
                let typeParameters = generic.typeParameters
                if (typeParameters.size != 0) {
                    addChild(ret,
                        transTypeArguments(typeParameters, generic.leftAnglePos, generic.rightAnglePos))
                }
            }
            resetGlobalVariables(ret, innerCmts)
        }

        if (let Some(extendType) <- extendDecl.extendedType) {
            transType(extendType)
            resetGlobalVariables(ret, innerCmts)
        }

        transBasicTerminal(extendDecl.upperBoundPos, SyntaxNodeKind.UpperBoundToken)

        let superTypes = extendDecl.interfaces
        for (i in 0..superTypes.size) {
            if (let Some(anno) <- superTypes[i]) {
                transType(anno)
                resetGlobalVariables(ret, innerCmts)
                if (let Some(base) <- anno.base) {
                    transBasicTerminal(base.bitAndPos, SyntaxNodeKind.BitAndToken)
                }
            }
        }

        if (let Some(db) <- extendDecl.base) {
            if (let Some(generic) <- db.generic) {
                let genericConstraints = generic.genericConstraints;
                if (genericConstraints.size != 0) {
                    addChild(ret, transGenericConstraints(genericConstraints))
                }
                resetGlobalVariables(ret, innerCmts)
            }
        }

        let memberDecls = extendDecl.members
        addChild(ret, transClassBody(memberDecls, extendDecl.leftCurlPos, extendDecl.rightCurlPos))
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ExtendDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transEnumBody(enumDecl: ParsedEnumDecl, decls: Array<Option<ParsedDecl>>,
        constructors: Array<Option<ParsedDecl>>, lcurlPos: ParsePosition, rcurlPos: ParsePosition): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        let innerCmts = innerComments
        // add prefix whitespace and move cursor
        addWhitespaceAndMoveCursor(lcurlPos)
        curChildren = ret
        transBasicTerminal(lcurlPos, SyntaxNodeKind.LCurlToken)

        let constructorSize = constructors.size
        let bitOrTokenSize = enumDecl.bitOrPosVec.size
        var bitFirstFlag = false
        if (bitOrTokenSize > constructorSize || (bitOrTokenSize == constructorSize && !enumDecl.hasEllipsis)) {
            bitFirstFlag = true
        }

        let cons = getElements<ParsedDecl>(constructors)
        for (i in 0..cons.size) {
            // | Enum | Enum2 | ...
            if (bitFirstFlag) {
                if (i < enumDecl.bitOrPosVec.size) {
                    transBasicTerminal(enumDecl.bitOrPosVec[i], SyntaxNodeKind.BitOrToken)
                }
                addChild(ret, transEnumConstructor(cons[i]))
                innerComments = innerCmts
                curChildren = ret
            } else {
                // Enum | Enum2 | Enum3 | ...
                addChild(ret, transEnumConstructor(cons[i]))
                innerComments = innerCmts
                curChildren = ret
                if (i < enumDecl.bitOrPosVec.size) {
                    transBasicTerminal(enumDecl.bitOrPosVec[i], SyntaxNodeKind.BitOrToken)
                }
            }
        }

        if (enumDecl.hasEllipsis) {
            if (bitFirstFlag) {
                transBasicTerminal(enumDecl.bitOrPosVec[bitOrTokenSize - 1], SyntaxNodeKind.BitOrToken)
            }
            transBasicTerminal(enumDecl.ellipsisPos, SyntaxNodeKind.EllipsisToken)
        }

        for (decl in decls) {
            if (let Some(dl) <- decl) {
                addChild(ret, transDecl(dl))
                innerComments = innerCmts
                curChildren = ret
            }
        }

        transBasicTerminal(rcurlPos, SyntaxNodeKind.RCurlToken)
        builder.buildNonTerminal(SyntaxNodeKind.Body, ret.toArray())
    }

    private func transEnumDecl(enumDecl: ParsedEnumDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()

        let nodeBase = declNodeBase(enumDecl.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(db) <- enumDecl.base) {
            transDeclAnnotationsAndModifiers(db, ret, innerCmts)
            // func
            transBasicTerminal(db.keywordPos, SyntaxNodeKind.EnumToken)
            transDeclIdentifierAndTypeParams(db, ret, innerCmts)
        }

        transBasicTerminal(enumDecl.upperBoundPos, SyntaxNodeKind.UpperBoundToken)

        let superTypes = enumDecl.superInterfaceTypes
        for (i in 0..superTypes.size) {
            if (let Some(anno) <- superTypes[i]) {
                transType(anno)
                resetGlobalVariables(ret, innerCmts)
                if (let Some(base) <- anno.base) {
                    transBasicTerminal(base.bitAndPos, SyntaxNodeKind.BitAndToken)
                }
            }
        }

        if (let Some(db) <- enumDecl.base) {
            if (let Some(generic) <- db.generic) {
                let genericConstraints = generic.genericConstraints;
                if (genericConstraints.size != 0) {
                    addChild(ret, transGenericConstraints(genericConstraints))
                }
                resetGlobalVariables(ret, innerCmts)
            }
        }

        var memberDecls = enumDecl.members
        var constructors = enumDecl.constructors
        addChild(ret,
            transEnumBody(enumDecl, memberDecls, constructors, enumDecl.leftCurlPos, enumDecl.rightCurlPos))
        resetGlobalVariables(ret, innerCmts)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.EnumDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transEnumConstructor(enumConstructor: ParsedDecl): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)

        let nodeBase = declNodeBase(enumConstructor.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts
        let astKind: String = nodeBase.getOrThrow().astKind
        if (astKind == "macro_expand_decl" && let Some(expansion) <- (enumConstructor as ParsedMacroExpandDecl)) {
            return transMacroExpandDecl(expansion, Array<SyntaxNodeImpl>(),
                isEnumConstructor: true)
        }
        if (let Some(db) <- enumConstructor.base) {
            transDeclAnnotationsAndModifiers(db, ret, innerCmts)

            // identifier
            transIdentifier(db.identifierPos, db.identifier)
        }

        if (let Some(funcDecl) <- (enumConstructor as ParsedFuncDecl) && let Some(body) <- funcDecl.funcBody && let Some(paramList) <- body
            .paramList) {
            let bodyBase = body.base
            // EnumConstructor body has no innerComments
            let (leadBodyCmts, _, trailBodyCmts) = getCommentGroups(bodyBase)
            addLeadingComments(bodyBase, ret, leadBodyCmts)

            let paramBase = paramList.base
            // EnumConstructor paramList has no innerComments
            let (leadParamListCmts, _, trailParamListCmts) = getCommentGroups(paramBase)
            addLeadingComments(paramBase, ret, leadParamListCmts)
            transBasicTerminal(paramList.leftParenPos, SyntaxNodeKind.LParenToken)

            let params = paramList.params
            for (param in getElements<ParsedFuncParam>(params)) {
                let paramNodeBase = param.nodeBase
                let (leadParamCmts, _, trailParamCmts) = getCommentGroups(paramNodeBase)
                trailComments = trailParamCmts
                // save leadingComments to temp ret, add to typeAnnotation node later
                addLeadingComments(paramNodeBase, leadCommentNodes, leadParamCmts)
                resetGlobalVariables(ret, innerCmts)
                // type
                if (let Some(vb) <- param.baseVar && let Some(ty) <- vb.typeNode) {
                    transType(ty)
                    resetGlobalVariables(ret, innerCmts)
                }
                resetGlobalVariables(ret, innerCmts)
                transBasicTerminal(param.commaPos, SyntaxNodeKind.CommaToken)
            }
            transBasicTerminal(paramList.rightParenPos, SyntaxNodeKind.RParenToken)
            if (trailParamListCmts.size > 0) {
                addChild(ret, transCommentGroupList(trailParamListCmts))
                resetGlobalVariables(ret, innerCmts)
            }
            if (trailBodyCmts.size > 0) {
                addChild(ret, transCommentGroupList(trailBodyCmts))
                resetGlobalVariables(ret, innerCmts)
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.EnumConstructor, ret.toArray())
    }

    private func transPropDecl(propDecl: ParsedPropDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()

        let variable = propDecl.baseVar ?? throw NoneValueException()
        let nodeBase = declNodeBase(variable.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(varDecl) <- propDecl.baseVar && let Some(db) <- varDecl.base) {
            transDeclAnnotationsAndModifiers(db, ret, innerCmts)
            // prop
            transBasicTerminal(db.keywordPos, SyntaxNodeKind.PropToken)
            // identifier
            transIdentifier(db.identifierPos, db.identifier)
            transBasicTerminal(propDecl.colonPos, SyntaxNodeKind.ColonToken)

            if (let Some(ty) <- varDecl.typeNode) {
                transType(ty)
                resetGlobalVariables(ret, innerCmts)
            }
            transBasicTerminal(propDecl.leftCurlPos, SyntaxNodeKind.LCurlToken)

            var getters = propDecl.getters
            if (getters.size != 0) {
                if (let Some(getter) <- getters[0]) {
                    addChild(ret, transFuncDecl(getter))
                    resetGlobalVariables(ret, innerCmts)
                }
            }
            var setters = propDecl.setters
            if (setters.size != 0) {
                if (let Some(setter) <- setters[0]) {
                    addChild(ret, transFuncDecl(setter))
                    resetGlobalVariables(ret, innerCmts)
                }
            }
            transBasicTerminal(propDecl.rightCurlPos, SyntaxNodeKind.RCurlToken)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.PropDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transMacroDecl(macroDecl: ParsedMacroDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()

        let nodeBase = declNodeBase(macroDecl.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(db) <- macroDecl.base) {
            transDeclAnnotationsAndModifiers(db, ret, innerCmts)
            transBasicTerminal(db.keywordPos, SyntaxNodeKind.MacroToken)
            // identifier
            transIdentifier(db.identifierPos, db.identifier)
        }

        if (let Some(body) <- macroDecl.funcBody) {
            if (let Some(paramList) <- body.paramList) {
                addChild(ret, transParamList(paramList))
                moveCursorToEnd(paramList.base)
            }
            resetGlobalVariables(ret, innerCmts)

            if (let Some(ty) <- body.retType && isValidPosition(body.colonPos)) {
                // :
                transBasicTerminal(body.colonPos, SyntaxNodeKind.ColonToken)
                // type
                transType(ty)
            }
        }
        finishFuncBodyBlockAndComments(macroDecl.funcBody, ret, innerCmts, trailCmts)
        builder.buildNonTerminal(SyntaxNodeKind.MacroDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transTokenList(tokenArray: Array<Option<ParsedToken>>): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret
        for (tk in tokenArray) {
            if (let Some(v) <- tk) {
                transTokenTerminal(v.pos, getTokenKind(v.kind), v.value, needNewLine: true,
                    delimiterNum: v.delimiterNum, isSingleQuote: v.isSingleQuote, hasEscape: v.hasEscape)
            }
        }
        builder.buildNonTerminal(SyntaxNodeKind.TokenList, ret.toArray())
    }

    private func transSymbolRef4Invocation(invocation: ParsedMacroInvocation): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret
        transIdentifier(invocation.identifierPos, invocation.fullName)

        builder.buildNonTerminal(SyntaxNodeKind.RefExpr, ret.toArray())
    }

    private func transMacroInvocationCalleeAttrsAndParenArgs(invocation: ParsedMacroInvocation,
        ret: ArrayList<SyntaxNodeImpl>, innerCmts: Array<Option<ParsedCommentGroup>>): Bool {
        addChild(ret, transSymbolRef4Invocation(invocation))
        resetGlobalVariables(ret, innerCmts)

        transBasicTerminal(invocation.leftSquarePos, SyntaxNodeKind.LSquareToken)

        addChild(ret, transTokenList(invocation.attrs))
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(invocation.rightSquarePos, SyntaxNodeKind.RSquareToken)

        if (invocation.hasParenthesis) {
            transBasicTerminal(invocation.leftParenPos, SyntaxNodeKind.LParenToken)

            addChild(ret, transTokenList(invocation.args))
            resetGlobalVariables(ret, innerCmts)

            transBasicTerminal(invocation.rightParenPos, SyntaxNodeKind.RParenToken)
            return true
        }
        return false
    }

    private func createArgumentTokens(invocation: ParsedMacroInvocation) {
        var argTokens = Tokens()
        var position = invocation.atPos
        let atExcl = Token(TokenKind.AT_EXCL).addPosition(position.fileId, position.line, position.column)
        argTokens.append(atExcl)

        position = invocation.identifierPos
        let identifier = Token(TokenKind.IDENTIFIER, invocation.identifier).addPosition(position.fileId,
            position.line, position.column)
        argTokens.append(identifier)

        position = invocation.leftSquarePos
        let lSquare = Token(TokenKind.LSQUARE).addPosition(position.fileId, position.line, position.column)
        argTokens.append(lSquare)

        for (tk in invocation.attrs) {
            if (let Some(v) <- tk) {
                position = v.pos
                argTokens.append(
                    Token(getTokenKind(v.kind), v.value).addPosition(position.fileId, position.line,
                        position.column))
            }
        }

        position = invocation.rightSquarePos
        let rSquare = Token(TokenKind.RSQUARE).addPosition(position.fileId, position.line, position.column)
        argTokens.append(rSquare)
        return argTokens
    }

    func createCustomAnnotation(invocation: ParsedMacroInvocation): ?ParsedAnnotation {
        let argTokens = createArgumentTokens(invocation)
        let sink = DiagnosticSink()
        let parser = SourceParser.ofTokens(argTokens, false, sink)
        let annotation = parser.parseAnnotationArguments()
        if (sink.hasError || !parser.atEnd()) {
            throw IllegalArgumentException("Failed to parse custom annotation arguments.")
        }
        return annotation
    }

    private func transDeclWithAtExclAnnotation(annos: Array<Option<ParsedAnnotation>>,
        invocation: ParsedMacroInvocation, leadCmts: Array<Option<ParsedCommentGroup>>,
        trailCmts: Array<Option<ParsedCommentGroup>>, isEnumConstructor!: Bool = false): ?SyntaxNodeImpl {
        // BNF: (former annos)? atExcel decl
        let tmpInnerComments = innerComments
        // transAnnotationList
        var formerAnnos = transAnnotations(annos)
        innerComments = tmpInnerComments
        if (let Some(former) <- formerAnnos && let Some(formerAnno) <- (former as NonTerminal) && let Some(v) <- createCustomAnnotation(
            invocation)) {
            // transAtExcl and add to AnnotationList
            let ret = ArrayList<SyntaxNodeImpl>(formerAnno.children)
            if (ret.size > 0) {
                curChildren = ret
            }
            addChild(ret, transAnnotation(v))
            innerComments = tmpInnerComments
            formerAnnos = builder.buildNonTerminal(SyntaxNodeKind.AnnotationList, ret.toArray())
        }

        // store space and newLine before decl
        var retBefore = ArrayList<SyntaxNodeImpl>()
        curChildren = retBefore
        // transDecl
        // merge formerAnnos and atExcel and into decl
        let decl = invocation.decl ?? return None
        let declNodeImpl = if (isEnumConstructor) { transEnumConstructor(decl) } else { transDecl(decl) }
        if (let Some(dl) <- declNodeImpl && let Some(nt) <- (dl as NonTerminal) && nt.children.size != 0) {
            var ret = ArrayList<SyntaxNodeImpl>(nt.children)
            if (let Some(annos) <- formerAnnos && let Some(formers) <- (annos as NonTerminal)) {
                if (ret[0].kind == SyntaxNodeKind.AnnotationList && let Some(annoList) <- (ret[0] as NonTerminal)) {
                    let firstChildRet = ArrayList<SyntaxNodeImpl>(annoList.children)
                    // already have a annoList, merge formerAnnotations init annoList
                    // add space and newLine first
                    firstChildRet.add(all: retBefore, at: 0)
                    // add new annoList
                    firstChildRet.add(all: formers.children, at: 0)
                    ret[0] = builder.buildNonTerminal(SyntaxNodeKind.AnnotationList, firstChildRet.toArray())
                } else {
                    // not have a annoList, add formerAnnos to decl
                    // add space and newLine first
                    ret.add(all: retBefore, at: 0)
                    // add new annoList
                    ret.add(annos, at: 0)
                }
            }
            if (leadCmts.size > 0) {
                // add space and newLine first
                ret.add(all: retBefore, at: 0)
                // add new annoList
                ret.add(transCommentGroupList(leadCmts).getOrThrow(), at: 0)
            }
            moveCursorToEnd(declNodeBase(decl.base))
            if (trailCmts.size > 0) {
                addChild(ret, transCommentGroupList(trailCmts))
            }
            return builder.buildNonTerminal(nt.kind, ret.toArray())
        }
        return None
    }

    private func transMacroExpandDecl(macroExpandDecl: ParsedMacroExpandDecl, preChildren: Array<SyntaxNodeImpl>,
        isEnumConstructor!: Bool = false): ?SyntaxNodeImpl {
        let nodeBase = declNodeBase(macroExpandDecl.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        innerComments = innerCmts

        // if AtExcl, trans macro  to annotation
        if (let Some(db) <- macroExpandDecl.base && let Some(invocation) <- macroExpandDecl.invocation &&
            invocation.isCompileTimeVisible) {
            return transDeclWithAtExclAnnotation(db.annotations, invocation, leadCmts, trailCmts,
                isEnumConstructor: isEnumConstructor)
        }

        var ret = ArrayList<SyntaxNodeImpl>()

        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(db) <- macroExpandDecl.base) {
            transDeclAnnotationsAndModifiers(db, ret, innerCmts)
        }

        if (let Some(invocation) <- macroExpandDecl.invocation) {
            transBasicTerminal(invocation.atPos, SyntaxNodeKind.AtToken)

            let hasParenthesizedArgs = transMacroInvocationCalleeAttrsAndParenArgs(invocation, ret, innerCmts)
            if (!hasParenthesizedArgs) {
                if (let Some(dl) <- invocation.decl) {
                    if (isEnumConstructor) {
                        addChild(ret, transEnumConstructor(dl))
                    } else {
                        addChild(ret, transDecl(dl))
                    }
                    resetGlobalVariables(ret, innerCmts)
                }
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.MacroExpandDecl, ret.toArray(), preChildren: preChildren)
    }

    private func transMacroExpandParam(macroExpandParam: ParsedMacroExpandParam): ?SyntaxNodeImpl {
        let nodeBase = macroExpandParam.baseParam.getOrThrow().nodeBase
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        innerComments = innerCmts

        // if AtExcl, trans macro  to annotation
        if (let Some(funcParam) <- macroExpandParam.baseParam && let Some(varDecl) <- funcParam.baseVar && let Some(db) <- varDecl
            .base && let Some(invocation) <- macroExpandParam.invocation &&
            invocation.isCompileTimeVisible) {
            return transDeclWithAtExclAnnotation(db.annotations, invocation, leadCmts, trailCmts)
        }

        var ret = ArrayList<SyntaxNodeImpl>()

        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(funcParam) <- macroExpandParam.baseParam && let Some(varDecl) <- funcParam.baseVar && let Some(db) <- varDecl
            .base) {
            transDeclAnnotationsAndModifiers(db, ret, innerCmts)
        }

        if (let Some(invocation) <- macroExpandParam.invocation) {
            transBasicTerminal(invocation.atPos, SyntaxNodeKind.AtToken)
            resetGlobalVariables(ret, innerCmts)

            let hasParenthesizedArgs = transMacroInvocationCalleeAttrsAndParenArgs(invocation, ret, innerCmts)
            if (!hasParenthesizedArgs) {
                if (let Some(decl) <- invocation.decl && let Some(param) <- (decl as ParsedFuncParam)) {
                    addChild(ret, transFuncParam(param))
                    resetGlobalVariables(ret, innerCmts)
                }
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.MacroExpandParam, ret.toArray())
    }

    private func transMacroExpandExpr(macroExpandExpr: ParsedMacroExpandExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(macroExpandExpr.base)
        var ret = ArrayList<SyntaxNodeImpl>()
        curChildren = ret

        let nodeBase = macroExpandExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(invocation) <- macroExpandExpr.invocation) {
            transBasicTerminal(invocation.atPos, SyntaxNodeKind.AtToken)
            resetGlobalVariables(ret, innerCmts)

            let hasParenthesizedArgs = transMacroInvocationCalleeAttrsAndParenArgs(invocation, ret, innerCmts)
            if (!hasParenthesizedArgs) {
                if (let Some(dl) <- invocation.decl) {
                    addChild(ret, transDecl(dl))
                    resetGlobalVariables(ret, innerCmts)
                }
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.MacroExpandExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transGenericConstraint(constraint: ParsedGenericConstraint): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)

        let nodeBase = constraint.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(ty) <- constraint.typeNode) {
            if (let Some(tyBase) <- ty.base) {
                addWhitespaceAndMoveCursorToBegin(tyBase.base)
                resetGlobalVariables(ret, innerCmts)
                addChild(ret, transRefType(ty))
                moveCursorToEnd(tyBase.base)
            }
        }
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(constraint.operatorPos, SyntaxNodeKind.UpperBoundToken)
        let upperBounds = constraint.upperBound
        let bitAndPos = constraint.bitAndPosVec
        if (upperBounds.size != bitAndPos.size + 1) {
            return None
        }
        for (i in 0..upperBounds.size) {
            if (let Some(upperBound) <- upperBounds[i]) {
                transType(upperBound)
                resetGlobalVariables(ret, innerCmts)
                if (i < bitAndPos.size) {
                    transBasicTerminal(bitAndPos[i], SyntaxNodeKind.BitAndToken)
                }
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.GenericConstraint, ret.toArray())
    }

    private func transGenericConstraints(genericConstraints: Array<Option<ParsedGenericConstraint>>): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        var whereFlag = true
        for (genericConstraint in genericConstraints) {
            if (let Some(constraint) <- genericConstraint) {
                addWhitespaceAndMoveCursorToBegin(constraint.base)
                if (whereFlag) {
                    curChildren = ret
                    ret.add(builder.buildBasicTerminal(SyntaxNodeKind.WhereToken))
                    moveCursorColumn(constraint.wherePos, SyntaxNodeKind.WhereToken.toString().size)
                    whereFlag = false
                }
                addChild(ret, transGenericConstraint(constraint))
                curChildren = ret
                transBasicTerminal(constraint.commaPos, SyntaxNodeKind.CommaToken)
            }
        }
        builder.buildNonTerminal(SyntaxNodeKind.GenericConstraints, ret.toArray())
    }

    private func transGenericParam(param: ParsedGenericParamDecl): ?SyntaxNodeImpl {
        let nodeBase = declNodeBase(param.base)
        addWhitespaceAndMoveCursorToBegin(nodeBase)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(db) <- param.base) {
            transIdentifier(db.identifierPos, db.identifier)
        }
        resetGlobalVariables(ret, innerCmts)

        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.GenericParam, ret.toArray())
    }

    private func transTypeArguments(typeParameters: Array<Option<ParsedGenericParamDecl>>,
        ltPos: ParsePosition, gtPos: ParsePosition): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)

        addWhitespace(ltPos)
        curChildren = ret

        transBasicTerminal(ltPos, SyntaxNodeKind.LtToken)
        for (typeParameter in typeParameters) {
            if (let Some(genericTy) <- typeParameter) {
                addChild(ret, transGenericParam(genericTy))
                curChildren = ret

                transBasicTerminal(genericTy.commaPos, SyntaxNodeKind.CommaToken)
            }
        }
        transBasicTerminal(gtPos, SyntaxNodeKind.GtToken)
        builder.buildNonTerminal(SyntaxNodeKind.TypeArguments, ret.toArray())
    }

    private func transTypeArguments(typeParameters: Array<Option<ParsedType>>, ltPos: ParsePosition,
        gtPos: ParsePosition): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        addWhitespace(ltPos)
        curChildren = ret
        transBasicTerminal(ltPos, SyntaxNodeKind.LtToken)
        for (typeParameter in typeParameters) {
            if (let Some(ty) <- typeParameter) {
                transType(ty)
                curChildren = ret
                if (let Some(tb) <- ty.base) {
                    transBasicTerminal(tb.commaPos, SyntaxNodeKind.CommaToken)
                }
            }
        }
        transBasicTerminal(gtPos, SyntaxNodeKind.GtToken)
        builder.buildNonTerminal(SyntaxNodeKind.TypeArguments, ret.toArray())
    }

    private func findStatic(modifiers: Array<Option<ParsedModifier>>): Bool {
        for (modifier in modifiers) {
            if (let Some(mod) <- modifier) {
                if (mod.kind == 118) { //find static
                    return true
                }
            }
        }
        return false
    }

    // Check whether an annotation belongs to the text of this declaration itself.
    // For members of a `foreign {}` block, the compiler propagates the block-level annotations
    // and the FOREIGN modifier to every member. The cloned annotations keep the begin position
    // of the block-level annotation (above the block), so such an annotation begins before the
    // member's FOREIGN modifier and its text is not part of this declaration: it must not be
    // expanded, otherwise the cursor would jump backwards and all following positions would drift.
    // A standalone `foreign func` also carries a FOREIGN modifier, but there the declaration's
    // own begin equals the FOREIGN modifier's begin (it IS the foreign keyword), and the annotation
    // is really part of its text and must be kept. The same holds for the member's own annotations
    // (e.g. `@Deprecated` written directly on a member), which always begin after the FOREIGN
    // modifier since modifiers precede any annotation of the declaration itself.
    private func isAnnotationInDeclText(db: ParsedDeclBase, anno: ParsedAnnotation): Bool {
        let modifiers = db.modifiers
        var hasForeign = false
        var foreignBegin = ParsePosition()
        for (m in modifiers) {
            if (let Some(mod) <- m) {
                if (getSyntaxImplKind(mod.kind) == SyntaxNodeKind.ForeignToken) {
                    hasForeign = true
                    if (let Some(mb) <- mod.base) {
                        foreignBegin = mb.begin
                    }
                    break
                }
            }
        }
        if (!hasForeign) {
            return true
        }
        // A member of a `foreign {}` block has its begin set to (or after) its own first
        // token, which always comes after the propagated FOREIGN modifier's position.
        // A standalone `foreign` declaration begins exactly at its FOREIGN modifier.
        let declBegin = if (let Some(dbBase) <- db.base) {
            dbBase.begin
        } else {
            return true
        }
        let modBeforeDecl = foreignBegin.line < declBegin.line ||
            (foreignBegin.line == declBegin.line && foreignBegin.column < declBegin.column)
        if (!modBeforeDecl) {
            return true
        }
        let annoBeginPos = if (let Some(ab) <- anno.base) {
            ab.begin
        } else {
            return true
        }
        // The propagated block-level annotation starts before the FOREIGN modifier,
        // so it cannot be part of this member's text.
        return !(annoBeginPos.line < foreignBegin.line ||
            (annoBeginPos.line == foreignBegin.line && annoBeginPos.column < foreignBegin.column))
    }

    func transFuncHeader(funcDecl: ParsedFuncDecl, ret: ArrayList<SyntaxNodeImpl>, nodeKind: SyntaxNodeKind,
        innerCmts: Array<Option<ParsedCommentGroup>>) {
        var identifier = ""
        var modifiers = Array<Option<ParsedModifier>>()
        var kind = nodeKind

        if (let Some(db) <- funcDecl.base) {
            modifiers = db.modifiers
            identifier = db.identifier
            if (funcDecl.isGetter || funcDecl.isSetter) {
                kind = SyntaxNodeKind.PropGetterOrSetter
            } else if (identifier == "init" && findStatic(modifiers)) {
                kind = SyntaxNodeKind.StaticInit
            }
            // annotation
            // Filter out the propagated block-level annotations of `foreign {}` block members
            // one by one, so that the member's own annotations (which may follow the cloned
            // ones) are still expanded.
            let annos = db.annotations
            var annosInText = ArrayList<Option<ParsedAnnotation>>()
            for (a in annos) {
                if (let Some(anno) <- a) {
                    if (isAnnotationInDeclText(db, anno)) {
                        annosInText.add(a)
                    }
                }
            }
            if (annosInText.size != 0) {
                addChild(ret, transAnnotations(annosInText.toArray()))
            } else {
                // The begin of FuncDecl is not begin of annotations
                addWhitespaceAndMoveCursorToBegin(db.base)
            }
            resetGlobalVariables(ret, innerCmts)
            // modifier
            if (modifiers.size != 0) {
                addChild(ret, transModifiers(modifiers))
                resetGlobalVariables(ret, innerCmts)
            }
            if (funcDecl.isGetter) {
                transBasicTerminal(db.keywordPos, SyntaxNodeKind.GetToken)
            } else if (funcDecl.isSetter) {
                transBasicTerminal(db.keywordPos, SyntaxNodeKind.SetToken)
            } else {
                if (identifier == "init") {
                    transBasicTerminal(db.identifierPos, SyntaxNodeKind.InitToken)
                } else if (identifier == "~init") {
                    // IdentifierPos ---- ~,  KeywordPos ---- init
                    transBasicTerminal(db.identifierPos, SyntaxNodeKind.BitNotToken)
                    transBasicTerminal(db.keywordPos, SyntaxNodeKind.InitToken)
                } else {
                    // func
                    transBasicTerminal(db.keywordPos, SyntaxNodeKind.FuncToken)
                    // identifier
                    transIdentifier(db.identifierPos, db.identifier)
                }
            }
        }
        return (ret, kind, identifier, modifiers)
    }

    func transFuncBody(funcDecl: ParsedFuncDecl, nodes: ArrayList<SyntaxNodeImpl>,
        innerCmts: Array<Option<ParsedCommentGroup>>, identifier: String,
        modifiers: Array<Option<ParsedModifier>>) {
        var ret: ArrayList<SyntaxNodeImpl> = nodes
        if (let Some(body) <- funcDecl.funcBody) {
            if (let Some(generic) <- body.generic) {
                let typeParameters = generic.typeParameters
                if (typeParameters.size != 0) {
                    addChild(ret,
                        transTypeArguments(typeParameters, generic.leftAnglePos, generic.rightAnglePos))
                }
            }
            resetGlobalVariables(ret, innerCmts)

            if (funcDecl.isSetter && let Some(paramList) <- body.paramList) {
                transBasicTerminal(paramList.leftParenPos, SyntaxNodeKind.LParenToken)
                let params = paramList.params
                if (params.size > 0 && let Some(param) <- params[0] && let Some(vb) <- param.baseVar && let Some(db) <- vb
                    .base) {
                    let paramNodeBase = param.nodeBase
                    // Setter has no innerComments
                    let (leadParamListCmts, _, trailParamListCmts) = getCommentGroups(paramNodeBase)
                    addLeadingComments(paramNodeBase, ret, leadParamListCmts)
                    transIdentifier(db.identifierPos, db.identifier)

                    addChild(ret, transCommentGroupList(trailParamListCmts))
                    resetGlobalVariables(ret, innerCmts)
                }
                transBasicTerminal(paramList.rightParenPos, SyntaxNodeKind.RParenToken)
            } else if (funcDecl.isGetter || (identifier == "init" && findStatic(modifiers))) {
                if (let Some(paramList) <- body.paramList) {
                    let paramListBase = paramList.base
                    // Getter or Init has no leadingComments and trailingComments
                    let (_, innerParamListCmts, _) = getCommentGroups(paramListBase)
                    innerComments = innerParamListCmts
                    transBasicTerminal(paramList.leftParenPos, SyntaxNodeKind.LParenToken)
                    transBasicTerminal(paramList.rightParenPos, SyntaxNodeKind.RParenToken)
                    innerComments = innerCmts
                }
            } else if (let Some(paramList) <- body.paramList) {
                addChild(ret, transParamList(paramList))
                moveCursorToEnd(paramList.base)
            }
            resetGlobalVariables(ret, innerCmts)
            if (let Some(ty) <- body.retType) {
                // :
                transBasicTerminal(body.colonPos, SyntaxNodeKind.ColonToken)
                // type
                transType(ty)
                resetGlobalVariables(ret, innerCmts)
            }
            if (let Some(generic) <- body.generic) {
                let genericConstraints = generic.genericConstraints;
                if (genericConstraints.size != 0) {
                    addChild(ret, transGenericConstraints(genericConstraints))
                }
                resetGlobalVariables(ret, innerCmts)
            }
            // block
            if (let Some(block) <- body.body) {
                addChild(ret, transBlock(block))
            }
        }
        return ret
    }

    private func transFuncDecl(funcDecl: ParsedFuncDecl, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var ret = ArrayList<SyntaxNodeImpl>()
        var kind = SyntaxNodeKind.FuncDecl
        var identifier = ""
        var modifiers = Array<Option<ParsedModifier>>()

        let nodeBase = declNodeBase(funcDecl.base)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        (ret, kind, identifier, modifiers) = transFuncHeader(funcDecl, ret, kind, innerCmts)

        ret = transFuncBody(funcDecl, ret, innerCmts, identifier, modifiers)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(kind, ret.toArray(), preChildren: preChildren)
    }

    // functionParameters
    // MacroExpandParam CommaToken manually added
    private func transParamList(paramList: ParsedFuncParamList, isLambda!: Bool = false): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(paramList.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = paramList.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(paramList.leftParenPos, SyntaxNodeKind.LParenToken)
        let params = getElements<ParsedFuncParam>(paramList.params)
        for (i in 0..params.size) {
            let param = params[i]
            addWhitespaceAndMoveCursorToBegin(param.nodeBase)
            if (let Some(macroExpandParam) <- param.macroExpandParam) {
                addChild(ret, transMacroExpandParam(macroExpandParam))
                resetGlobalVariables(ret, innerCmts)
                if (i < params.size - 1) {
                    addChild(ret, builder.buildBasicTerminal(SyntaxNodeKind.CommaToken))
                }
                moveCursorColumn(col: Int32(SyntaxNodeKind.CommaToken.toString().size))
            } else if (isLambda) {
                addChild(ret, transLambdaParam(param))
                resetGlobalVariables(ret, innerCmts)
                if (isValidPosition(param.commaPos)) {
                    transBasicTerminal(param.commaPos, SyntaxNodeKind.CommaToken)
                }
            } else {
                addChild(ret, transFuncParam(param))
                resetGlobalVariables(ret, innerCmts)
                transBasicTerminal(param.commaPos, SyntaxNodeKind.CommaToken)
            }
        }
        transBasicTerminal(paramList.rightParenPos, SyntaxNodeKind.RParenToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ParameterList, ret.toArray())
    }

    private func transLambdaParam(param: ParsedFuncParam): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)

        let nodeBase = param.nodeBase
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(vb) <- param.baseVar) {
            resetGlobalVariables(ret, innerCmts)
            if (let Some(db) <- vb.base) {
                // The begin of FuncDecl is not begin of annotations
                addWhitespaceAndMoveCursorToBegin(db.base)
                resetGlobalVariables(ret, innerCmts)
                transIdentifier(db.identifierPos, db.identifier)
            }
            if (isValidPosition(param.colonPos)) {
                transBasicTerminal(param.colonPos, SyntaxNodeKind.ColonToken)
            }
            if (let Some(ty) <- vb.typeNode) {
                transType(ty)
                resetGlobalVariables(ret, innerCmts)
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.LambdaParam, ret.toArray())
    }

    private func transFuncParam(param: ParsedFuncParam, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)

        let nodeBase = param.nodeBase
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts, isDecl: true)
        innerComments = innerCmts

        if (let Some(vb) <- param.baseVar) {
            if (let Some(db) <- vb.base) {
                transDeclAnnotationsAndModifiers(db, ret, innerCmts)
                if (param.hasLetOrVar && vb.isVar) {
                    transBasicTerminal(db.keywordPos, SyntaxNodeKind.VarToken)
                } else if (param.hasLetOrVar) {
                    transBasicTerminal(db.keywordPos, SyntaxNodeKind.LetToken)
                }
                transIdentifier(db.identifierPos, db.identifier)
            }
            transBasicTerminal(param.notMarkPos, SyntaxNodeKind.NotToken)

            transBasicTerminal(param.colonPos, SyntaxNodeKind.ColonToken)

            // type
            if (let Some(ty) <- vb.typeNode) {
                transType(ty)
                resetGlobalVariables(ret, innerCmts)
            }
            resetGlobalVariables(ret, innerCmts)

            if (let Some(expr) <- param.assignment) {
                transBasicTerminal(vb.assignPos, SyntaxNodeKind.AssignToken)
                transNoTerminalExpr(expr)
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.FuncParam, ret.toArray(), preChildren: preChildren)
    }

    private func transBlock(block: ParsedBlock, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(block.base)
        if (block.isUnsafe && isValidPosition(block.unsafePos)) {
            transUnsafeExpr(block, preChildren)
        } else {
            transSafeBlock(block, preChildren)
        }
    }

    private func transSafeBlock(block: ParsedBlock, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)

        let nodeBase = block.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        addWhitespaceAndMoveCursor(block.leftCurlPos)
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(block.leftCurlPos, SyntaxNodeKind.LCurlToken)
        for (e in block.body) {
            if (let Some(expr) <- e) {
                resetGlobalVariables(ret, innerCmts)
                addChild(ret, transRoot(expr))
            }
        }
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(block.rightCurlPos, SyntaxNodeKind.RCurlToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.Block, ret.toArray(), preChildren: preChildren)
    }

    private func transUnsafeExpr(block: ParsedBlock, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = block.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(block.unsafePos, SyntaxNodeKind.UnsafeToken)

        addChild(ret, transSafeBlock(block))
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.UnsafeExpr, ret.toArray(), preChildren: preChildren)
    }

    // Expr
    private func transExpr(expr: ParsedExpr, preChildren: Array<SyntaxNodeImpl>, isInterpol!: Bool = false): ?SyntaxNodeImpl {
        let node = match (expr) {
            case v: ParsedCallExpr => transCallExpr(v,
                preChildren)
            case v: ParsedUnaryExpr => transUnaryExpr(v,
                preChildren)
            case v: ParsedBinaryExpr => transBinaryExpr(v,
                preChildren)
            case v: ParsedLitConstExpr => transLitConst(v,
                preChildren, isInterpol: isInterpol)
            case v: ParsedRefExpr => transRefExpr(v, preChildren)
            case v: ParsedArrayLit => transArrayLit(v,
                preChildren)
            case v: ParsedTupleLit => transTupleLit(v,
                preChildren)
            case v: ParsedArrayExpr => transArrayExpr(v,
                preChildren)
            case v: ParsedRangeExpr => transRangeExpr(v,
                preChildren)
            case v: ParsedIncOrDecExpr => transIncOrDecExpr(
                v, preChildren)
            case v: ParsedParenExpr => transParenExpr(v,
                preChildren)
            case v: ParsedIsExpr => transIsExpr(v, preChildren)
            case v: ParsedAsExpr => transAsExpr(v, preChildren)
            case v: ParsedTypeConvExpr => transTypeConvExpr(
                v, preChildren)
            case v: ParsedOptionalExpr => transOptionalExpr(v,
                preChildren)
            case v: ParsedOptionalChainExpr => transOptionalChainExpr(
                v)
            case v: ParsedAssignExpr => transAssignExpr(v,
                preChildren)
            case v: ParsedReturnExpr => transReturnExpr(v,
                preChildren)
            case v: ParsedJumpExpr => transJumpExpr(v,
                preChildren)
            case v: ParsedMemberAccess => transMemberAccess(v,
                preChildren)
            case v: ParsedSubscriptExpr => transSubscriptExpr(
                v, preChildren)
            case v: ParsedLambdaExpr => transLambda(v,
                preChildren)
            case v: ParsedSynchronizedExpr => transSynchronizedExpr(
                v, preChildren)
            case v: ParsedSpawnExpr => transSpawnExpr(v,
                preChildren)
            case v: ParsedIfExpr => transIfExpr(v, preChildren)
            case v: ParsedBlock => transBlock(v, preChildren)
            case v: ParsedWhileExpr => transWhileExpr(v,
                preChildren)
            case v: ParsedDoWhileExpr => transDoWhileExpr(v,
                preChildren)
            case v: ParsedForInExpr => transForInExpr(v,
                preChildren)
            case v: ParsedWildcardExpr => transWildcardExpr(v,
                preChildren)
            case v: ParsedMatchExpr => transMatchExpr(v,
                preChildren)
            case v: ParsedTryExpr => transTryExpr(v, preChildren)
            case v: ParsedThrowExpr => transThrowExpr(v,
                preChildren)
            case v: ParsedInterpolationExpr => transInterpolationExpr(
                v, preChildren)
            case v: ParsedQuoteExpr => transQuoteExpr(v,
                preChildren)
            case v: ParsedTokenPart => transQuoteTokenExpr(v,
                preChildren)
            case v: ParsedLetPatternDestructor => transLetPattern(
                v, preChildren)
            case v: ParsedTrailingClosureExpr => transTrailingClosureExpr(
                v, preChildren)
            case v: ParsedMacroExpandExpr => transMacroExpandExpr(
                v, preChildren)
            case v: ParsedPrimitiveTypeExpr => transPrimitiveTypeExpr(
                v)
            case _ => throw UnsupportedException("The current version does not support this node.")
        }
        withLocalMode(node, expr)
    }

    private func transWildcardExpr(matchExpr: ParsedWildcardExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        // justify: WildcardExpr -> WildcardPattern
        addWhitespaceAndMoveCursorToBegin(matchExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)

        let nodeBase = matchExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(db) <- matchExpr.base) {
            resetGlobalVariables(ret, innerCmts)
            transBasicTerminal(db.begin, SyntaxNodeKind.WildcardToken)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.WildcardPattern, ret.toArray(), preChildren: preChildren)
    }

    private func transMatchExpr(matchExpr: ParsedMatchExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(matchExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)

        let nodeBase = matchExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(db) <- matchExpr.base) {
            resetGlobalVariables(ret, innerCmts)
            // match
            transBasicTerminal(db.begin, SyntaxNodeKind.MatchToken)

            // expr
            if (let Some(selector) <- matchExpr.selector) {
                // case 1: match (expr) { patterns }
                transBasicTerminal(matchExpr.leftParenPos, SyntaxNodeKind.LParenToken)
                addChild(ret, transExpr(selector))
                resetGlobalVariables(ret, innerCmts)
                transBasicTerminal(matchExpr.rightParenPos, SyntaxNodeKind.RParenToken)
                transBasicTerminal(matchExpr.leftCurlPos, SyntaxNodeKind.LCurlToken)
                // match cases
                for (normalCase in getElements<ParsedMatchCase>(matchExpr.matchCases)) {
                    addChild(ret, transMatchCase(normalCase))
                    resetGlobalVariables(ret, innerCmts)
                }
                transBasicTerminal(matchExpr.rightCurlPos, SyntaxNodeKind.RCurlToken)
            } else {
                // case 2: match { patterns }
                transBasicTerminal(matchExpr.leftCurlPos, SyntaxNodeKind.LCurlToken)
                // match cases
                for (otherCase in getElements<ParsedMatchCaseOther>(matchExpr.matchCaseOthers)) {
                    addChild(ret, transMatchCaseOther(otherCase))
                    resetGlobalVariables(ret, innerCmts)
                }
                transBasicTerminal(matchExpr.rightCurlPos, SyntaxNodeKind.RCurlToken)
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.MatchExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transTryExpr(tryExpr: ParsedTryExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(tryExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)

        let nodeBase = tryExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(db) <- tryExpr.base) {
            resetGlobalVariables(ret, innerCmts)
            // try
            transBasicTerminal(db.begin, SyntaxNodeKind.TryToken)
            // resourceSpec
            let (children, commaPos) = (tryExpr.resourceSpec, tryExpr.resourceSpecCommaPosVec)

            transBasicTerminal(tryExpr.resourceSpecLparenPos, SyntaxNodeKind.LParenToken)
            for (i in 0..children.size) {
                if (let Some(varDecl) <- children[i]) {
                    addChild(ret, transVarDecl(varDecl))
                    resetGlobalVariables(ret, innerCmts)
                }
                if (i < commaPos.size) {
                    transBasicTerminal(commaPos[i], SyntaxNodeKind.CommaToken)
                }
            }
            transBasicTerminal(tryExpr.resourceSpecRparenPos, SyntaxNodeKind.RParenToken)

            // tryBlock
            if (let Some(block) <- tryExpr.tryBlock) {
                addChild(ret, transBlock(block))
                resetGlobalVariables(ret, innerCmts)
            }

            // catch
            let (catchPos, lParenPos, rParenPos) = (tryExpr.catchPosVec, tryExpr.catchLeftParenPosVec,
                tryExpr.catchRightParenPosVec)
            let (catchPatterns, catchBlocks) = (tryExpr.catchPatterns, tryExpr.catchBlocks)
            for (i in 0..catchPos.size) {
                transBasicTerminal(catchPos[i], SyntaxNodeKind.CatchToken)
                transBasicTerminal(lParenPos[i], SyntaxNodeKind.LParenToken)
                if (let Some(pattern) <- catchPatterns[i]) {
                    addChild(ret, transCatchPattern(pattern))
                    resetGlobalVariables(ret, innerCmts)
                }
                transBasicTerminal(rParenPos[i], SyntaxNodeKind.RParenToken)
                if (let Some(block) <- catchBlocks[i]) {
                    addChild(ret, transBlock(block))
                    resetGlobalVariables(ret, innerCmts)
                }
            }
            // finally
            transBasicTerminal(tryExpr.finallyPos, SyntaxNodeKind.FinallyToken)
            if (let Some(block) <- tryExpr.finallyBlock) {
                addChild(ret, transBlock(block))
                resetGlobalVariables(ret, innerCmts)
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.TryExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transPattern(pattern: ParsedPattern): ?SyntaxNodeImpl {
        match (pattern) {
            case v: ParsedConstPattern => transConstPattern(v)
            case v: ParsedWildcardPattern => transWildcardPattern(v)
            case v: ParsedVarPattern => transVarBindingPattern(v)
            case v: ParsedTypePattern => transTypePattern(v)
            case v: ParsedEnumPattern => transEnumPattern(v)
            case v: ParsedVarOrEnumPattern => transVarOrEnumPattern(v)
            case v: ParsedTuplePattern => transTuplePattern(v)
            case v: ParsedExceptTypePattern => transExceptTypePattern(v)
            case _ => None
        }
    }

    private func transConstPattern(constPattern: ParsedConstPattern): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(constPattern.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = constPattern.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        // literal
        if (let Some(literal) <- constPattern.literal) {
            addChild(ret, transExpr(literal))
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ConstPattern, ret.toArray())
    }

    private func transWildcardPattern(wildcard: ParsedWildcardPattern): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(wildcard.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = wildcard.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(db) <- wildcard.base) {
            transBasicTerminal(db.begin, SyntaxNodeKind.WildcardToken)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.WildcardPattern, ret.toArray())
    }

    private func transVarBindingPattern(varPattern: ParsedVarPattern): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(varPattern.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = varPattern.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(varDecl) <- varPattern.varDecl) {
            if (let Some(db) <- varDecl.base) {
                transIdentifier(db.identifierPos, db.identifier)
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.VarBindingPattern, ret.toArray())
    }

    private func transVarOrEnumPattern(varOrEnumPattern: ParsedVarOrEnumPattern): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(varOrEnumPattern.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = varOrEnumPattern.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(db) <- varOrEnumPattern.base) {
            transIdentifier(db.begin, varOrEnumPattern.identifier)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.VarOrEnumPattern, ret.toArray())
    }

    private func transTypePattern(typePattern: ParsedTypePattern): ?SyntaxNodeImpl {
        // (wildcardPattern | varBindingPattern) NL* COLON NL* type
        addWhitespaceAndMoveCursorToBegin(typePattern.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = typePattern.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        // (wildcardPattern | varBindingPattern)
        if (let Some(pat) <- typePattern.pattern) {
            addChild(ret, transPattern(pat))
        }
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(typePattern.colonPos, SyntaxNodeKind.ColonToken)
        // type
        if (let Some(ty) <- typePattern.typeNode) {
            resetGlobalVariables(ret, innerCmts)
            transType(ty)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.TypePattern, ret.toArray())
    }

    private func transCompositeType(mem: ParsedMemberAccess): ?SyntaxNodeImpl {
        // (identifier NL* DOT NL*)* identifier ( NL* typeArguments)?
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = mem.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        // work stack
        let stack = ArrayStack<ParsedMemberAccess>()
        stack.add(mem)
        var tmpMem = mem
        while (let Some(base) <- tmpMem.baseExpr && let Some(baseMem) <- (base as ParsedMemberAccess)) {
            stack.add(baseMem)
            tmpMem = baseMem
        }
        // work stack is top: [A.B, B.C, C.D<Int64>] bottom
        while (let Some(curMem) <- stack.remove()) {
            // A<Int64>.B
            if (let Some(base) <- curMem.baseExpr) {
                if (let Some(baseRef) <- (base as ParsedRefExpr)) {
                    if (let Some(ref) <- baseRef.ref) {
                        transIdentifier(ref.identifierPos, ref.identifier)
                    }
                    let typeArguments = baseRef.typeArguments
                    if (typeArguments.size > 0) {
                        addChild(ret,
                            transTypeArguments(typeArguments, baseRef.leftAnglePos, baseRef.rightAnglePos))
                    }
                } else if (let Some(baseMem) <- (base as ParsedMemberAccess)) {
                    transIdentifier(baseMem.fieldPos, baseMem.field)
                    // P.A<Int64>.B
                    let typeArguments = baseMem.typeArguments
                    if (typeArguments.size > 0) {
                        addChild(ret,
                            transTypeArguments(typeArguments, baseMem.leftAnglePos, baseMem.rightAnglePos))
                    }
                }
            }
            resetGlobalVariables(ret, innerCmts)
            if (!stack.isEmpty()) {
                transBasicTerminal(curMem.dotPos, SyntaxNodeKind.DotToken)
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.CompositeType, ret.toArray())
    }

    private func transEnumPattern(enumPattern: ParsedEnumPattern): ?SyntaxNodeImpl {
        // (compositeType NL* DOT NL*)? identifier NL* enumPatternParameters?
        // enumPatternParameters : LPAREN NL* pattern (NL* COMMA NL* pattern)* NL* RPAREN
        addWhitespaceAndMoveCursorToBegin(enumPattern.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = enumPattern.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        // For example: pkg1.subpkg0.E<Int64>.C0
        // compositeType pkg1.subpkg0.E<Int64>
        // SymbolRef C0
        if (let Some(expr) <- enumPattern.ref) {
            if (let Some(memAccess) <- (expr as ParsedMemberAccess)) {
                addChild(ret, transCompositeType(memAccess))
                resetGlobalVariables(ret, innerCmts)
                transBasicTerminal(memAccess.dotPos, SyntaxNodeKind.DotToken)
                addChild(ret, transSymbolRef4MemberAccess(memAccess))
                resetGlobalVariables(ret, innerCmts)
            } else if (let Some(refExpr) <- (expr as ParsedRefExpr)) {
                addChild(ret, transRefExpr(refExpr))
                resetGlobalVariables(ret, innerCmts)
            }
        }
        // patterns
        let patterns = enumPattern.patterns
        if (patterns.size > 0) {
            let commaPos = enumPattern.commaPosVec
            // RPAREN
            transBasicTerminal(enumPattern.leftParenPos, SyntaxNodeKind.LParenToken)
            for (i in 0..patterns.size) {
                if (i > 0) {
                    transBasicTerminal(commaPos[i - 1], SyntaxNodeKind.CommaToken)
                }
                if (let Some(pat) <- patterns[i]) {
                    addChild(ret, transPattern(pat))
                }
                resetGlobalVariables(ret, innerCmts)
            }
            // RPAREN
            transBasicTerminal(enumPattern.rightParenPos, SyntaxNodeKind.RParenToken)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.EnumPattern, ret.toArray())
    }

    private func transTuplePattern(tuplePattern: ParsedTuplePattern): ?SyntaxNodeImpl {
        // LPAREN NL* pattern (NL* COMMA NL* pattern)+ NL* RPAREN
        addWhitespaceAndMoveCursorToBegin(tuplePattern.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = tuplePattern.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(tuplePattern.leftParenPos, SyntaxNodeKind.LParenToken)
        // patterns
        let commaPos = tuplePattern.commaPosVec
        let patterns = tuplePattern.patterns
        for (i in 0..patterns.size) {
            if (i > 0) {
                transBasicTerminal(commaPos[i - 1], SyntaxNodeKind.CommaToken)
            }
            if (let Some(pat) <- patterns[i]) {
                addChild(ret, transPattern(pat))
            }
            resetGlobalVariables(ret, innerCmts)
        }
        // RPAREN
        transBasicTerminal(tuplePattern.rightParenPos, SyntaxNodeKind.RParenToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.TuplePattern, ret.toArray())
    }

    private func transExceptTypePattern(exceptTypePattern: ParsedExceptTypePattern): ?SyntaxNodeImpl {
        let tmpChildren = curChildren
        if (let Some(pattern) <- exceptTypePattern.pattern) {
            addChild(tmpChildren, transPattern(pattern))
            curChildren = tmpChildren
        }
        transBasicTerminal(exceptTypePattern.colonPos, SyntaxNodeKind.ColonToken)

        let types = exceptTypePattern.types
        let bitOrPoses = exceptTypePattern.bitOrPosVec
        let types_ = getElements<ParsedType>(types)
        for (i in 0..types_.size) {
            transType(types_[i])
            curChildren = tmpChildren
            if (i < bitOrPoses.size) {
                transBasicTerminal(bitOrPoses[i], SyntaxNodeKind.BitOrToken)
            }
        }
        curChildren = tmpChildren
        return None
    }

    private func transCatchPattern(pattern: ParsedPattern): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(pattern.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = pattern.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        match (pattern) {
            case v: ParsedWildcardPattern => addChild(ret, transPattern(pattern))
            case v: ParsedExceptTypePattern => transPattern(pattern)
            case _ => return None
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.CatchPattern, ret.toArray())
    }

    private func transMatchCaseBody(body: ParsedBlock): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = body.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, leadCommentNodes, leadCmts)
        curChildren = ret
        innerComments = innerCmts

        for (exprOrDecl in body.body) {
            if (let Some(node) <- exprOrDecl) {
                addChild(ret, transRoot(node))
            }
            resetGlobalVariables(ret, innerCmts)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.MatchCaseBody, ret.toArray())
    }

    private func prepareMatchCasePrefix(base: Option<ParsedNodeBase>) {
        addWhitespaceAndMoveCursorToBegin(base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(db) <- base) {
            transBasicTerminal(db.begin, SyntaxNodeKind.CaseToken)
        }
        return (ret, innerCmts, trailCmts)
    }

    private func appendMatchCaseArrowAndBody(base: Option<ParsedNodeBase>, arrowPos: ParsePosition,
        body: Option<ParsedBlock>, ret: ArrayList<SyntaxNodeImpl>,
        innerCmts: Array<Option<ParsedCommentGroup>>) {
        if (let Some(_) <- base) {
            resetGlobalVariables(ret, innerCmts)
            transBasicTerminal(arrowPos, SyntaxNodeKind.DoubleArrowToken)
            if (let Some(block) <- body) {
                addChild(ret, transMatchCaseBody(block))
            }
        }
    }

    private func transMatchCase(matchCase: ParsedMatchCase): ?SyntaxNodeImpl {
        // CASE NL* pattern (NL* BITOR NL* pattern)* NL* (WHERE NL* expression)? NL* DOUBLE_ARROW NL* expressionOrDeclaration (end+ expressionOrDeclaration?)*
        let (ret, innerCmts, trailCmts) = prepareMatchCasePrefix(matchCase.base)

        if (let Some(db) <- matchCase.base) {
            let bitOrPos = matchCase.bitOrPosVec
            let patterns = matchCase.patterns
            for (i in 0..patterns.size) {
                if (i > 0) {
                    transBasicTerminal(bitOrPos[i - 1], SyntaxNodeKind.BitOrToken)
                }
                if (let Some(pattern) <- patterns[i]) {
                    addChild(ret, transPattern(pattern))
                }
                resetGlobalVariables(ret, innerCmts)
            }
            // patternGuard
            if (let Some(patGuard) <- matchCase.patternguard) {
                transBasicTerminal(matchCase.ifPos, SyntaxNodeKind.WhereToken)
                addChild(ret, transExpr(patGuard))
            }
        }
        appendMatchCaseArrowAndBody(matchCase.base, matchCase.arrowPos, matchCase.exprOrDecls, ret, innerCmts)
        appendTrailingComments(ret, innerCmts, trailCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.MatchCase, ret.toArray())
    }

    private func transMatchCaseOther(matchCase: ParsedMatchCaseOther): ?SyntaxNodeImpl {
        // CASE NL* expression NL* DOUBLE_ARROW NL* expressionOrDeclaration (end+ expressionOrDeclaration?)*
        let (ret, innerCmts, trailCmts) = prepareMatchCasePrefix(matchCase.base)

        if (let Some(db) <- matchCase.base) {
            if (let Some(caseExpr) <- matchCase.matchExpr) {
                addChild(ret, transExpr(caseExpr))
            }
        }
        appendMatchCaseArrowAndBody(matchCase.base, matchCase.arrowPos, matchCase.exprOrDecls, ret, innerCmts)
        appendTrailingComments(ret, innerCmts, trailCmts)
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.MatchCase, ret.toArray())
    }

    private func transRefExpr(refExpr: ParsedRefExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        if (refExpr.isQuoteDollar) {
            moveCursorColumn()
        } else {
            addWhitespaceAndMoveCursorToBegin(refExpr.base)
        }
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = refExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(ref) <- refExpr.ref) {
            match (ref.identifier) {
                case "this" => ret.add(builder.buildBasicTerminal(SyntaxNodeKind.ThisToken))
                case "super" => ret.add(builder.buildBasicTerminal(SyntaxNodeKind.SuperToken))
                case _ => ret.add(builder.buildValuedTerminal(SyntaxNodeKind.IdentToken, ref.identifier))
            }
            moveCursorColumn(ref.identifierPos, ref.identifier.size)
        }
        let typeArguments = refExpr.typeArguments
        if (typeArguments.size != 0) {
            addChild(ret,
                transTypeArguments(typeArguments, refExpr.leftAnglePos, refExpr.rightAnglePos).getOrThrow())
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.RefExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transArrayLit(arrayLit: ParsedArrayLit, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(arrayLit.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = arrayLit.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(arrayLit.leftCurlPos, SyntaxNodeKind.LSquareToken)

        let children = arrayLit.children
        let commaPos = arrayLit.commaPosVec
        for (i in 0..children.size) {
            if (let Some(expr) <- children[i]) {
                transNoTerminalExpr(expr)
                resetGlobalVariables(ret, innerCmts)
            }
            if (i < commaPos.size) {
                transBasicTerminal(commaPos[i], SyntaxNodeKind.CommaToken)
            }
        }
        transBasicTerminal(arrayLit.rightCurlPos, SyntaxNodeKind.RSquareToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ArrayLiteral, ret.toArray(), preChildren: preChildren)
    }

    private func transTupleLit(tupleLit: ParsedTupleLit, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(tupleLit.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = tupleLit.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(tupleLit.leftParenPos, SyntaxNodeKind.LParenToken)

        let children = tupleLit.children
        let commaPos = tupleLit.commaPosVec
        for (i in 0..commaPos.size) {
            if (let Some(expr) <- children[i]) {
                transNoTerminalExpr(expr)
                resetGlobalVariables(ret, innerCmts)
            }
            transBasicTerminal(commaPos[i], SyntaxNodeKind.CommaToken)
        }
        if (let Some(expr) <- children[commaPos.size]) {
            transNoTerminalExpr(expr)
            resetGlobalVariables(ret, innerCmts)
        }

        transBasicTerminal(tupleLit.rightParenPos, SyntaxNodeKind.RParenToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.TupleLiteral, ret.toArray(), preChildren: preChildren)
    }

    private func transArrayExpr(arrayExpr: ParsedArrayExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(arrayExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = arrayExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(tp) <- arrayExpr.typeNode) {
            transType(tp)
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(arrayExpr.leftParenPos, SyntaxNodeKind.LParenToken)

        for (p in arrayExpr.args) {
            if (let Some(arg) <- p) {
                addWhitespaceAndMoveCursorToBegin(arg.base)
                addChild(ret, transFuncArg(arg))
                resetGlobalVariables(ret, innerCmts)
                transBasicTerminal(arg.commaPos, SyntaxNodeKind.CommaToken)
            }
        }

        transBasicTerminal(arrayExpr.rightParenPos, SyntaxNodeKind.RParenToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.VArrayExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transRangeExpr(rangeExpr: ParsedRangeExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(rangeExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = rangeExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(start) <- rangeExpr.startExpr) {
            transNoTerminalExpr(start)
        }
        resetGlobalVariables(ret, innerCmts)

        var kind = SyntaxNodeKind.RangeOpToken
        if (rangeExpr.isClosed) {
            kind = SyntaxNodeKind.ClosedRangeOpToken
        }
        transBasicTerminal(rangeExpr.rangePos, kind)

        if (let Some(stop) <- rangeExpr.stopExpr) {
            transNoTerminalExpr(stop)
        }
        resetGlobalVariables(ret, innerCmts)

        if (let Some(step) <- rangeExpr.stepExpr) {
            transBasicTerminal(rangeExpr.colonPos, SyntaxNodeKind.ColonToken)
            transNoTerminalExpr(step)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.RangeExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transIncOrDecExpr(incOrDecExpr: ParsedIncOrDecExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(incOrDecExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = incOrDecExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(expr) <- incOrDecExpr.expr) {
            transNoTerminalExpr(expr)
        }
        resetGlobalVariables(ret, innerCmts)

        let opKind = getSyntaxImplKind(incOrDecExpr.operatorKind)
        transBasicTerminal(incOrDecExpr.operatorPos, opKind)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.IncOrDecExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transParenExpr(parenExpr: ParsedParenExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(parenExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = parenExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(parenExpr.leftParenPos, SyntaxNodeKind.LParenToken)

        if (let Some(expr) <- parenExpr.expr) {
            transNoTerminalExpr(expr)
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(parenExpr.rightParenPos, SyntaxNodeKind.RParenToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ParenExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transIsExpr(isExpr: ParsedIsExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(isExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = isExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(expr) <- isExpr.expr) {
            transNoTerminalExpr(expr)
            resetGlobalVariables(ret, innerCmts)
        }

        transBasicTerminal(isExpr.isPos, SyntaxNodeKind.IsToken)
        if (let Some(tp) <- isExpr.isType) {
            transType(tp)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.IsExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transAsExpr(asExpr: ParsedAsExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(asExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = asExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(expr) <- asExpr.expr) {
            transNoTerminalExpr(expr)
            resetGlobalVariables(ret, innerCmts)
        }

        transBasicTerminal(asExpr.asPos, SyntaxNodeKind.AsToken)
        if (let Some(tp) <- asExpr.asType) {
            transType(tp)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.AsExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transTypeConvExpr(typeConvExpr: ParsedTypeConvExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(typeConvExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = typeConvExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(tp) <- typeConvExpr.typeNode) {
            transType(tp)
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(typeConvExpr.leftParenPos, SyntaxNodeKind.LParenToken)

        if (let Some(expr) <- typeConvExpr.expr) {
            transNoTerminalExpr(expr)
            resetGlobalVariables(ret, innerCmts)
        }
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(typeConvExpr.rightParenPos, SyntaxNodeKind.RParenToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.TypeConvExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transOptionalExpr(optionalExpr: ParsedOptionalExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(optionalExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = optionalExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(baseExpr) <- optionalExpr.baseExpr) {
            transNoTerminalExpr(baseExpr)
        }
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(optionalExpr.questPos, SyntaxNodeKind.QuestToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.OptionalExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transOptionalChainExpr(optionalChainExpr: ParsedOptionalChainExpr): ?SyntaxNodeImpl {
        if (let Some(expr) <- optionalChainExpr.expr) {
            return transExpr(expr)
        }
        None
    }

    private func transAssignExpr(assignExpr: ParsedAssignExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(assignExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = assignExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(lhs) <- assignExpr.leftValue) {
            transNoTerminalExpr(lhs)
        }
        resetGlobalVariables(ret, innerCmts)

        let assignOpKind = getSyntaxImplKind(assignExpr.assignOp)
        transBasicTerminal(assignExpr.assignPos, assignOpKind)

        if (let Some(rhs) <- assignExpr.rightExpr) {
            transNoTerminalExpr(rhs)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.AssignExpr, ret.toArray(), preChildren: preChildren)
    }

    private func isCompilerAddUnitLiteral(expr: ParsedExpr): Bool {
        if (let Some(lit) <- (expr as ParsedLitConstExpr) && lit.literalConstKind == 7 /*UNIT*/ ) {
            if (let Some(db) <- lit.base) {
                let beg = db.begin
                let end = db.end
                if (beg.line == end.line && beg.column == end.column) {
                    return true
                }
            }
        }
        return false
    }

    private func transReturnExpr(returnExpr: ParsedReturnExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(returnExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = returnExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(returnExpr.returnPos, SyntaxNodeKind.ReturnToken)
        if (let Some(expr) <- returnExpr.expr) {
            // special case: return (), () is compiler add node
            if (!isCompilerAddUnitLiteral(expr)) {
                transNoTerminalExpr(expr)
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ReturnExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transJumpExpr(jumpExpr: ParsedJumpExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        var kind = SyntaxNodeKind.BreakToken
        var jumpKind = SyntaxNodeKind.BreakExpr
        if (!jumpExpr.isBreak) {
            kind = SyntaxNodeKind.ContinueToken
            jumpKind = SyntaxNodeKind.ContinueExpr
        }
        addWhitespaceAndMoveCursorToBegin(jumpExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = jumpExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(db) <- jumpExpr.base) {
            transBasicTerminal(db.begin, kind)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(jumpKind, ret.toArray(), preChildren: preChildren)
    }

    private func transSymbolRef4MemberAccess(memberAccess: ParsedMemberAccess): ?SyntaxNodeImpl {
        let beginPos = memberAccess.fieldPos
        addWhitespaceAndMoveCursor(beginPos)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        transIdentifier(memberAccess.fieldPos, memberAccess.field)

        var typeArguments = memberAccess.typeArguments
        if (typeArguments.size != 0) {
            addChild(ret,
                transTypeArguments(typeArguments, memberAccess.leftAnglePos, memberAccess.rightAnglePos))
        }
        builder.buildNonTerminal(SyntaxNodeKind.RefExpr, ret.toArray())
    }

    private func transMemberAccess(memberAccess: ParsedMemberAccess, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(memberAccess.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = memberAccess.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(baseExpr) <- memberAccess.baseExpr) {
            transNoTerminalExpr(baseExpr)
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(memberAccess.dotPos, SyntaxNodeKind.DotToken)
        addChild(ret, transSymbolRef4MemberAccess(memberAccess))
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.MemberAccess, ret.toArray(), preChildren: preChildren)
    }

    private func transSubscriptExpr(subscriptExpr: ParsedSubscriptExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(subscriptExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = subscriptExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(baseExpr) <- subscriptExpr.baseExpr) {
            transNoTerminalExpr(baseExpr)
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(subscriptExpr.leftSquarePos, SyntaxNodeKind.LSquareToken)

        let children = subscriptExpr.indexExprs
        let commasPos = subscriptExpr.commaPosVec
        for (i in 0..children.size) {
            if (let Some(expr) <- children[i]) {
                transNoTerminalExpr(expr)
                curChildren = ret
                if (i < commasPos.size) {
                    transBasicTerminal(commasPos[i], SyntaxNodeKind.CommaToken)
                }
            }
        }

        transBasicTerminal(subscriptExpr.rightSquarePos, SyntaxNodeKind.RSquareToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.SubscriptExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transLambda(lambdaExpr: ParsedLambdaExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(lambdaExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = lambdaExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(base) <- lambdaExpr.base) {
            transBasicTerminal(base.begin, SyntaxNodeKind.LCurlToken)
        }

        if (let Some(funcBody) <- lambdaExpr.body) {
            if (let Some(paramList) <- funcBody.paramList) {
                addChild(ret, transParamList(paramList, isLambda: true))
                moveCursorToEnd(paramList.base)
            }
            resetGlobalVariables(ret, innerCmts)
            transBasicTerminal(funcBody.arrowPos, SyntaxNodeKind.DoubleArrowToken)

            if (let Some(blockNode) <- funcBody.body) {
                var body = blockNode.body
                for (node in getElements<ParsedNode>(body)) {
                    addChild(ret, transRoot(node))
                    resetGlobalVariables(ret, innerCmts)
                }
                transBasicTerminal(blockNode.rightCurlPos, SyntaxNodeKind.RCurlToken)
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.Lambda, ret.toArray(), preChildren: preChildren)
    }

    private func transThrowExpr(throwExpr: ParsedThrowExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(throwExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = throwExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(base) <- throwExpr.base) {
            transBasicTerminal(base.begin, SyntaxNodeKind.ThrowToken)
        }
        if (let Some(expr) <- throwExpr.expr) {
            transNoTerminalExpr(expr)
        }
        resetGlobalVariables(ret, innerCmts)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ThrowExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transSynchronizedExpr(synchronizedExpr: ParsedSynchronizedExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(synchronizedExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = synchronizedExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(synchronizedExpr.syncPos, SyntaxNodeKind.SynchronizedToken)

        transBasicTerminal(synchronizedExpr.leftParenPos, SyntaxNodeKind.LParenToken)

        if (let Some(expr) <- synchronizedExpr.mutexExpr) {
            transNoTerminalExpr(expr)
            resetGlobalVariables(ret, innerCmts)
        }

        transBasicTerminal(synchronizedExpr.rightParenPos, SyntaxNodeKind.RParenToken)

        if (let Some(block) <- synchronizedExpr.body) {
            addChild(ret, transBlock(block))
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.SynchronizedExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transSpawnExpr(spawnExpr: ParsedSpawnExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(spawnExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = spawnExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(spawnExpr.spawnPos, SyntaxNodeKind.SpawnToken)

        if (spawnExpr.hasArg) {
            transBasicTerminal(spawnExpr.leftParenPos, SyntaxNodeKind.LParenToken)
            if (let Some(expr) <- spawnExpr.spawnArgExpr) {
                transNoTerminalExpr(expr)
                resetGlobalVariables(ret, innerCmts)
            }
            transBasicTerminal(spawnExpr.rightParenPos, SyntaxNodeKind.RParenToken)
        }

        if (let Some(expr) <- spawnExpr.taskExpr) {
            transNoTerminalExpr(expr)
        }
        resetGlobalVariables(ret, innerCmts)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.SpawnExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transIfExpr(ifExpr: ParsedIfExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        // IF NL* LPAREN NL* condition NL* RPAREN NL* block (NL* ELSE (NL* ifExpression | NL* block))?
        addWhitespaceAndMoveCursorToBegin(ifExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = ifExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(ifExpr.ifPos, SyntaxNodeKind.IfToken)
        transBasicTerminal(ifExpr.leftParenPos, SyntaxNodeKind.LParenToken)
        if (let Some(expr) <- ifExpr.condExpr) {
            addChild(ret, transDisjunctionCondition(expr))
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(ifExpr.rightParenPos, SyntaxNodeKind.RParenToken)

        if (let Some(block) <- ifExpr.body) {
            addChild(ret, transBlock(block))
        }

        if (ifExpr.hasElse) {
            resetGlobalVariables(ret, innerCmts)
            transBasicTerminal(ifExpr.elsePos, SyntaxNodeKind.ElseToken)
            if (let Some(elseBody) <- ifExpr.elseBody) {
                // BlockExpr or IfExpr
                addChild(ret, transExpr(elseBody))
            }
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.IfExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transWhileExpr(whileExpr: ParsedWhileExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(whileExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = whileExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(whileExpr.whilePos, SyntaxNodeKind.WhileToken)
        transBasicTerminal(whileExpr.leftParenPos, SyntaxNodeKind.LParenToken)
        if (let Some(expr) <- whileExpr.condExpr) {
            addChild(ret, transDisjunctionCondition(expr))
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(whileExpr.rightParenPos, SyntaxNodeKind.RParenToken)
        if (let Some(block) <- whileExpr.body) {
            addChild(ret, transBlock(block))
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.WhileExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transDoWhileExpr(doWhileExpr: ParsedDoWhileExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(doWhileExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = doWhileExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(doWhileExpr.doPos, SyntaxNodeKind.DoToken)
        if (let Some(block) <- doWhileExpr.body) {
            addChild(ret, transBlock(block))
        }
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(doWhileExpr.whilePos, SyntaxNodeKind.WhileToken)
        transBasicTerminal(doWhileExpr.leftParenPos, SyntaxNodeKind.LParenToken)
        if (let Some(expr) <- doWhileExpr.condExpr) {
            transNoTerminalExpr(expr)
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(doWhileExpr.rightParenPos, SyntaxNodeKind.RParenToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.DoWhileExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transForInExpr(forInExpr: ParsedForInExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(forInExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = forInExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(base) <- forInExpr.base) {
            transBasicTerminal(base.begin, SyntaxNodeKind.ForToken)
        }
        transBasicTerminal(forInExpr.leftParenPos, SyntaxNodeKind.LParenToken)
        if (let Some(pattern) <- forInExpr.pattern) {
            addChild(ret, transPattern(pattern))
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(forInExpr.inPos, SyntaxNodeKind.InToken)
        if (let Some(inExpr) <- forInExpr.inExpr) {
            addChild(ret, transExpr(inExpr))
            resetGlobalVariables(ret, innerCmts)
        }
        if (let Some(patternGuard) <- forInExpr.patternGuard) {
            transBasicTerminal(forInExpr.ifPos, SyntaxNodeKind.WhereToken)
            addChild(ret, transExpr(patternGuard))
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(forInExpr.rightParenPos, SyntaxNodeKind.RParenToken)
        if (let Some(block) <- forInExpr.body) {
            addChild(ret, transBlock(block))
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ForInExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transFuncArg(argument: ParsedFuncArg): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = argument.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transIdentifier(argument.namePos, argument.name)
        transBasicTerminal(argument.colonPos, SyntaxNodeKind.ColonToken)
        if (argument.withInout) {
            transBasicTerminal(argument.inoutPos, SyntaxNodeKind.InoutToken)
        }
        if (let Some(expr) <- argument.expr) {
            transNoTerminalExpr(expr)
            resetGlobalVariables(ret, innerCmts)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.Argument, ret.toArray())
    }

    private func transCallExpr(callExpr: ParsedCallExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(callExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = callExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        // baseFunc
        if (let Some(baseFunc) <- callExpr.baseFunc) {
            transNoTerminalExpr(baseFunc)
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(callExpr.leftParenPos, SyntaxNodeKind.LParenToken)
        // funcArgs
        let args = callExpr.args
        for (p in args) {
            if (let Some(arg) <- p) {
                addWhitespaceAndMoveCursorToBegin(arg.base)
                addChild(ret, transFuncArg(arg))
                resetGlobalVariables(ret, innerCmts)
                transBasicTerminal(arg.commaPos, SyntaxNodeKind.CommaToken)
            }
        }
        resetGlobalVariables(ret, innerCmts)
        transBasicTerminal(callExpr.rightParenPos, SyntaxNodeKind.RParenToken)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.CallExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transUnaryExpr(unExpr: ParsedUnaryExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(unExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = unExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        let opKind = getSyntaxImplKind(unExpr.operatorKind)
        transBasicTerminal(unExpr.operatorPos, opKind)
        if (let Some(expr) <- unExpr.expr) {
            transNoTerminalExpr(expr)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.UnaryExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transBinaryExpr(biExpr: ParsedBinaryExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(biExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = biExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(lhs) <- biExpr.leftExpr) {
            transNoTerminalExpr(lhs)
            resetGlobalVariables(ret, innerCmts)
        }
        resetGlobalVariables(ret, innerCmts)

        let opKind = getSyntaxImplKind(biExpr.operatorKind)
        transBasicTerminal(biExpr.operatorPos, opKind)
        if (let Some(rhs) <- biExpr.rightExpr) {
            transNoTerminalExpr(rhs)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.BinaryExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transInterpolationExpr(interpolationExpr: ParsedInterpolationExpr,
        preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        let base = interpolationExpr.base
        moveCursorToBegin(base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = interpolationExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(interpolationExpr.dollarPos, SyntaxNodeKind.DollarToken)
        if (let Some(block) <- interpolationExpr.block) {
            addChild(ret, transBlock(block))
            resetGlobalVariables(ret, innerCmts)
        }
        moveCursorToEnd(base)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.InterpolationExpr, ret.toArray(), preChildren: preChildren)
    }

    private func buildLineStringLiteral(nodeBase: ?ParsedNodeBase, value: ValuedTerminal, isSingle: Bool,
        interpols: Array<Option<ParsedExpr>>, preChildren: Array<SyntaxNodeImpl>, isInterpol!: Bool = false): NonTerminal {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        let quoteToken = builder.buildQuote(isSingle)
        if (isInterpol) {
            ret.add(value)
        } else {
            ret.add(quoteToken)
            moveCursorColumn()
            if (interpols.size == 0) {
                ret.add(value)
                moveCursorColumn(col: Int32(value.value.size))
            }
            for (interpol in interpols) {
                if (let Some(interp) <- interpol) {
                    addChild(ret, transExpr(interp, isInterpol: true))
                    resetGlobalVariables(ret, innerCmts)
                }
            }
            ret.add(quoteToken)
            moveCursorColumn()
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        builder.buildNonTerminal(SyntaxNodeKind.LineStringLiteral, ret.toArray(), preChildren: preChildren)
    }

    private func buildMultiLineStringLiteral(lit: ParsedLitConstExpr, value: ValuedTerminal, isSingle: Bool,
        interpols: Array<Option<ParsedExpr>>, preChildren: Array<SyntaxNodeImpl>, isInterpol!: Bool = false): NonTerminal {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        let nodeBase = lit.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        let quoteToken = builder.buildTripleQuote(isSingle)
        if (isInterpol) {
            ret.add(value)
        } else {
            ret.add(quoteToken)
            moveCursorColumn(col: 3)
            ret.add(builder.buildNewline(1))
            moveCursorLine()
            if (interpols.size == 0) {
                ret.add(value)
            }
            for (interpol in interpols) {
                if (let Some(interp) <- interpol) {
                    addChild(ret, transExpr(interp, isInterpol: true))
                }
            }
            ret.add(quoteToken)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        builder.buildNonTerminal(SyntaxNodeKind.MultiLineStringLiteral, ret.toArray(), preChildren: preChildren)
    }

    private func transLitConst(lit: ParsedLitConstExpr, preChildren: Array<SyntaxNodeImpl>,
        isInterpol!: Bool = false): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(lit.base)

        let literal = lit.literal
        let kind = lit.literalConstKind
        let strKind = lit.stringKind
        let isSingle = lit.isSingleQuote
        let litToken = builder.buildValuedTerminal(SyntaxNodeKind.StringLiteralToken, literal)
        let interpols = lit.interpol
        if (isInterpol && literal == "") { // filter empty value part in the end (if there is)
            return None
        }
        let ret = match (kind) {
            case 0 /*INTEGER*/ => transValuedLiteral(lit, preChildren)
            case 1 /*RUNE_BYTE*/ => throw UnsupportedException("Rune Byte literal is not currently supported.")
            case 2 /*FLOAT*/ => transValuedLiteral(lit, preChildren)
            case 3 /*RUNE*/ => buildRuneLiteral(lit, litToken, isSingle)
            case 4 /*STRING*/ => match (strKind) {
                case 0 /*NORMAL*/ => buildLineStringLiteral(lit.base, litToken, isSingle, interpols, preChildren,
                    isInterpol: isInterpol)
                // JString is processed before case
                // case 1 /*JSTRING*/ => builder.buildValuedTerminal(SyntaxNodeKind.JStringLiteralToken, literal)
                case 2 /*MULTILINE*/ => buildMultiLineStringLiteral(lit, litToken, isSingle, interpols, preChildren,
                    isInterpol: isInterpol)
                case 3 /*MULTILINE_RAW*/ => buildMultiLineRawStringLiteral(lit, litToken, Int64(lit.delimiterNum), isSingle)
                case _ => builder.buildInvalidTerminal() // JString is processed before case
            }
            case 5 /*JSTRING*/ => builder.buildValuedTerminal(SyntaxNodeKind.JStringLiteralToken, literal)
            case 6 /*BOOL*/ => transValuedLiteral(lit, preChildren)
            case 7 /*UNIT*/ => transUnitLiteral(lit, preChildren)
            case _ => builder.buildInvalidTerminal() /* or return none*/
        }
        if (!isInterpol) {
            moveCursorToEnd(lit.base)
        }
        ret
    }

    func buildRuneLiteral(lit: ParsedLitConstExpr, value: ValuedTerminal, isSingle: Bool,
        preChildren!: Array<SyntaxNodeImpl> = []): NonTerminal {
        let ret = ArrayList<SyntaxNodeImpl>(preChildren)
        let nodeBase = lit.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        let quoteToken = builder.buildQuote(isSingle)
        let prefix = builder.buildBasicTerminal(SyntaxNodeKind.RunePrefixToken)
        ret.add(all: [prefix, quoteToken, value, quoteToken])
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        builder.buildNonTerminal(SyntaxNodeKind.RuneLiteral, ret.toArray())
    }

    func buildMultiLineRawStringLiteral(lit: ParsedLitConstExpr, value: ValuedTerminal, delimiterNum: Int64,
        isSingle: Bool, preChildren!: Array<SyntaxNodeImpl> = []): NonTerminal {
        let ret = ArrayList<SyntaxNodeImpl>(preChildren)
        let nodeBase = lit.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        let quoteToken = builder.buildQuote(isSingle)
        let hashToken = builder.buildHash(delimiterNum)
        ret.add(all: [hashToken, quoteToken, value, quoteToken, hashToken])
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        builder.buildNonTerminal(SyntaxNodeKind.MultiLineRawStringLiteral, ret.toArray())
    }

    private func transValuedLiteral(lit: ParsedLitConstExpr, preChildren: Array<SyntaxNodeImpl>): SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = lit.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        let literal = lit.literal
        let kind = lit.literalConstKind
        let kindNode = match (kind) {
            case 0 /*INTEGER*/ => builder.buildValuedTerminal(SyntaxNodeKind.IntegerLiteralToken, literal)
            case 2 /*FLOAT*/ => builder.buildValuedTerminal(SyntaxNodeKind.FloatLiteralToken, literal)
            case 5 /*JSTRING*/ => builder.buildValuedTerminal(SyntaxNodeKind.JStringLiteralToken, literal)
            case 6 /*BOOL*/ => builder.buildValuedTerminal(SyntaxNodeKind.BooleanLiteralToken, literal)
            case _ => builder.buildInvalidTerminal() /* or return none*/
        }

        addChild(ret, kindNode)
        moveCursorColumn(col: Int32(literal.size))
        addWhitespaceAndMoveCursorToEnd(lit.base)

        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ValuedLiteral, ret.toArray(), preChildren: preChildren)
    }

    private func transUnitLiteral(lit: ParsedLitConstExpr, preChildren: Array<SyntaxNodeImpl>): SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = lit.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        ret.add(builder.buildBasicTerminal(SyntaxNodeKind.LParenToken))
        moveCursorColumn()
        addWhitespaceAndMoveCursorToEnd(lit.base)
        ret.add(builder.buildBasicTerminal(SyntaxNodeKind.RParenToken))
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.UnitLiteral, ret.toArray(), preChildren: preChildren)
    }

    private func transLetPattern(letPattern: ParsedLetPatternDestructor, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(letPattern.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = letPattern.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(db) <- letPattern.base) {
            transBasicTerminal(db.begin, SyntaxNodeKind.LetToken)
        }

        let patterns = letPattern.patterns
        let bitOrTokens = letPattern.bitOrPosVec

        for (i in 0..patterns.size) {
            if (let Some(pattern) <- patterns[i]) {
                addChild(ret, transPattern(pattern))
                resetGlobalVariables(ret, innerCmts)
                if (i < bitOrTokens.size) {
                    transBasicTerminal(bitOrTokens[i], SyntaxNodeKind.BitOrToken)
                }
            }
        }

        resetGlobalVariables(ret, innerCmts)

        transBasicTerminal(letPattern.backarrowPos, SyntaxNodeKind.BackArrowToken)

        if (let Some(expr) <- letPattern.initializer) {
            transNoTerminalExpr(expr)
        }
        resetGlobalVariables(ret, innerCmts)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.LetPattern, ret.toArray(), preChildren: preChildren)
    }

    // recursively parse the OR expressions in the DisjunctionCondition
    private func createOr(ret: ArrayList<SyntaxNodeImpl>, cond: ParsedExpr): Unit {
        // current Expr is BinaryExpr and opkind is OR, split the Expr to two ConjunctionCond
        if (let Some(binaryExpr) <- (cond as ParsedBinaryExpr) && getSyntaxImplKind(binaryExpr.operatorKind) == SyntaxNodeKind
            .OrToken) {
            if (let Some(lhs) <- binaryExpr.leftExpr) {
                createOr(ret, lhs)
                curChildren = ret
            }
            transBasicTerminal(binaryExpr.operatorPos, SyntaxNodeKind.OrToken)
            if (let Some(rhs) <- binaryExpr.rightExpr) {
                createOr(ret, rhs)
                curChildren = ret
            }
        } else {
            // parse current expr as one ConjunctionCond
            addChild(ret, transConjunctionCondition(cond))
            curChildren = ret
        }
    }

    // parse left expr and right expr to AtomicConds separately
    private func createAnd(ret: ArrayList<SyntaxNodeImpl>, binaryExpr: ParsedBinaryExpr): Unit {
        if (let Some(lhs) <- binaryExpr.leftExpr) {
            createAtomicCond(ret, lhs)
            curChildren = ret
        }
        transBasicTerminal(binaryExpr.operatorPos, SyntaxNodeKind.AndToken)
        if (let Some(rhs) <- binaryExpr.rightExpr) {
            createAtomicCond(ret, rhs)
            curChildren = ret
        }
    }

    // recursively parse the AtomicCondition in the ConjunctionCondition
    // BNF: | letpattern | parenCond | expr
    private func createAtomicCond(ret: ArrayList<SyntaxNodeImpl>, cond: ParsedExpr): Unit {
        curChildren = ret
        // current Expr is BinaryExpr and opkind is AND, split the Expr to two AtomicCond
        if (let Some(binaryExpr) <- (cond as ParsedBinaryExpr) && getSyntaxImplKind(binaryExpr.operatorKind) == SyntaxNodeKind
            .AndToken) {
            createAnd(ret, binaryExpr)
        } else if (let Some(parenExpr) <- (cond as ParsedParenExpr)) {
            // current Expr is ParenExpr, parse it as parenCond
            addChild(ret, transParenCondition(parenExpr))
            curChildren = ret
        } else {
            // parse current expr as one AtomicCond
            transNoTerminalExpr(cond)
        }
    }

    // BNF: conjunctionCond ||  conjunctionCond  || conjunctionCond ...
    private func transDisjunctionCondition(disjunctionCondition: ParsedExpr): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(disjunctionCondition.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        createOr(ret, disjunctionCondition)
        builder.buildNonTerminal(SyntaxNodeKind.DisjunctionCondition, ret.toArray())
    }

    // BNF: atomicCond && atomicCond && atomicCond ...
    private func transConjunctionCondition(conjunctionCondition: ParsedExpr): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(conjunctionCondition.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        createAtomicCond(ret, conjunctionCondition)
        builder.buildNonTerminal(SyntaxNodeKind.ConjunctionCondition, ret.toArray())
    }

    // BNF: ( disjunctionCond )
    private func transParenCondition(parenCondition: ParsedParenExpr): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(parenCondition.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = parenCondition.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        transBasicTerminal(parenCondition.leftParenPos, SyntaxNodeKind.LParenToken)

        if (let Some(expr) <- parenCondition.expr) {
            addChild(ret, transDisjunctionCondition(expr))
            resetGlobalVariables(ret, innerCmts)
        }
        transBasicTerminal(parenCondition.rightParenPos, SyntaxNodeKind.RParenToken)

        moveCursorToEnd(parenCondition.base)
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.ParenCondition, ret.toArray())
    }

    private func transQuoteTokenExpr(tokenPart: ParsedTokenPart, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret
        for (tk in tokenPart.tokens) {
            if (let Some(v) <- tk) {
                transTokenTerminal(v.pos, getTokenKind(v.kind), v.value, needNewLine: false,
                    delimiterNum: v.delimiterNum, isSingleQuote: v.isSingleQuote, hasEscape: v.hasEscape)
            }
        }
        builder.buildNonTerminal(SyntaxNodeKind.QuoteTokenExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transQuoteInterpolationExpr(expr: ParsedExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = expr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        match (expr) {
            case v: ParsedRefExpr =>
                ret.add(builder.buildBasicTerminal(SyntaxNodeKind.DollarToken))
                addChild(ret, transExpr(expr))
                moveCursorToEnd(expr.base)
            case v: ParsedParenExpr =>
                let parenExpr = v
                if (let Some(base) <- parenExpr.base) {
                    transBasicTerminal(base.begin, SyntaxNodeKind.DollarToken)
                }
                transBasicTerminal(parenExpr.leftParenPos, SyntaxNodeKind.LParenToken)
                if (let Some(expr1) <- parenExpr.expr) {
                    addChild(ret, transExpr(expr1))
                    curChildren = ret
                }
                transBasicTerminal(parenExpr.rightParenPos, SyntaxNodeKind.RParenToken)
            case _ => ()
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.QuoteInterpolationExpr, ret.toArray(), preChildren: preChildren)
    }

    func moveCursorByExpr(expr: ParsedExpr): Unit {
        if (let Some(base) <- expr.base) {
            let begin = base.begin
            let (beginLine, beginColumn) = match (expr) {
                case v: ParsedRefExpr => (begin.line, begin.column - 1)
                case _ => (begin.line, begin.column)
            }
            addWhitespace(beginLine, beginColumn, needNewLine: false)
            // move cursor
            (cursorLine, cursorColumn) = (beginLine, beginColumn)
        }
    }

    private func transQuoteExpr(quoteExpr: ParsedQuoteExpr, preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(quoteExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = quoteExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(exprBase) <- quoteExpr.base) {
            transBasicTerminal(exprBase.begin, SyntaxNodeKind.QuoteToken)
            transBasicTerminal(quoteExpr.leftParenPos, SyntaxNodeKind.LParenToken)
            let children = quoteExpr.exprs
            for (expr in getElements<ParsedExpr>(children)) {
                moveCursorByExpr(expr)
                let expr1 = match (expr) {
                    case v: ParsedTokenPart => transExpr(expr)
                    case _ => transQuoteInterpolationExpr(expr)
                }
                addChild(ret, expr1)
                resetGlobalVariables(ret, innerCmts)
            }
            transBasicTerminal(quoteExpr.rightParenPos, SyntaxNodeKind.RParenToken)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.QuoteExpr, ret.toArray(), preChildren: preChildren)
    }

    private func transTrailingClosureExpr(trailingClosureExpr: ParsedTrailingClosureExpr,
        preChildren: Array<SyntaxNodeImpl>): ?SyntaxNodeImpl {
        addWhitespaceAndMoveCursorToBegin(trailingClosureExpr.base)
        let ret = ArrayList<SyntaxNodeImpl>()
        addLeadCommentNodesToRet(ret)
        curChildren = ret

        let nodeBase = trailingClosureExpr.base
        let (leadCmts, innerCmts, trailCmts) = getCommentGroups(nodeBase)
        addLeadingComments(nodeBase, ret, leadCmts)
        innerComments = innerCmts

        if (let Some(expr) <- trailingClosureExpr.expr) {
            if (let Some(callExpr) <- (expr as ParsedCallExpr)) {
                addWhitespaceAndMoveCursorToBegin(callExpr.base)
                // baseFunc
                if (let Some(baseFunc) <- callExpr.baseFunc) {
                    transNoTerminalExpr(baseFunc)
                    resetGlobalVariables(ret, innerCmts)
                }
                transBasicTerminal(callExpr.leftParenPos, SyntaxNodeKind.LParenToken)
                // funcArgs
                let args = callExpr.args
                for (arg in getElements<ParsedFuncArg>(args)) {
                    addWhitespaceAndMoveCursorToBegin(arg.base)
                    addChild(ret, transFuncArg(arg))
                    resetGlobalVariables(ret, innerCmts)
                    transBasicTerminal(arg.commaPos, SyntaxNodeKind.CommaToken)
                }
                resetGlobalVariables(ret, innerCmts)
                transBasicTerminal(callExpr.rightParenPos, SyntaxNodeKind.RParenToken)
                moveCursorToEnd(callExpr.base)
            } else if (let Some(refExpr) <- (expr as ParsedRefExpr)) {
                addChild(ret, transRefExpr(refExpr))
                moveCursorToEnd(refExpr.base)
                resetGlobalVariables(ret, innerCmts)
            } else if (let Some(memberAccess) <- (expr as ParsedMemberAccess)) {
                addChild(ret, transMemberAccess(memberAccess))
                moveCursorToEnd(memberAccess.base)
                resetGlobalVariables(ret, innerCmts)
            }
        }
        if (let Some(lambda) <- trailingClosureExpr.lambda) {
            addChild(ret, transLambda(lambda))
            moveCursorToEnd(lambda.base)
            resetGlobalVariables(ret, innerCmts)
        }
        if (trailCmts.size > 0) {
            addChild(ret, transCommentGroupList(trailCmts))
            resetGlobalVariables(ret, innerCmts)
        }
        innerComments = Array<Option<ParsedCommentGroup>>()
        builder.buildNonTerminal(SyntaxNodeKind.TrailingClosureExpr, ret.toArray(), preChildren: preChildren)
    }

    private func getCommentGroups(nodeBase: ?ParsedNodeBase) {
        if (let Some(node) <- nodeBase && let Some(cmts) <- node.comments) {
            (cmts.leadingComments, cmts.innerComments, cmts.trailingComments)
        } else {
            (Array<Option<ParsedCommentGroup>>(), Array<Option<ParsedCommentGroup>>(),
                Array<Option<ParsedCommentGroup>>())
        }
    }

    private func getCommentGroupListBeginPos(groupList: Array<Option<ParsedCommentGroup>>): ?ParsePosition {
        if (groupList.size > 0) {
            let beginCmtGroup = groupList[0].getOrThrow()
            if (beginCmtGroup.cms.size > 0 && let Some(beginComment) <- beginCmtGroup.cms[0] && let Some(tk) <- beginComment
                .info) {
                return tk.pos
            }
        }
        None
    }

    private func addLeadingComments(nodeBase: ?ParsedNodeBase, ret: ArrayList<SyntaxNodeImpl>,
        leadCmts: Array<Option<ParsedCommentGroup>>, isDecl!: Bool = false) {
        if (leadCmts.size > 0 && let Some(beginPos) <- getCommentGroupListBeginPos(leadCmts) && let Some(node) <- nodeBase) {
            addWhitespaceAndMoveCursor(beginPos)
            curChildren = ret
            addChild(ret, transCommentGroupList(leadCmts))
            curChildren = ret
            if (!isDecl) {
                addWhitespaceAndMoveCursor(node.begin)
            }
        }
    }

    private func addLeadCommentNodesToRet(ret: ArrayList<SyntaxNodeImpl>) {
        if (leadCommentNodes.size > 0) {
            ret.add(all: leadCommentNodes)
            leadCommentNodes = ArrayList<SyntaxNodeImpl>()
        }
    }

    private func addTrailCommentNodesToRet(ret: ArrayList<SyntaxNodeImpl>,
        innerCmts: Array<Option<ParsedCommentGroup>>) {
        if (trailComments.size > 0) {
            addChild(ret, transCommentGroupList(trailComments))
            trailComments = Array<Option<ParsedCommentGroup>>()
            resetGlobalVariables(ret, innerCmts)
        }
    }

    private func transCommentGroupList(groupList: Array<Option<ParsedCommentGroup>>): ?SyntaxNodeImpl {
        if (groupList.size == 0) {
            return None
        }
        let ret = ArrayList<SyntaxNodeImpl>()
        curChildren = ret

        for (node in groupList) {
            curChildren = ret
            if (let Some(cmtGroup) <- node) {
                addChild(ret, transCommentGroup(cmtGroup))
            }
        }
        builder.buildNonTerminal(SyntaxNodeKind.CommentGroupList, ret.toArray())
    }

    private func transCommentGroup(commentGroup: ParsedCommentGroup): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()
        let cmts: Array<Option<ParsedComment>> = commentGroup.cms
        if (cmts.size > 0 && let Some(cmt) <- cmts[0] && let Some(v) <- cmt.info) {
            let begin = v.pos
            addWhitespaceAndMoveCursor(begin)
        } else {
            return builder.buildNonTerminal(SyntaxNodeKind.CommentGroup, ret.toArray())
        }

        curChildren = ret

        for (node in cmts) {
            curChildren = ret
            if (let Some(cmt) <- node) {
                addChild(ret, transComment(cmt))
            }
        }
        builder.buildNonTerminal(SyntaxNodeKind.CommentGroup, ret.toArray())
    }

    private func transComment(comment: ParsedComment): ?SyntaxNodeImpl {
        let ret = ArrayList<SyntaxNodeImpl>()

        if (let Some(v) <- comment.info) {
            addWhitespaceAndMoveCursor(v.pos, needNewLine: true)
            curChildren = ret
            transTokenTerminal(v.pos, getTokenKind(v.kind), v.value, needNewLine: true,
                delimiterNum: v.delimiterNum, isSingleQuote: v.isSingleQuote, hasEscape: v.hasEscape)
        }
        builder.buildNonTerminal(SyntaxNodeKind.Comment, ret.toArray())
    }
}

/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2026. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.ast.{cangjieLex, Token, TokenKind, Tokens}
import std.unittest.*
import std.unittest.testmacro.*

@Test
func longestSymbolBeforeUnicodeIdentifier() {
    for (kind in TK_DOT..=TK_EQUAL) {
        if (kind == TK_HASH || kind == TK_IS || kind == TK_AS || kind == TK_COALESCING || kind == TK_GE ||
            kind == TK_RSHIFT || kind == TK_RSHIFT_ASSIGN) {
            continue
        }
        let text = TOKEN_TEXTS[Int64(kind)]
        let tokens = SourceLexer(text + "\u{03b1}", ParsePosition(1, 1), DiagnosticSink()).tokenize()
        @Expect(tokens[0].kind, kind)
        @Expect(tokens[1].kind, TK_IDENTIFIER)
    }
    let tokens = SourceLexer("<: @! :: >>= ?? quote(#)", ParsePosition(1, 1), DiagnosticSink()).tokenize()
    let expected = [TK_UPPERBOUND, TK_AT_EXCL, TK_DOUBLE_COLON, TK_GT, TK_GT, TK_ASSIGN, TK_QUEST, TK_QUEST,
        TK_QUOTE, TK_LPAREN, TK_HASH, TK_RPAREN, TK_END]
    @Assert(tokens.size, expected.size)
    for (i in 0..tokens.size) { @Expect(tokens[i].kind, expected[i]) }
}

private class RenameMacro <: ASTRewriter {
    public override func rewrite(node: SyntaxTreeNode): SyntaxTreeNode {
        if (let Some(ref) <- (node as SymbolRef)) {
            if (ref.name == "M") {
                return SymbolRef("N", [])
            }
        }
        return node
    }
}

@Test
func testMacroRewritePreservesTokenLists() {
    let input = Tokens([Token(TokenKind.IDENTIFIER, "x")])
    let attrs = Tokens([Token(TokenKind.IDENTIFIER, "a")])
    for (tokens in [Tokens(), attrs]) {
        let created = MacroExpandExpr(SymbolRef("M", []), tokens, MacroExpandInput.WithParens(input))
        let expr = SyntaxNodeImplTranslator.translate((created.nodeImpl as NonTerminal).getOrThrow(),
            DEFAULT_START_POS, None).getOrThrow()
        let suffix = if (tokens.size == 0) { "(x)" } else { "[a](x)" }
        let result = RenameMacro().walk(expr)
        @Expect(result.toString(), "@N" + suffix)
        @Expect(expr.toString(), "@M" + suffix)
    }
}

@Test
class NewlineAndUnsupportedNodesTest {
    @TestCase
    func newlineOnlyTokensHaveNoNode(): Unit {
        for (count in 1..4) {
            let tokens = Tokens(Array<Token>(count, {_ => Token(TokenKind.NL)}))
            for (refreshPos in [true, false]) {
                let (node, diags) = Parser.parseTokens(tokens, refreshPos)
                @Expect(node.isNone())
                @Expect(diags.size, 0)
            }
        }
    }

    @TestCase
    func unsupportedNodeStillThrows(): Unit {
        let tokens = Tokens([
            Token(TokenKind.NL),
            Token(TokenKind.AT),
            Token(TokenKind.IDENTIFIER, "Foo"),
            Token(TokenKind.LPAREN),
            Token(TokenKind.IDENTIFIER, "x"),
            Token(TokenKind.RPAREN)
        ])
        @ExpectThrows[UnsupportedException](Parser.parseTokens(tokens, true))
    }
}

@Test
class PublicParseApisTest {
    @TestCase
    func parseTextBuildsFuncDeclAndModifierEquatable(): Unit {
        let src = "public static func add(a: Int64, b: Int64): Int64 { a + b }"
        let result = parseText(src)
        @Expect(result.diags.size, 0)
        let decl = (result.node.getOrThrow() as FuncDecl).getOrThrow()
        @Expect(decl.name, "add")
        @Expect(decl.toString(), src)
        @Expect(decl.modifiers.size, 2)
        @Expect(decl.modifiers[0].kind == ModifierKind.Public, true)
        @Expect(decl.modifiers[0].kind != ModifierKind.Static, true)
        @Expect(decl.modifiers[1].kind == ModifierKind.Static, true)
        @Expect(decl.modifiers[1].kind != ModifierKind.Private, true)
        @Expect(decl.nodeImpl.kind == SyntaxNodeKind.FuncDecl, true)
        @Expect(decl.nodeImpl.kind != SyntaxNodeKind.ClassDecl, true)
    }

    @TestCase
    func parseTextRejectsMultipleTopLevelNodes(): Unit {
        @ExpectThrows[UnsupportedException](parseText("let a = 1\nlet b = 2"))
    }

    @TestCase
    func parseTokensBuildsBinaryExprAndRejectsEmpty(): Unit {
        let tokens = cangjieLex("a + b")
        for (refreshPos in [true, false]) {
            let result = parseTokens(tokens, refreshPos: refreshPos)
            @Expect(result.diags.size, 0)
            let expr = (result.node.getOrThrow() as BinaryExpr).getOrThrow()
            @Expect(expr.toString(), "a + b")
        }
        @ExpectThrows[IllegalArgumentException](parseTokens(Tokens()))
    }
}

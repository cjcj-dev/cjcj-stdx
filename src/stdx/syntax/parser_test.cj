/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2026. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.{lex, Source, TokenSpec}
import cjsyntax.TokenKind as K
import std.collection.*
import std.ast.{cangjieLex, Token, TokenKind, Tokens}
import std.unittest.*
import std.unittest.testmacro.*

@Test
func longestSymbolBeforeUnicodeIdentifier() {
    for (code in K.DOT.code..=K.EQUAL.code) {
        let kind = TokenSpec.fromCode(code)
        if (kind == K.HASH || kind == K.IS || kind == K.AS || isSplitOperator(kind)) {
            continue
        }
        let tokens = lexedKinds(TokenSpec.spelling(kind) + "\u{03b1}")
        @Expect(tokens[0], kind.code)
        @Expect(tokens[1], K.IDENTIFIER.code)
    }
    let tokens = lexedKinds("<: @! :: >>= ?? quote(#)")
    let expected = [K.UPPERBOUND, K.AT_EXCL, K.DOUBLE_COLON, K.GT, K.GT, K.ASSIGN, K.QUEST, K.QUEST,
        K.QUOTE, K.LPAREN, K.HASH, K.RPAREN, K.END]
    @Assert(tokens.size, expected.size)
    for (i in 0..tokens.size) { @Expect(tokens[i], expected[i].code) }
}

private func lexedKinds(text: String): ArrayList<Int64> {
    let stream = lex(Source(text))
    let positions = SourcePositions(stream)
    let kinds = ArrayList<Int64>()
    for (row in 0..stream.size where stream.kind(row) != K.WHITESPACE) {
        for (token in rowTokens(stream, row, positions)) {
            kinds.add(Int64(token.kind))
        }
    }
    kinds
}

private class RenameSymbol <: ASTRewriter {
    RenameSymbol(private let from: String, private let to: String) {}

    public override func rewrite(node: SyntaxTreeNode): SyntaxTreeNode {
        if (let Some(ref) <- (node as SymbolRef)) {
            if (ref.name == from) {
                return SymbolRef(to, [])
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
        let result = RenameSymbol("M", "N").walk(expr)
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
    func fragmentAcceptsTrailingSeparators(): Unit {
        for (refresh in [true, false]) {
            for (suffix in [";;", ";\n;\n;"]) {
                let ref = parseTokens(cangjieLex("Foo<Int64>" + suffix), refreshPos: refresh).node.getOrThrow()
                @Expect(ref is SymbolRef)
                @Expect(ref.toString(), if (refresh) { "Foo < Int64 >" } else { "Foo<Int64>" })
                let wildcard = parseTokens(cangjieLex("_" + suffix), refreshPos: refresh).node.getOrThrow()
                @Expect(wildcard is WildcardPattern)
                @Expect(wildcard.toString(), "_")
            }
            @ExpectThrows[UnsupportedException](parseTokens(cangjieLex("Foo<Int64>;;x"), refreshPos: refresh))
        }
    }

    @TestCase
    func runeTokensKeepTheirQuotes(): Unit {
        for (text in ["r\"'\"", "r\"a\"", "r'a'"]) {
            for (refresh in [true, false]) {
                let result = parseTokens(cangjieLex(text), refreshPos: refresh)
                @Expect(result.diags.size, 0)
                @Expect(result.node.getOrThrow().toString(), text)
            }
        }
    }

    @TestCase
    func asmOptionsAreOrdinaryCallArguments(): Unit {
        for (text in ["asm(\"nop\", options(nostack))", "asm(\"\${name}\", options(nostack),)"]) {
            for (result in [parseText(text), parseTokens(cangjieLex(text), refreshPos: false)]) {
                @Expect(result.diags.size, 0)
                let call = (result.node.getOrThrow() as CallExpr).getOrThrow()
                @Expect(call.callee.toString(), "asm")
                @Assert(call.arguments.size, 2)
                @Expect(call.arguments[1].value is CallExpr)
                @Expect(call.arguments[1].value.toString(), "options(nostack)")
                @Expect(call.toString(), text)
            }
        }
    }

    @TestCase
    func separatedGenericClosersPreservePositions(): Unit {
        let text = "foo<Bar<Baz> > (x)"
        let result = parseTokens(cangjieLex(text), refreshPos: false)
        let call = (result.node.getOrThrow() as CallExpr).getOrThrow()
        @Expect(call.toString(), text)
        @Expect(call.callee.nodePos.endColumn, 15)
        @Expect(RenameSymbol("x", "z").walk(call).toString(), "foo<Bar<Baz> > (z)")
    }

    @TestCase
    func splitOperatorRequiresOriginalAdjacency(): Unit {
        for (refresh in [false, true]) {
            let result = parseTokens(cangjieLex("x > = y"), refreshPos: refresh)
            @Expect(result.node.isNone())
            @Expect(result.diags.size, 1)
            @Expect(parseTokens(cangjieLex("x >= y"), refreshPos: refresh).node.getOrThrow().toString(), "x >= y")
        }
    }

    @TestCase
    func illegalTokenIsNotAnIdentifier(): Unit {
        let tokens = Tokens([Token(TokenKind.ILLEGAL, "x").addPosition(7, 3, 5)])
        @ExpectThrows[UnsupportedException](parseTokens(tokens, refreshPos: false))
    }

    @TestCase
    func fragmentSkipsLeadingSemicolons(): Unit {
        for ((text, expected) in [(";x", "x"), (";;let y = x", "let y = x")]) {
            @Expect(parseText(text).node.getOrThrow().toString(), expected)
            @Expect(parseTokens(cangjieLex(text)).node.getOrThrow().toString(), expected)
        }
    }

    @TestCase
    func symbolRefRejectsReservedName(): Unit {
        @ExpectThrows[IllegalArgumentException](SymbolRef("exclave", []))
        @Expect(SymbolRef("`exclave`", []).toString(), "`exclave`")
    }

    @TestCase
    func localModeDeclarationPrefix(): Unit {
        let text = "@~local func f() {}"
        let decl = (parseText(text).node.getOrThrow() as FuncDecl).getOrThrow()
        @Expect(decl.toString(), text)
        @Expect(decl.modifiers.size, 0)
        @Expect(parseTokens(decl.toTokens(), refreshPos: false).node.getOrThrow().toString(), text)
    }

    @TestCase
    func localModeTypeAndCall(): Unit {
        let text = "func f(x: T@~local) { g(x)@~local }"
        let decl = parseText(text).node.getOrThrow()
        @Expect(decl.toString(), text)
        @Expect(RenameSymbol("g", "h").walk(decl).toString(), "func f(x: T@~local) { h(x)@~local }")
        @Expect(parseTokens(cangjieLex(text), refreshPos: false).node.getOrThrow().toString(), text)
        for (fragment in ["x@~local", "f() @~local", "let x: ?T@~local = y"]) {
            @Expect(parseText(fragment).node.getOrThrow().toString(), fragment)
        }
    }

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

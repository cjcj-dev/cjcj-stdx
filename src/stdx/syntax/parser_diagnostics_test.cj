/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2026. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.ast.cangjieLex
import std.collection.ArrayList
import std.fs.*
import std.unittest.*
import std.unittest.testmacro.*

private func describe(diagnostics: Array<Diagnostic>): Array<String> {
    let lines = ArrayList<String>()
    for (diagnostic in diagnostics) {
        let message = match (diagnostic.diagInfo) {
            case Error(text, _) => text
            case Warning(text, _) => text
            case _ => ""
        }
        let pos = diagnostic.codePos
        lines.add("${pos.beginLine}:${pos.beginColumn}-${pos.endLine}:${pos.endColumn} ${message}")
    }
    lines.toArray()
}

private func problemsOf(text: String): Array<String> {
    let (node, diagnostics) = Parser.parseText(text)
    @Expect(node.isNone())
    describe(diagnostics)
}

private func textOf(text: String): String {
    let (node, diagnostics) = Parser.parseText(text)
    @Expect(describe(diagnostics), Array<String>())
    node.getOrThrow().toString()
}

@Test
class ParserDiagnosticsTest {
    private func expectInvalidExpression(text: String): Unit {
        for (result in [parseText(text), parseTokens(cangjieLex(text))]) {
            @Expect(result.node.isNone())
            @Expect(result.diags.size, 1)
        }
    }

    @TestCase
    func primitiveTypesCannotStandAloneAsExpressions(): Unit {
        for (text in ["Int64", "let x = Int64", "let x = Int64 + 1", "f(Bool)", "(Int64) -> Int64",
            "Int64()", "Int64(1, 2)", "\"\${Int64}\""]) {
            expectInvalidExpression(text)
        }
        @Expect(problemsOf("let x = Int64"), ["1:9-1:14 expected expression after '=', found keyword 'Int64'"])
    }

    @TestCase
    func valueArrayExpressionsRequireConstruction(): Unit {
        for (text in ["VArray<Int64, $3>", "f(VArray<Int64, $3>)", "VArray<Int64, $3>.size"]) {
            expectInvalidExpression(text)
        }
        @Expect(problemsOf("VArray<Int64, $3>.size"), ["1:18-1:19 expected '(', found '.'"])
    }

    @TestCase
    func invalidArrayInitializerInFileAndPackage(): Unit {
        let dir = Directory.createTemp(".")
        try {
            let path = dir.join("sample.cj")
            File.writeTo(path, "let x = VArray<Int64, $3>".toArray())
            let file = parseFile(path.toString())
            let pkg = parsePackage(dir.toString())
            @Expect(file.node.isNone())
            @Expect(file.diags.size, 1)
            @Expect(pkg.node.isNone())
            @Expect(describe(pkg.diags), describe(file.diags))
        } finally {
            remove(dir, recursive: true)
        }
    }

    @TestCase
    func asmOperandsAreNotCallArguments(): Unit {
        for (text in ["asm(\"nop\", in(reg) x)", "asm(\"nop\", options(Int64))",
            "asm(\"nop\", options(VArray<Int64, $3>))"]) {
            expectInvalidExpression(text)
        }
        @Expect(problemsOf("asm(\"nop\", in(reg) x)"), ["1:12-1:14 expected expression after ',', found keyword 'in'"])
    }

    @TestCase
    func malformedInterpolation(): Unit {
        for (text in ["\"\${x", "\"\${", "\"\${x}"]) {
            let result = parseText(text)
            @Expect(result.node.isNone())
            @Expect(!result.diags.isEmpty())
        }
    }

    @TestCase
    func fileAndPackagePreserveModesAndRecoverFromMissingBrace(): Unit {
        let dir = Directory.createTemp(".")
        try {
            let path = dir.join("sample.cj")
            let text = "package sample\nfunc f(x: T@~local) { g(x)@~local }"
            File.writeTo(path, text.toArray())
            @Expect(parseFile(path.toString()).node.getOrThrow().toString(), text)
            @Expect(parsePackage(dir.toString()).node.getOrThrow().toString().endsWith(text), true)
            File.writeTo(path, "package sample\nlet text = \"\${x\n".toArray())
            let file = parseFile(path.toString())
            let pkg = parsePackage(dir.toString())
            @Expect(file.node.isNone())
            @Expect(!file.diags.isEmpty())
            @Expect(pkg.node.isNone())
            @Expect(describe(pkg.diags), describe(file.diags))
        } finally {
            remove(dir, recursive: true)
        }
    }

    @TestCase
    func missingDigitBeforeUnicode(): Unit {
        @Expect(problemsOf("0x名"), ["1:3-1:4 expected digit, found '名'"])
    }

    @TestCase
    func unterminatedUnicodeString(): Unit {
        @Expect(problemsOf("\"名"), ["1:1-1:6 unterminated single-line string"])
    }

    @TestCase
    func interpolationReportsClosingBraceOnce(): Unit {
        @Expect(problemsOf("\"\${x + }\""), ["1:8-1:9 expected expression after '+', found '}'"])
    }

    @TestCase
    func numberFollowedByFractionIsRejected(): Unit {
        @Expect(problemsOf("a.0.1\n"), ["1:4-1:6 unknown suffix '.1' for number literal"])
        @Expect(problemsOf("a.0.1.2\n"), ["1:4-1:8 unknown suffix '.1.2' for number literal"])
        @Expect(problemsOf("1.0.1\n"), ["1:4-1:6 unknown suffix '.1' for number literal"])
        @Expect(textOf("1.0\n"), "1.0")
        @Expect(textOf("1..5\n"), "1..5")
        @Expect(textOf("1.foo\n"), "1.foo")
    }

    @TestCase
    func memberAccessNamesTheMissingMember(): Unit {
        @Expect(problemsOf("a. 0.1\n"),
            ["1:4-1:7 expected a member name after '.' in qualified name, found literal '0.1'"])
    }

    @TestCase
    func exclaveNeedsBlockInFragment(): Unit {
        @Expect(problemsOf("exclave func f()\n"), ["1:9-1:13 expected '{', found keyword 'func'"])
        @Expect(problemsOf("exclave a\n"), ["1:9-1:10 expected '{', found 'a'"])
        @Expect(problemsOf("let exclave = 1\n"),
            ["1:5-1:12 expected identifier or pattern after 'let', found 'exclave'"])
        @ExpectThrows[UnsupportedException](Parser.parseText("func g() { exclave { 1 } }\n"))
    }

    /* The lexer behind Tokens knows no such keyword and hands it out as an identifier. */
    @TestCase
    func exclaveTokenIsAnIdentifier(): Unit {
        for (refreshPos in [true, false]) {
            let (node, diagnostics) = Parser.parseTokens(cangjieLex("exclave(1)"), refreshPos)
            @Expect(describe(diagnostics), Array<String>())
            @Expect(node.isSome())
        }
    }

    @TestCase
    func exclaveModifiesDeclarationsInBodies(): Unit {
        for (text in ["func g() { exclave func h() {} }\n", "class A { exclave func f() {} }\n"]) {
            let (node, diagnostics) = Parser.parseText(text)
            @Expect(node.isSome())
            @Expect(diagnostics.size, 0)
        }
        @Expect(problemsOf("func g() { exclave a }\n"),
            ["1:20-1:21 expected declaration, found 'a'",
                "1:22-1:23 expected expression or declaration, found '}'"])
    }

    @TestCase
    func localityQualifierMayFollowCallOrType(): Unit {
        for (text in ["func f() { let x = g(1) @local! }\n", "func f(x: Int64 @local?) {}\n"]) {
            let (node, diagnostics) = Parser.parseText(text)
            @Expect(node.isSome())
            @Expect(diagnostics.size, 0)
        }
    }

    @TestCase
    func brokenVariableDiscardsItsLine(): Unit {
        @Expect(problemsOf("func f() {\n    let = 3\n}\n"),
            ["2:9-2:10 expected identifier or pattern after 'let', found '='"])
    }

    @TestCase
    func lambdaWithoutArrowStillChecksItsBody(): Unit {
        @Expect(problemsOf("{ (a, b) => a }\n"),
            ["1:3-1:4 expected '=>' in lambda expression, found '('",
                "1:10-1:12 expected ';' or '<NL>', found '=>'",
                "1:15-1:16 expected expression or declaration, found '}'"])
        @Expect(problemsOf("{ (a, b) => a\nb }\n"),
            ["1:3-1:4 expected '=>' in lambda expression, found '('",
                "1:10-1:12 expected ';' or '<NL>', found '=>'"])
        @Expect(problemsOf("{ a }\n"), ["1:3-1:4 expected '=>' in lambda expression, found 'a'"])
    }

    @TestCase
    func unterminatedStringEndsOnItsLine(): Unit {
        @Expect(problemsOf("\"abc\n"), ["1:1-1:6 unterminated single-line string"])
        @Expect(problemsOf("J\"abc\n"), ["1:2-1:7 unterminated single-line string"])
        let note = "consider using multi-line string if you intended to include '\\n' in string"
        for ((text, noted) in [("\"abc\n", true), ("J\"abc\n", false)]) {
            match (Parser.parseText(text)[1][0].diagInfo) {
                case Error(_, hint) => @Expect(hint.contains(note), noted)
                case _ => @Fail("Expected an error")
            }
        }
    }

    @TestCase
    func overflowAnnotationNeedsLambdaOrDeclaration(): Unit {
        @Expect(problemsOf("@OverflowWrapping a + b\n"),
            ["1:1-1:18 unexpected annotation '@OverflowWrapping' on a",
                "1:19-1:20 expected declaration, found 'a'"])
        @Expect(problemsOf("@Deprecated a\n"), ["1:13-1:14 expected declaration, found 'a'"])
        let (node, diagnostics) = Parser.parseText("@OverflowWrapping { => 1 }\n")
        @Expect(node.isSome())
        @Expect(diagnostics.size, 0)
    }

    @TestCase
    func missingParameterNamesTheSeparatorBeforeIt(): Unit {
        @Expect(problemsOf("func f(a: Int, { }\n"),
            ["1:15-1:16 unclosed delimiter: '('",
                "1:16-1:17 expected a argument name after ',' in parameter list, found '{'"])
    }

    @TestCase
    func oneErrorIsReportedPerRange(): Unit {
        let tokens = cangjieLex("func f( { }")
        let missing = "expected a argument name after '(' in parameter list, found '{'"
        let (_, refreshed) = Parser.parseTokens(tokens, true)
        @Expect(describe(refreshed), ["1:8-1:9 ${missing}"])
        let (_, original) = Parser.parseTokens(tokens, false)
        @Expect(describe(original), ["1:8-1:9 unclosed delimiter: '('", "1:9-1:10 ${missing}"])
    }

    @TestCase
    func compositeBackquotedNameIsNotAnIdentifier(): Unit {
        @Expect(problemsOf("`if` + `a b`\n"), ["1:8-1:13 expected expression after '+', found '`b`'"])
        let (node, diagnostics) = Parser.parseTokens(cangjieLex("`if` + `a b`"), false)
        @Expect(node.isNone())
        @Expect(describe(diagnostics), ["1:8-1:11 expected expression after '+', found '`b`'"])
    }

    @TestCase
    func byteRuneTokenIsReportedAsUnsupported(): Unit {
        for (refreshPos in [true, false]) {
            try {
                Parser.parseTokens(cangjieLex("b'a'"), refreshPos)
                @Fail("Expected an exception")
            } catch (e: UnsupportedException) {
                @Expect(e.message, "Rune Byte literal is not currently supported.")
            }
        }
    }

    @TestCase
    func multibyteUtf8AfterPunctuationAndUnknownSymbol(): Unit {
        @Expect(textOf("(名)\n"), "(名)")
        @Expect(textOf("[中]\n"), "[中]")
        @Expect(textOf("a==名\n"), "a==名")
        @Expect(problemsOf("(名"), ["1:5-1:6 unclosed delimiter: '('"])
        @Expect(problemsOf("€"), ["1:1-1:2 unknown start of token: '€'"])
    }

    @TestCase
    func wildcardIsNotAnExpression(): Unit {
        for (text in ["_.x", "_.x.y", "_.x()", "_.x = 3", "_[0]", "_()", "_ + 1", "_ += 1", "(_).x"]) {
            let start = if (text.startsWith("(")) { 2 } else { 1 }
            @Expect(problemsOf(text), ["1:${start}-1:${start + 1} unexpected '_' wildcard"])
            let column = start + 11
            @Expect(problemsOf("func f() { ${text} }"), ["1:${column}-1:${column + 1} unexpected '_' wildcard"])
        }
        @Expect(problemsOf("f(_)"), ["1:3-1:4 unexpected '_' wildcard"])
        @Expect(problemsOf("let a = _"), ["1:9-1:10 unexpected '_' wildcard"])
        @Expect(problemsOf("func f() { return _ }"), ["1:19-1:20 unexpected '_' wildcard"])
        @Expect(problemsOf("match { case _ + 1 => 1 }"), ["1:14-1:15 unexpected '_' wildcard"])
        @Expect(problemsOf("_.x + _.y"),
            ["1:1-1:2 unexpected '_' wildcard", "1:7-1:8 unexpected '_' wildcard"])
        for (text in ["_.0", "_ { 1 }"]) {
            let result = parseText(text)
            @Expect(result.node.isNone())
            @Expect(describe(result.diags), ["1:1-1:2 unexpected '_' wildcard"])
        }
    }

    @TestCase
    func wildcardIsAnAssignmentTargetAndPattern(): Unit {
        for (text in ["_ = 1", "(_, a) = (1, 2)", "let _ = 1", "f(_ = 1)", "match (a) { case _ => 1 }",
            "match { case a => 1 case _ => 2 }", "_", "(_, a)"]) {
            @Expect(textOf(text), text)
        }
        for (text in ["_", "(_, a)"]) {
            let result = parseText(text)
            @Expect(describe(result.diags), Array<String>())
            @Expect(result.node.getOrThrow().toString(), text)
        }
        @Expect(textOf("func f() { _ = a.x }"), "func f() { _ = a.x }")
    }
}

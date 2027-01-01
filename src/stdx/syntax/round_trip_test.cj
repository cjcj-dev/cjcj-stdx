/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2026. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.ast.{Token, TokenKind, Tokens}
import std.collection.ArrayList
import std.fs.*
import std.unittest.*
import std.unittest.testmacro.*

private func textOf(source: String): String {
    let (node, problems) = ParserImpl("").parseText(source)
    @Expect(problems.size, 0)
    (node ?? throw IllegalStateException("no node for: ${source}")).toString()
}

private func messagesOf(source: String): ArrayList<String> {
    let (node, problems) = ParserImpl("").parseText(source)
    @Expect(node.isNone())
    let messages = ArrayList<String>()
    for (problem in problems) {
        match (problem.diagInfo) {
            case DiagnosticInfo.Error(message, _) => messages.add(message)
            case _ => ()
        }
    }
    messages
}

@Test
class ParserRoundTripTest {
    @TestCase
    func expressionsRoundTrip(): Unit {
        let sources = ["1", "-1", "- a", "!a && b || c", "a ?? b ?? c", "a |> f ~> g", "0..10", "0..=10:2", "a is Int64",
            "a as ?String", "x = 1", "x += y << 2", "a >>= 1", "a >> 1 >= 3", "a + b * c - d ** e ** f", "i++", "i--",
            "f(1, b: 2, inout c)", "f<Int64>(x)", "a.b<String, Int8>.c(1)[2, 3]", "a?.b?[1]?(3)", "a?.b = 3", "()",
            "(a)", "[1, 2, 3]", "[]", "VArray<Int64, $3>(repeat: 0)", "true", "1.5e3f32", "0xFFu8", "{ => 1 }",
            "{ x: Int64, y => x + y }", "{ x =>\n    let z = x\n    z\n}", "f { 1 }", "a.map { it => it }.filter { true }",
            "if (a) { 1 } else if (b) { 2 } else { 3 }", "if (let Some(x) <- y && x > 1) { x }",
            "if (let A | B <- y) { }",
            "if (a && (b || let Some(x) <- y)) { x }", "match { case a > b => 1 case _ => 2 }", "while (let Some(x) <- y) { continue }",
            "do { x } while (a < 3)", "for (i in 0..3) { print(i) }", "for ((a, b) in xs where a > b) { }",
            "try { a() } catch (e: A | B) { b } catch (_) { c } finally { d }", "try (r = open(), s = o()) { a }",
            "throw Exception(1)", "return", "return a", "spawn { a }", "spawn(ctx) { a }", "synchronized(m) { a }",
            "unsafe { a }", "Int64(3)", "Int64.Max", "this.x", "super.f()", "a[1..]", "a[..3]", "_ = f()",
            "x is (Int64, String)", "-2 ** 2"]
        for (source in sources) {
            @Expect(textOf(source), source)
        }
    }

    @TestCase
    func literalsRoundTrip(): Unit {
        for (source in ["\"hello \${name} and \${a + b} end\"", "'single'", "r'c'", "\"\"\"\nmulti \${x}\nline\"\"\"",
            "##\"raw \"# text\"##", "\"esc \\n \\u{4f60}\""]) {
            @Expect(textOf(source), source)
        }
    }

    @TestCase
    func patternsRoundTrip(): Unit {
        let source = """
match (x) {
    case Some(v) where v > 1 => v
    case x: Int64 => x
    case _: String => 0
    case (a, b) => a
    case A.B(c, _) => c
    case 1 | -1 => 1
    case "s" => 3
    case None => 2
}"""
        @Expect(textOf(source), source)
    }

    @TestCase
    func localityHasNoNode(): Unit {
        @Expect(textOf("let v: Int64 @local! = 1"), "let v: Int64 = 1")
        @Expect(textOf("func f(s: String @local!): Int64 @local! { 1 }"), "func f(s: String): Int64 { 1 }")
    }

    @TestCase
    func terminatorsBecomeWhitespace(): Unit {
        @Expect(textOf("{ x => let z = x; z }"), "{ x => let z = x  z }")
    }

    @TestCase
    func declarationsRoundTrip(): Unit {
        let sources = ["let a: Int64 = 1", "public static const A = 1", "var (a, b) = (1, 2)", "let _ = f()",
            "func f(): Unit { }", "public func g<T, U>(a: T, b!: U = 1): ?T where T <: A & B, U <: C { a }",
            "operator func +(r: A): A { r }", "operator func [](i: Int64, value!: A): Unit { }",
            "operator func ()(): A { a }", "main(args: Array<String>) { 0 }", "class A { }",
            "abstract sealed class B { func f(): Unit }", "interface I <: J & K {\n    func f(): Unit\n    prop x: Int64\n}",
            "struct S {\n    let x = 1\n    mut func f() { x }\n}", "enum E { A | B(Int64) | C(Int64, String) }",
            "enum E<T> <: I { | A | B(T) | ... }", "type X = Int64", "public type X<T> = Array<T>",
            "extend<T> A<T> <: I<T> & J where T <: K { public func f() { } }", "public macro M(x: Tokens): Tokens { x }",
            "let f: (a: Int64, b: String) -> (Int64) = g", "let t: (Int64, ?String, ??A<B>) = g",
            "let v: VArray<Int8, $5> = g", "let c: CFunc<(Int64) -> Unit> = g",
            "unsafe func f() { }", "@Attribute[a, \"b\"]\nfunc f() { }", "@When[os == \"Linux\" && debug]\nfunc f() { }"]
        for (source in sources) {
            @Expect(textOf(source), source)
        }
    }

    @TestCase
    func membersRoundTrip(): Unit {
        let source = """
public open class A<T> <: B & C<T> where T <: D {
    private let x: Int64 = 1
    public init(x: Int64) { this.x = x }
    static init() { }
    ~init() { }
    public A(let x: Int64, var y!: T = 2) { }
    public mut prop p: Int64 {
        get() { 1 }
        set(v) { }
    }
    func h(): This { this }
}"""
        @Expect(textOf(source), source)
    }

    @TestCase
    func tokensRoundTrip(): Unit {
        let tokens = Tokens([Token(TokenKind.IDENTIFIER, "a"), Token(TokenKind.ADD), Token(TokenKind.IDENTIFIER, "b")])
        let (node, problems) = ParserImpl("").parseTokens(tokens, true)
        @Expect(problems.size, 0)
        @Expect(node.getOrThrow().toString(), "a + b")
    }

    @TestCase
    func fileKeepsCommentsAndBlankLines(): Unit {
        let source = """
// header

package demo.parts // package trail

import std.collection.{ArrayList, HashMap as Map}
public import std.io.*

/** Doc for f */
public func f(a: Int64, b: Int64): Unit { // open
    // body lead
    let x = 1 // x trail

    if (x > 1) { // if open
        g()
    } // if close
    // tail
}

// before class
class A {
    // only comment
}
/* between */ var z = 3

// trailing
"""
        let path = Path("round_trip_sample.cj")
        File.writeTo(path, source.toArray())
        try {
            let (node, problems) = ParserImpl(path.toString()).parseFile()
            @Expect(problems.size, 0)
            let text = node.getOrThrow().toString()
            @Expect(text.trimAscii(), source.trimAscii())
        } finally {
            remove(path)
        }
    }
}

@Test
class ParserRecoveryTest {
    @TestCase
    func problemsNameTheMissingPart(): Unit {
        @Expect(messagesOf("(a")[0], "unclosed delimiter: '('")
        @Expect(messagesOf("1 + * 2")[0], "expected expression after '+', found '*'")
        @Expect(messagesOf("a +")[0], "expected expression after '+', found '<EOF>'")
        @Expect(messagesOf("if a { }")[0], "expected '(' after 'if', found 'a'")
        @Expect(messagesOf("class { }")[0], "expected a class name after keyword 'class', found '{'")
        @Expect(messagesOf("a == b != c")[0], "equality operators cannot be chained")
        @Expect(messagesOf("a = b = c")[0], "assignment operators cannot be chained")
        @Expect(messagesOf("let a")[0], "variable declaration 'a' needs either type or initializer")
        @Expect(messagesOf("\"abc")[0], "unterminated single-line string")
    }

    @TestCase
    func parsingContinuesAfterAProblem(): Unit {
        let messages = messagesOf("class A {\n    let = 1\n    func () { }\n    let b = 2\n}")
        @Expect(messages.size, 2)
        @Expect(messages[0], "expected identifier or pattern after 'let', found '='")
        @Expect(messages[1], "expected a func name after keyword 'func', found '('")
    }

    @TestCase
    func excerptPointsAtTheProblem(): Unit {
        let path = Path("recovery_sample.cj")
        File.writeTo(path, "package a\nlet = 3\n".toArray())
        try {
            let (node, problems) = ParserImpl(path.toString()).parseFile()
            @Expect(node.isNone())
            @Expect(problems.size, 1)
            @Expect(problems[0].codePos.beginLine, 2)
            @Expect(problems[0].codePos.beginColumn, 5)
        } finally {
            remove(path)
        }
    }
}

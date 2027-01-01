/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

public import std.ast.{Tokens, Token, TokenKind}
import std.collection.*
import std.fs.*

class ParserImpl {
    ParserImpl(private let filePath: String) {}

    func parseFile(): (?SyntaxNodeImpl, Array<Diagnostic>) {
        let text = try {
            String.fromUtf8(File.readFrom(filePath))
        } catch (_: Exception) {
            throw IllegalArgumentException("Failed to parse file.")
        }
        let sink = DiagnosticSink()
        let parser = SyntaxParser.ofText(text, ParsePosition(1, 1), sink)
        let file = parser.parseSourceFile()
        let lines = text.replace("\r\n", "\n").split("\n")
        file.filePath = filePath
        file.fileName = fileNameOf(filePath)
        file.node.filePath = filePath
        if (sink.hasError) {
            return (None, exportProblems(sink, lines))
        }
        CommentAttacher(parser.tokens).attachToFile(file)
        (SyntaxTreeEmitter.translate(file), exportProblems(sink, lines))
    }

    func getPreChildren(text: String): Array<SyntaxNodeImpl> {
        let builder = SyntaxNodeBuilder()
        let preChildren = ArrayList<SyntaxNodeImpl>()
        var cnt = 0
        // normalize NewLine to eliminate platform differences
        let tmpText = text.replace("\r\n", "\n")
        for (i in 0..tmpText.size) {
            let cur = tmpText[i]
            // whitespace ended
            if (cur != b'\n' && cur != b' ' && cur != b'\t') {
                break
            }
            // cnt increase
            if (cnt == 0 || tmpText[i - 1] == cur) {
                cnt += 1
            }
            // cnt downto 0, add current whitespace to array
            if (i == tmpText.size - 1 || tmpText[i + 1] != cur) {
                if (cur == b'\n') {
                    preChildren.add(builder.buildNewline(cnt))
                } else if (cur == b'\t') {
                    preChildren.add(builder.buildTab(cnt))
                } else {
                    preChildren.add(builder.buildSpace(cnt))
                }
                cnt = 0
            }
        }
        return preChildren.toArray()
    }

    func parseText(text: String): (?SyntaxNodeImpl, Array<Diagnostic>) {
        let sink = DiagnosticSink()
        let parser = SyntaxParser.ofText(text, ParsePosition(1, 1), sink)
        let parsed = parser.parseFragment()
        let problems = exportProblems(sink, [])
        if (sink.hasError) {
            return (None, problems)
        }
        let node = match (parsed) {
            case Some(value) => value
            case None =>
                if (problems.isEmpty()) {
                    throw IllegalArgumentException("Failed to parse text.")
                }
                return (None, problems)
        }
        CommentAttacher(parser.tokens).attachToNode(node)
        (SyntaxTreeEmitter.translate(node, preChildren: getPreChildren(text)), problems)
    }

    func parseTokens(tokens: Tokens, refreshPos: Bool): (?SyntaxNodeImpl, Array<Diagnostic>) {
        if (tokens.size == 0) {
            throw IllegalMemoryException("The input token list is empty.")
        }
        let sink = DiagnosticSink()
        let parser = SyntaxParser(lexTokens(tokens, refreshPos, sink), sink)
        let parsed = parser.parseFragment()
        let problems = exportProblems(sink, [])
        if (sink.hasError) {
            return (None, problems)
        }
        let node = match (parsed) {
            case Some(value) => value
            case None =>
                if (problems.isEmpty() && !parser.atEnd()) {
                    throw UnsupportedException("Unsupported node type.")
                }
                return (None, problems)
        }
        if (!parser.atEnd()) {
            throw UnsupportedException("The current version does not support parsing more than one node.")
        }
        CommentAttacher(parser.tokens).attachToNode(node)
        (SyntaxTreeEmitter.translate(node), problems)
    }

    private static func fileNameOf(path: String): String {
        let segments = path.split(SEPARATOR)
        if (segments.size > 0) {
            segments[segments.size - 1]
        } else {
            ""
        }
    }

    private func exportProblems(sink: DiagnosticSink, lines: Array<String>): Array<Diagnostic> {
        let fileInfo = FileInfos(fileNameOf(filePath), filePath)
        let result = ArrayList<Diagnostic>()
        for (problem in sink.problems()) {
            let range = CodePositionRange(CodePosition(problem.begin.line, problem.begin.column, fileInfo),
                CodePosition(problem.end.line, problem.end.column, fileInfo))
            let hint = problem.render(filePath, lines)
            let info = if (problem.isError) {
                DiagnosticInfo.Error(problem.message, hint)
            } else {
                DiagnosticInfo.Warning(problem.message, hint)
            }
            result.add(Diagnostic(range, info))
        }
        result.toArray()
    }
}

// Extract all non-null elements from an Array<Option<T>>
func getElements<T>(nodes: Array<Option<T>>): Array<T> {
    let elements = ArrayList<T>()
    for (node in nodes) {
        if (let Some(element) <- node) {
            elements.add(element)
        }
    }
    return elements.toArray()
}

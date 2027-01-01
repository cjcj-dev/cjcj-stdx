/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import std.collection.*
import std.sort.*

/* A second source range that explains a problem, such as the bracket left open. */
struct RelatedRange {
    RelatedRange(let begin: ParsePosition, let end: ParsePosition, let text: String) {}
}

class ParseProblem {
    ParseProblem(let isError: Bool, let begin: ParsePosition, let end: ParsePosition, let message: String,
        let hint: String, let related: ?RelatedRange, let note!: String = "") {}

    /* The location, followed by an annotated excerpt of the line when the source lines are known. */
    func render(path: String, lines: Array<String>): String {
        let header = " ==> ${path}:${begin.line}:${begin.column}:\n"
        let footer = if (note.isEmpty()) {
            "\n"
        } else {
            "  # note: ${note}\n\n"
        }
        let row = Int64(begin.line) - 1
        if (row < 0 || row >= lines.size) {
            return header + footer
        }
        let number = begin.line.toString()
        let gutter = " " * (number.size + 1) + "| "
        let result = StringBuilder(header)
        result.append("${gutter}\n${number} | ${lines[row]}\n${gutter}")
        let first = Int64(begin.column) - 1
        let width = if (end.line == begin.line && end.column > begin.column) {
            Int64(end.column - begin.column)
        } else {
            1
        }
        match (related) {
            case Some(other) where other.begin.line == begin.line && other.begin < begin =>
                let start = Int64(other.begin.column) - 1
                let length = Int64(other.end.column - other.begin.column)
                let gap = if (first > start + length) {
                    first - start - length
                } else {
                    0
                }
                result.append(" " * start + "~" * length + " " * gap + "^" * width)
                result.append(" ${hint}\n")
                if (!other.text.isEmpty()) {
                    result.append("${gutter}${" " * start}|\n${gutter}${" " * start}${other.text}\n")
                }
            case Some(other) where other.begin.line == begin.line && end < other.begin && other.begin < other.end =>
                let gap = Int64(other.begin.column - end.column)
                let length = Int64(other.end.column - other.begin.column)
                result.append(" " * first + "^" * width + " " * gap + "~" * length + " ${other.text}\n")
                result.append("${gutter}${" " * first}|\n${gutter}${" " * first}${hint}\n")
            case _ => result.append(" " * first + "^" * width + " ${hint}\n")
        }
        result.append("${gutter}\n${footer}")
        result.toString()
    }
}

/* Collects lexical and grammatical problems. Grammatical ones can be rolled back after a speculative parse. */
class DiagnosticSink {
    private let lexical = ArrayList<ParseProblem>()
    private let grammatical = ArrayList<ParseProblem>()

    func lexError(begin: ParsePosition, end: ParsePosition, message: String, hint: String,
        note!: String = ""): Unit {
        lexical.add(ParseProblem(true, begin, end, message, hint, None, note: note))
    }

    func error(begin: ParsePosition, end: ParsePosition, message: String, hint: String,
        related!: ?RelatedRange = None): Unit {
        grammatical.add(ParseProblem(true, begin, end, message, hint, related))
    }

    func mark(): Int64 {
        grammatical.size
    }

    func rollback(mark: Int64): Unit {
        while (grammatical.size > mark) {
            grammatical.remove(at: grammatical.size - 1)
        }
    }

    prop hasGrammaticalError: Bool {
        get() {
            for (problem in grammatical where problem.isError) {
                return true
            }
            false
        }
    }

    prop hasError: Bool {
        get() {
            for (problem in problems() where problem.isError) {
                return true
            }
            false
        }
    }

    /* Only the first problem reported for a range is kept, so that one mistake does not give several messages. */
    func problems(): ArrayList<ParseProblem> {
        let sorted = ArrayList<ParseProblem>()
        sorted.add(all: grammatical)
        sort(sorted, stable: true, by: {
            a, b => if (a.begin < b.begin) {
                Ordering.LT
            } else if (b.begin < a.begin) {
                Ordering.GT
            } else if (a.end < b.end) {
                Ordering.LT
            } else if (b.end < a.end) {
                Ordering.GT
            } else {
                Ordering.EQ
            }
        })
        let all = ArrayList<ParseProblem>()
        for (problem in sorted) {
            if (let Some(previous) <- all.last && !(previous.begin < problem.begin) && !(previous.end < problem.end)) {
                continue
            }
            all.add(problem)
        }
        all.add(all: lexical)
        all
    }
}

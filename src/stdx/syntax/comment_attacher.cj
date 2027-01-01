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

/* Assigns every comment group of a token stream to the syntax node it documents. */
class CommentAttacher {
    private let groups = ArrayList<ParsedCommentGroup>()
    private let previousToken = ArrayList<Int64>()
    private let followingToken = ArrayList<Int64>()
    private let nodes = ArrayList<CommentAnchor>()
    private let nodeStack = ArrayList<Int64>()

    CommentAttacher(private let tokens: ArrayList<ParsedToken>) {
        collectGroups()
    }

    func attachToNode(node: ParsedNode): Unit {
        nodes.add(CommentAnchor(node))
        attachFrom(0)
    }

    func attachToFile(file: ParsedFile): Unit {
        file.forEachChild {child => collectNodes(child)}
        collectTokens()
        sort(nodes, stable: true, by: {
            a, b => if (a.begin != b.begin) {
                if (a.begin < b.begin) {
                    Ordering.LT
                } else {
                    Ordering.GT
                }
            } else if (a.end == b.end) {
                Ordering.EQ
            } else if (b.end < a.end) {
                Ordering.LT
            } else {
                Ordering.GT
            }
        })
        attachFrom(collectFileGroups(file))
    }

    /* Tokens that do not open a node keep a comment in front of them inside the enclosing node. */
    private func collectTokens(): Unit {
        let starts = HashSet<Int64>()
        for (node in nodes) {
            starts.add((Int64(node.begin.line) << 32) | Int64(node.begin.column))
        }
        for (token in tokens) {
            if (token.kind == TK_NL || token.kind == TK_COMMENT || token.kind == TK_SEMI || token.kind == TK_END) {
                continue
            }
            if (!starts.contains((Int64(token.pos.line) << 32) | Int64(token.pos.column))) {
                nodes.add(CommentAnchor(token.pos))
            }
        }
    }

    private func collectNodes(node: ParsedNode): Unit {
        if (node.begin.isZero) {
            node.forEachChild {child => collectNodes(child)}
            return
        }
        nodes.add(CommentAnchor(node))
        node.forEachChild {child => collectNodes(child)}
    }

    private static func commentKind(text: String): Int8 {
        if (!text.startsWith("/*")) {
            return 0
        }
        if (text.startsWith("/**") && !text.startsWith("/***") && !text.startsWith("/**/")) {
            return 2
        }
        1
    }

    private func collectGroups(): Unit {
        var afterComment = false
        var previousLine: Int32 = 1
        var previousCode = -1
        var awaitingFollower = false
        for (i in 0..tokens.size) {
            let token = tokens[i]
            if (token.kind == TK_NL) {
                continue
            }
            if (token.kind != TK_COMMENT) {
                if (token.kind != TK_SEMI) {
                    previousCode = i
                }
                afterComment = false
                previousLine = token.pos.line
                if (awaitingFollower && token.kind != TK_END) {
                    followingToken[groups.size - 1] = i
                    awaitingFollower = false
                }
                continue
            }
            let distance = token.pos.line - previousLine
            let kind = commentKind(token.value)
            if (afterComment && distance == 0) {
                groups[groups.size - 1].items.add(ParsedComment(kind, token, false))
            } else if (afterComment && distance == 1 && groups[groups.size - 1].items[0].getOrThrow().isLeadLine) {
                groups[groups.size - 1].items.add(ParsedComment(kind, token, true))
            } else {
                let group = ParsedCommentGroup()
                group.items.add(ParsedComment(kind, token, afterComment || distance != 0))
                groups.add(group)
                previousToken.add(previousCode)
                followingToken.add(-1)
                awaitingFollower = true
            }
            afterComment = true
            previousLine = token.pos.line
        }
    }

    private func collectFileGroups(file: ParsedFile): Int64 {
        var first = 0
        for (group in groups) {
            if (!nodes.isEmpty() && group.last.end.line + 1 >= nodes[0].begin.line) {
                break
            }
            file.node.groups.leading.add(group)
            first++
        }
        var endLine: Int32 = 0
        for (node in nodes) {
            if (node.end.line + 1 > endLine) {
                endLine = node.end.line + 1
            }
        }
        while (groups.size > first && groups[groups.size - 1].last.pos.line > endLine) {
            file.node.groups.trailing.add(groups[groups.size - 1], at: 0)
            groups.remove(at: groups.size - 1)
        }
        first
    }

    private func attachFrom(start: Int64): Unit {
        var current = start
        for (i in 0..nodes.size) {
            if (current >= groups.size) {
                break
            }
            current = attachAround(i, current)
        }
    }

    private func outermost(): ParsedNode {
        nodes[nodeStack[nodeStack.size - 1]].node.getOrThrow()
    }

    private func previousBegin(group: Int64): ParsePosition {
        let index = previousToken[group]
        if (index < 0) {
            return ParsePosition()
        }
        tokens[index].pos
    }

    private func trailsNode(group: Int64, node: ParsedNode): Bool {
        let distance = groups[group].first.pos.line - node.end.line
        if (distance == 0) {
            return true
        }
        if (distance == 1) {
            let following = followingToken[group]
            return following < 0 || tokens[following].pos.line - groups[group].last.end.line > 1
        }
        false
    }

    private func hasSiblingAfter(index: Int64, node: ParsedNode): Bool {
        let limit = if (nodeStack.isEmpty()) {
            nodes[nodes.size - 1].end
        } else {
            nodes[nodeStack[nodeStack.size - 1]].end
        }
        for (i in index + 1..nodes.size) {
            if (nodes[i].begin > limit) {
                return false
            }
            if (nodes[i].begin > node.end && nodes[i].begin < limit) {
                return true
            }
        }
        false
    }

    private func attachToOuter(start: Int64): Int64 {
        var outer = outermost()
        nodeStack.remove(at: nodeStack.size - 1)
        while (!nodeStack.isEmpty() && outer.end == outermost().end) {
            outer = outermost()
            nodeStack.remove(at: nodeStack.size - 1)
        }
        for (i in start..groups.size) {
            if (outer.end <= previousBegin(i) || !trailsNode(i, outer)) {
                return i
            }
            outer.node.groups.trailing.add(groups[i])
        }
        groups.size
    }

    private func attachAround(start: Int64, firstGroup: Int64): Int64 {
        var group = firstGroup
        var index = start
        while (group < groups.size) {
            let position = groups[group].first.pos
            let anchor = nodes[index]
            var node = anchor.node
            if (position < anchor.begin) {
                if (let Some(target) <- node) {
                    target.node.groups.leading.add(groups[group])
                } else if (!nodeStack.isEmpty()) {
                    outermost().node.groups.inner.add(groups[group])
                }
            } else if (position < anchor.end) {
                if (index + 1 < nodes.size && nodes[index + 1].begin < anchor.end) {
                    nodeStack.add(index)
                    break
                }
                node?.node.groups.inner.add(groups[group])
            } else {
                if (!nodeStack.isEmpty() && outermost().end < position) {
                    group = attachToOuter(group)
                    break
                }
                if (anchor.end <= previousBegin(group)) {
                    break
                }
                while (node.isNone() && index + 1 < nodes.size && nodes[index].begin < position) {
                    index++
                    node = nodes[index].node
                }
                let target = match (node) {
                    case Some(value) => value
                    case None => break
                }
                if (trailsNode(group, target)) {
                    target.node.groups.trailing.add(groups[group])
                    group++
                    continue
                }
                if (hasSiblingAfter(index, target)) {
                    break
                }
                if (!nodeStack.isEmpty()) {
                    outermost().node.groups.inner.add(groups[group])
                }
            }
            group++
        }
        group
    }
}

/* A syntax node, or a bare token position that only separates comments. */
class CommentAnchor {
    let node: ?ParsedNode
    let begin: ParsePosition
    let end: ParsePosition

    init(node: ParsedNode) {
        this.node = node
        this.begin = node.begin
        this.end = node.end
    }

    init(position: ParsePosition) {
        this.node = None
        this.begin = position
        this.end = position
    }
}

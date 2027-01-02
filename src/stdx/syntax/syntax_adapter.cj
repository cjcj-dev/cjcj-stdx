/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

import cjsyntax.TokenKind as CoreTokenKind

func operatorTokenKind(binary: BinaryOpKind): CoreTokenKind {
    match (binary) {
        case BinaryOpKind.Exp => CoreTokenKind.EXP
        case BinaryOpKind.Mul => CoreTokenKind.MUL
        case BinaryOpKind.Div => CoreTokenKind.DIV
        case BinaryOpKind.Mod => CoreTokenKind.MOD
        case BinaryOpKind.Add => CoreTokenKind.ADD
        case BinaryOpKind.Sub => CoreTokenKind.SUB
        case BinaryOpKind.LShift => CoreTokenKind.LSHIFT
        case BinaryOpKind.RShift => CoreTokenKind.RSHIFT
        case BinaryOpKind.Lt => CoreTokenKind.LT
        case BinaryOpKind.Le => CoreTokenKind.LE
        case BinaryOpKind.Gt => CoreTokenKind.GT
        case BinaryOpKind.Ge => CoreTokenKind.GE
        case BinaryOpKind.Equal => CoreTokenKind.EQUAL
        case BinaryOpKind.NotEq => CoreTokenKind.NOTEQ
        case BinaryOpKind.BitAnd => CoreTokenKind.BITAND
        case BinaryOpKind.BitXor => CoreTokenKind.BITXOR
        case BinaryOpKind.BitOr => CoreTokenKind.BITOR
        case BinaryOpKind.And => CoreTokenKind.AND
        case BinaryOpKind.Or => CoreTokenKind.OR
        case BinaryOpKind.Coalescing => CoreTokenKind.COALESCING
        case BinaryOpKind.Pipeline => CoreTokenKind.PIPELINE
        case BinaryOpKind.Composition => CoreTokenKind.COMPOSITION
        case _ => throw IllegalArgumentException("Invalid binary operator kind.")
    }
}

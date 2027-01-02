/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

package stdx.syntax

// Data shared by every parsed type.
class ParsedTypeBase {
    private let node: ParsedNodeBase

    var commaPos: ParsePosition = ParsePosition()
    var typeParameterName: String = ""
    var colonPos: ParsePosition = ParsePosition()
    var typePos: ParsePosition = ParsePosition()
    var bitAndPos: ParsePosition = ParsePosition()

    init(node: ParsedNodeBase) {
        this.node = node
    }

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }
}

open class ParsedType <: ParsedNode {
    let typeBase: ParsedTypeBase

    init() {
        typeBase = ParsedTypeBase(node)
    }

    prop base: ?ParsedTypeBase {
        get() {
            typeBase
        }
    }
}

// Data shared by every parsed decl.
class ParsedDeclBase {
    private let node: ParsedNodeBase

    var identifier: String = ""
    var identifierPos: ParsePosition = ParsePosition()
    var keywordPos: ParsePosition = ParsePosition()
    var annotations: Array<?ParsedAnnotation> = []
    var modifiers: Array<?ParsedModifier> = []
    var generic: ?ParsedGeneric = None
    var isConst: Bool = false

    init(node: ParsedNodeBase) {
        this.node = node
    }

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }
}

open class ParsedDecl <: ParsedNode {
    let declBase: ParsedDeclBase

    init() {
        declBase = ParsedDeclBase(node)
    }

    prop base: ?ParsedDeclBase {
        get() {
            declBase
        }
    }

    public open override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in declBase.annotations) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        for (item in declBase.modifiers) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- declBase.generic) {
            visit(child)
        }
    }
}

open class ParsedExpr <: ParsedNode {
    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }
}

open class ParsedPattern <: ParsedNode {
    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }
}

class ParsedMatchCase <: ParsedNode {
    var patterns: Array<?ParsedPattern> = []
    var patternguard: ?ParsedExpr = None
    var ifPos: ParsePosition = ParsePosition()
    var arrowPos: ParsePosition = ParsePosition()
    var exprOrDecls: ?ParsedBlock = None
    var bitOrPosVec: Array<ParsePosition> = []

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in patterns) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- patternguard) {
            visit(child)
        }
        if (let Some(child) <- exprOrDecls) {
            visit(child)
        }
    }
}

class ParsedMatchCaseOther <: ParsedNode {
    var matchExpr: ?ParsedExpr = None
    var arrowPos: ParsePosition = ParsePosition()
    var exprOrDecls: ?ParsedBlock = None

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- matchExpr) {
            visit(child)
        }
        if (let Some(child) <- exprOrDecls) {
            visit(child)
        }
    }
}

class ParsedConstPattern <: ParsedPattern {
    var literal: ?ParsedExpr = None
    var operatorCallExpr: ?ParsedCallExpr = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- literal) {
            visit(child)
        }
        if (let Some(child) <- operatorCallExpr) {
            visit(child)
        }
    }
}

class ParsedWildcardPattern <: ParsedPattern {
}

class ParsedVarPattern <: ParsedPattern {
    var varDecl: ?ParsedVarDecl = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- varDecl) {
            visit(child)
        }
    }
}

class ParsedExceptTypePattern <: ParsedPattern {
    var pattern: ?ParsedPattern = None
    var patternPos: ParsePosition = ParsePosition()
    var colonPos: ParsePosition = ParsePosition()
    var types: Array<?ParsedType> = []
    var bitOrPosVec: Array<ParsePosition> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- pattern) {
            visit(child)
        }
        for (item in types) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedCommandTypePattern <: ParsedPattern {
    var pattern: ?ParsedPattern = None
    var patternPos: ParsePosition = ParsePosition()
    var colonPos: ParsePosition = ParsePosition()
    var types: Array<?ParsedType> = []
    var bitOrPosVec: Array<ParsePosition> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- pattern) {
            visit(child)
        }
        for (item in types) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedTypePattern <: ParsedPattern {
    var pattern: ?ParsedPattern = None
    var colonPos: ParsePosition = ParsePosition()
    var typeNode: ?ParsedType = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- pattern) {
            visit(child)
        }
        if (let Some(child) <- typeNode) {
            visit(child)
        }
    }
}

class ParsedEnumPattern <: ParsedPattern {
    var ref: ?ParsedExpr = None
    var leftParenPos: ParsePosition = ParsePosition()
    var patterns: Array<?ParsedPattern> = []
    var rightParenPos: ParsePosition = ParsePosition()
    var commaPosVec: Array<ParsePosition> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- ref) {
            visit(child)
        }
        for (item in patterns) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedVarOrEnumPattern <: ParsedPattern {
    var identifier: String = ""
    var pattern: ?ParsedPattern = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- pattern) {
            visit(child)
        }
    }
}

class ParsedTuplePattern <: ParsedPattern {
    var leftParenPos: ParsePosition = ParsePosition()
    var patterns: Array<?ParsedPattern> = []
    var rightParenPos: ParsePosition = ParsePosition()
    var commaPosVec: Array<ParsePosition> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in patterns) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedBinaryExpr <: ParsedExpr {
    var leftExpr: ?ParsedExpr = None
    var rightExpr: ?ParsedExpr = None
    var operatorKind: UInt16 = 0
    var operatorPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- leftExpr) {
            visit(child)
        }
        if (let Some(child) <- rightExpr) {
            visit(child)
        }
    }
}

class ParsedIsExpr <: ParsedExpr {
    var expr: ?ParsedExpr = None
    var isType: ?ParsedType = None
    var isPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- expr) {
            visit(child)
        }
        if (let Some(child) <- isType) {
            visit(child)
        }
    }
}

class ParsedAsExpr <: ParsedExpr {
    var expr: ?ParsedExpr = None
    var asType: ?ParsedType = None
    var asPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- expr) {
            visit(child)
        }
        if (let Some(child) <- asType) {
            visit(child)
        }
    }
}

class ParsedUnaryExpr <: ParsedExpr {
    var expr: ?ParsedExpr = None
    var operatorKind: UInt16 = 0
    var operatorPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- expr) {
            visit(child)
        }
    }
}

class ParsedWildcardExpr <: ParsedExpr {
    /* Whether the wildcard is an assignment target or a whole 'case' condition, where no value is needed. */
    var isAllowed: Bool = false
}

class ParsedArrayExpr <: ParsedExpr {
    var typeNode: ?ParsedType = None
    var leftParenPos: ParsePosition = ParsePosition()
    var args: Array<?ParsedFuncArg> = []
    var rightParenPos: ParsePosition = ParsePosition()
    var isValueArray: Bool = false

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- typeNode) {
            visit(child)
        }
        for (item in args) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedParenExpr <: ParsedExpr {
    var leftParenPos: ParsePosition = ParsePosition()
    var expr: ?ParsedExpr = None
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- expr) {
            visit(child)
        }
    }
}

class ParsedLitConstExpr <: ParsedExpr {
    var literal: String = ""
    var literalConstKind: UInt16 = 0
    var delimiterNum: UInt16 = 0
    var stringKind: UInt16 = 0
    var isSingleQuote: Bool = false
    var interpol: Array<?ParsedExpr> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in interpol) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedInterpolationExpr <: ParsedExpr {
    var dollarPos: ParsePosition = ParsePosition()
    var block: ?ParsedBlock = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- block) {
            visit(child)
        }
    }
}

class ParsedFuncArg <: ParsedNode {
    var name: String = ""
    var namePos: ParsePosition = ParsePosition()
    var colonPos: ParsePosition = ParsePosition()
    var expr: ?ParsedExpr = None
    var commaPos: ParsePosition = ParsePosition()
    var withInout: Bool = false
    var inoutPos: ParsePosition = ParsePosition()

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- expr) {
            visit(child)
        }
    }
}

class ParsedCallExpr <: ParsedExpr {
    var baseFunc: ?ParsedExpr = None
    var leftParenPos: ParsePosition = ParsePosition()
    var args: Array<?ParsedFuncArg> = []
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- baseFunc) {
            visit(child)
        }
        for (item in args) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedRefExpr <: ParsedExpr {
    var ref: ?ParsedReference = None
    var leftAnglePos: ParsePosition = ParsePosition()
    var typeArguments: Array<?ParsedType> = []
    var rightAnglePos: ParsePosition = ParsePosition()
    var isThis: Bool = false
    var isSuper: Bool = false
    var isQuoteDollar: Bool = false

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in typeArguments) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedReturnExpr <: ParsedExpr {
    var returnPos: ParsePosition = ParsePosition()
    var expr: ?ParsedExpr = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- expr) {
            visit(child)
        }
    }
}

class ParsedAssignExpr <: ParsedExpr {
    var leftValue: ?ParsedExpr = None
    var assignOp: UInt16 = 0
    var assignPos: ParsePosition = ParsePosition()
    var rightExpr: ?ParsedExpr = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- leftValue) {
            visit(child)
        }
        if (let Some(child) <- rightExpr) {
            visit(child)
        }
    }
}

class ParsedMemberAccess <: ParsedExpr {
    var baseExpr: ?ParsedExpr = None
    var dotPos: ParsePosition = ParsePosition()
    var field: String = ""
    var fieldPos: ParsePosition = ParsePosition()
    var leftAnglePos: ParsePosition = ParsePosition()
    var typeArguments: Array<?ParsedType> = []
    var rightAnglePos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- baseExpr) {
            visit(child)
        }
        for (item in typeArguments) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedIfExpr <: ParsedExpr {
    var ifPos: ParsePosition = ParsePosition()
    var condExpr: ?ParsedExpr = None
    var body: ?ParsedBlock = None
    var hasElse: Bool = false
    var elsePos: ParsePosition = ParsePosition()
    var elseBody: ?ParsedExpr = None
    var isElseIf: Bool = false
    var leftParenPos: ParsePosition = ParsePosition()
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- condExpr) {
            visit(child)
        }
        if (let Some(child) <- body) {
            visit(child)
        }
        if (let Some(child) <- elseBody) {
            visit(child)
        }
    }
}

class ParsedLetPatternDestructor <: ParsedExpr {
    var patterns: Array<?ParsedPattern> = []
    var bitOrPosVec: Array<ParsePosition> = []
    var backarrowPos: ParsePosition = ParsePosition()
    var initializer: ?ParsedExpr = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in patterns) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- initializer) {
            visit(child)
        }
    }
}

class ParsedLambdaExpr <: ParsedExpr {
    var body: ?ParsedFuncBody = None
    var mockSupported: Bool = false

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- body) {
            visit(child)
        }
    }
}

class ParsedArrayLit <: ParsedExpr {
    var leftCurlPos: ParsePosition = ParsePosition()
    var children: Array<?ParsedExpr> = []
    var commaPosVec: Array<ParsePosition> = []
    var rightCurlPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in children) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedTupleLit <: ParsedExpr {
    var leftParenPos: ParsePosition = ParsePosition()
    var children: Array<?ParsedExpr> = []
    var commaPosVec: Array<ParsePosition> = []
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in children) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedSubscriptExpr <: ParsedExpr {
    var baseExpr: ?ParsedExpr = None
    var leftSquarePos: ParsePosition = ParsePosition()
    var indexExprs: Array<?ParsedExpr> = []
    var rightSquarePos: ParsePosition = ParsePosition()
    var isTupleAccess: Bool = false
    var commaPosVec: Array<ParsePosition> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- baseExpr) {
            visit(child)
        }
        for (item in indexExprs) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedMatchExpr <: ParsedExpr {
    var matchMode: Bool = false
    var leftParenPos: ParsePosition = ParsePosition()
    var selector: ?ParsedExpr = None
    var rightParenPos: ParsePosition = ParsePosition()
    var leftCurlPos: ParsePosition = ParsePosition()
    var matchCases: Array<?ParsedMatchCase> = []
    var matchCaseOthers: Array<?ParsedMatchCaseOther> = []
    var rightCurlPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- selector) {
            visit(child)
        }
        for (item in matchCases) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        for (item in matchCaseOthers) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedRangeExpr <: ParsedExpr {
    var startExpr: ?ParsedExpr = None
    var rangePos: ParsePosition = ParsePosition()
    var stopExpr: ?ParsedExpr = None
    var colonPos: ParsePosition = ParsePosition()
    var stepExpr: ?ParsedExpr = None
    var isClosed: Bool = false

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- startExpr) {
            visit(child)
        }
        if (let Some(child) <- stopExpr) {
            visit(child)
        }
        if (let Some(child) <- stepExpr) {
            visit(child)
        }
    }
}

class ParsedForInExpr <: ParsedExpr {
    var leftParenPos: ParsePosition = ParsePosition()
    var pattern: ?ParsedPattern = None
    var inPos: ParsePosition = ParsePosition()
    var inExpr: ?ParsedExpr = None
    var rightParenPos: ParsePosition = ParsePosition()
    var ifPos: ParsePosition = ParsePosition()
    var patternGuard: ?ParsedExpr = None
    var body: ?ParsedBlock = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- pattern) {
            visit(child)
        }
        if (let Some(child) <- inExpr) {
            visit(child)
        }
        if (let Some(child) <- patternGuard) {
            visit(child)
        }
        if (let Some(child) <- body) {
            visit(child)
        }
    }
}

class ParsedWhileExpr <: ParsedExpr {
    var whilePos: ParsePosition = ParsePosition()
    var leftParenPos: ParsePosition = ParsePosition()
    var condExpr: ?ParsedExpr = None
    var rightParenPos: ParsePosition = ParsePosition()
    var body: ?ParsedBlock = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- condExpr) {
            visit(child)
        }
        if (let Some(child) <- body) {
            visit(child)
        }
    }
}

class ParsedAdjointExpr <: ParsedExpr {
    var atPos: ParsePosition = ParsePosition()
    var adjointPos: ParsePosition = ParsePosition()
    var leftParenPos: ParsePosition = ParsePosition()
    var diffFuncExpr: ?ParsedExpr = None
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- diffFuncExpr) {
            visit(child)
        }
    }
}

class ParsedGradExpr <: ParsedExpr {
    var atPos: ParsePosition = ParsePosition()
    var gradPos: ParsePosition = ParsePosition()
    var leftParenPos: ParsePosition = ParsePosition()
    var diffFuncExpr: ?ParsedExpr = None
    var inputValExpr: Array<?ParsedExpr> = []
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- diffFuncExpr) {
            visit(child)
        }
        for (item in inputValExpr) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedValWithGradExpr <: ParsedExpr {
    var atPos: ParsePosition = ParsePosition()
    var valWithGradPos: ParsePosition = ParsePosition()
    var leftParenPos: ParsePosition = ParsePosition()
    var diffFuncExpr: ?ParsedExpr = None
    var inputValExpr: Array<?ParsedExpr> = []
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- diffFuncExpr) {
            visit(child)
        }
        for (item in inputValExpr) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedVJPExpr <: ParsedExpr {
    var atPos: ParsePosition = ParsePosition()
    var vjpPos: ParsePosition = ParsePosition()
    var leftParenPos: ParsePosition = ParsePosition()
    var diffFuncExpr: ?ParsedExpr = None
    var inputValExpr: Array<?ParsedExpr> = []
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- diffFuncExpr) {
            visit(child)
        }
        for (item in inputValExpr) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedSpawnExpr <: ParsedExpr {
    var spawnPos: ParsePosition = ParsePosition()
    var taskExpr: ?ParsedExpr = None
    var hasArg: Bool = false
    var spawnArgExpr: ?ParsedExpr = None
    var leftParenPos: ParsePosition = ParsePosition()
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- taskExpr) {
            visit(child)
        }
        if (let Some(child) <- spawnArgExpr) {
            visit(child)
        }
    }
}

class ParsedSynchronizedExpr <: ParsedExpr {
    var syncPos: ParsePosition = ParsePosition()
    var leftParenPos: ParsePosition = ParsePosition()
    var mutexExpr: ?ParsedExpr = None
    var rightParenPos: ParsePosition = ParsePosition()
    var body: ?ParsedBlock = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- mutexExpr) {
            visit(child)
        }
        if (let Some(child) <- body) {
            visit(child)
        }
    }
}

class ParsedTrailingClosureExpr <: ParsedExpr {
    var leftLambda: ParsePosition = ParsePosition()
    var expr: ?ParsedExpr = None
    var lambda: ?ParsedLambdaExpr = None
    var rightLambda: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- expr) {
            visit(child)
        }
        if (let Some(child) <- lambda) {
            visit(child)
        }
    }
}

class ParsedTypeConvExpr <: ParsedExpr {
    var typeNode: ?ParsedType = None
    var leftParenPos: ParsePosition = ParsePosition()
    var expr: ?ParsedExpr = None
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- typeNode) {
            visit(child)
        }
        if (let Some(child) <- expr) {
            visit(child)
        }
    }
}

class ParsedThrowExpr <: ParsedExpr {
    var expr: ?ParsedExpr = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- expr) {
            visit(child)
        }
    }
}

/* Parsed so that its body is checked; the syntax tree has no node for it. */
class ParsedExclaveExpr <: ParsedExpr {
    var body: ?ParsedBlock = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- body) {
            visit(child)
        }
    }
}

class ParsedPerformExpr <: ParsedExpr {
    var expr: ?ParsedExpr = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- expr) {
            visit(child)
        }
    }
}

class ParsedResumeExpr <: ParsedExpr {
    var withPos: ParsePosition = ParsePosition()
    var withExpr: ?ParsedExpr = None
    var throwingPos: ParsePosition = ParsePosition()
    var throwingExpr: ?ParsedExpr = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- withExpr) {
            visit(child)
        }
        if (let Some(child) <- throwingExpr) {
            visit(child)
        }
    }
}

class ParsedHandler <: ParsedNode {
    var handlerPos: ParsePosition = ParsePosition()
    var commandPattern: ?ParsedPattern = None
    var handleBlock: ?ParsedBlock = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- commandPattern) {
            visit(child)
        }
        if (let Some(child) <- handleBlock) {
            visit(child)
        }
    }
}

class ParsedTryExpr <: ParsedExpr {
    var resourceSpec: Array<?ParsedVarDecl> = []
    var isResourceSpec: Bool = false
    var tryBlock: ?ParsedBlock = None
    var catchBlocks: Array<?ParsedBlock> = []
    var catchPatterns: Array<?ParsedPattern> = []
    var finallyPos: ParsePosition = ParsePosition()
    var finallyBlock: ?ParsedBlock = None
    var resourceSpecLparenPos: ParsePosition = ParsePosition()
    var resourceSpecRparenPos: ParsePosition = ParsePosition()
    var resourceSpecCommaPosVec: Array<ParsePosition> = []
    var catchPosVec: Array<ParsePosition> = []
    var catchLeftParenPosVec: Array<ParsePosition> = []
    var catchRightParenPosVec: Array<ParsePosition> = []
    var handlers: Array<?ParsedHandler> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in resourceSpec) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- tryBlock) {
            visit(child)
        }
        for (item in catchBlocks) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        for (item in catchPatterns) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- finallyBlock) {
            visit(child)
        }
        for (item in handlers) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedDoWhileExpr <: ParsedExpr {
    var doPos: ParsePosition = ParsePosition()
    var body: ?ParsedBlock = None
    var whilePos: ParsePosition = ParsePosition()
    var leftParenPos: ParsePosition = ParsePosition()
    var condExpr: ?ParsedExpr = None
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- body) {
            visit(child)
        }
        if (let Some(child) <- condExpr) {
            visit(child)
        }
    }
}

class ParsedIncOrDecExpr <: ParsedExpr {
    var operatorKind: UInt16 = 0
    var operatorPos: ParsePosition = ParsePosition()
    var expr: ?ParsedExpr = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- expr) {
            visit(child)
        }
    }
}

class ParsedOptionalExpr <: ParsedExpr {
    var baseExpr: ?ParsedExpr = None
    var questPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- baseExpr) {
            visit(child)
        }
    }
}

class ParsedOptionalChainExpr <: ParsedExpr {
    var expr: ?ParsedExpr = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- expr) {
            visit(child)
        }
    }
}

class ParsedTokenPart <: ParsedExpr {
    var tokens: Array<?ParsedToken> = []
}

class ParsedQuoteExpr <: ParsedExpr {
    var leftParenPos: ParsePosition = ParsePosition()
    var exprs: Array<?ParsedExpr> = []
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in exprs) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedReference {
    var identifier: String = ""
    var identifierPos: ParsePosition = ParsePosition()
}

class ParsedFuncParamList <: ParsedNode {
    var leftParenPos: ParsePosition = ParsePosition()
    var params: Array<?ParsedFuncParam> = []
    var rightParenPos: ParsePosition = ParsePosition()

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in params) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

open class ParsedFuncParam <: ParsedVarDecl {
    var assignment: ?ParsedExpr = None
    var commaPos: ParsePosition = ParsePosition()
    var isNamedParam: Bool = false
    var isMemberParam: Bool = false
    var notMarkPos: ParsePosition = ParsePosition()
    var hasLetOrVar: Bool = false

    prop baseVar: ?ParsedVarDecl {
        get() {
            this
        }
    }

    prop macroExpandParam: ?ParsedMacroExpandParam {
        get() {
            this as ParsedMacroExpandParam
        }
    }

    public open override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        if (let Some(child) <- assignment) {
            visit(child)
        }
    }
}

class ParsedFuncBody <: ParsedNode {
    var paramList: ?ParsedFuncParamList = None
    var arrowPos: ParsePosition = ParsePosition()
    var colonPos: ParsePosition = ParsePosition()
    var retType: ?ParsedType = None
    var hasBody: Bool = false
    var body: ?ParsedBlock = None
    var generic: ?ParsedGeneric = None

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- paramList) {
            visit(child)
        }
        if (let Some(child) <- retType) {
            visit(child)
        }
        if (let Some(child) <- body) {
            visit(child)
        }
        if (let Some(child) <- generic) {
            visit(child)
        }
    }
}

class ParsedJumpExpr <: ParsedExpr {
    var isBreak: Bool = false
}

class ParsedPrimitiveTypeExpr <: ParsedExpr {
    var kind: UInt16 = 0
}

class ParsedRefType <: ParsedType {
    var ref: ?ParsedReference = None
    var leftAnglePos: ParsePosition = ParsePosition()
    var typeArguments: Array<?ParsedType> = []
    var rightAnglePos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in typeArguments) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedPrimitiveType <: ParsedType {
    var typeStr: String = ""
    var kind: UInt16 = 0
}

class ParsedFuncType <: ParsedType {
    var leftParenPos: ParsePosition = ParsePosition()
    var paramTypes: Array<?ParsedType> = []
    var rightParenPos: ParsePosition = ParsePosition()
    var arrowPos: ParsePosition = ParsePosition()
    var retType: ?ParsedType = None
    var isC: Bool = false

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in paramTypes) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- retType) {
            visit(child)
        }
    }
}

class ParsedThisType <: ParsedType {
}

class ParsedParenType <: ParsedType {
    var leftParenPos: ParsePosition = ParsePosition()
    var typeNode: ?ParsedType = None
    var rightParenPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- typeNode) {
            visit(child)
        }
    }
}

class ParsedQualifiedType <: ParsedType {
    var baseType: ?ParsedType = None
    var dotPos: ParsePosition = ParsePosition()
    var field: String = ""
    var fieldPos: ParsePosition = ParsePosition()
    var leftAnglePos: ParsePosition = ParsePosition()
    var typeArguments: Array<?ParsedType> = []
    var rightAnglePos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- baseType) {
            visit(child)
        }
        for (item in typeArguments) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedOptionType <: ParsedType {
    var componentType: ?ParsedType = None
    var questNum: Int32 = 0
    var questVector: Array<ParsePosition> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- componentType) {
            visit(child)
        }
    }
}

class ParsedTupleType <: ParsedType {
    var fieldTypes: Array<?ParsedType> = []
    var leftParenPos: ParsePosition = ParsePosition()
    var rightParenPos: ParsePosition = ParsePosition()
    var commaPosVector: Array<ParsePosition> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in fieldTypes) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedVArrayType <: ParsedType {
    var varrayPos: ParsePosition = ParsePosition()
    var leftAnglePos: ParsePosition = ParsePosition()
    var typeArgument: ?ParsedType = None
    var constantType: ?ParsedType = None
    var rightAnglePos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- typeArgument) {
            visit(child)
        }
        if (let Some(child) <- constantType) {
            visit(child)
        }
    }
}

class ParsedConstantType <: ParsedType {
    var constantExpr: ?ParsedExpr = None
    var dollarPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- constantExpr) {
            visit(child)
        }
    }
}

open class ParsedVarDecl <: ParsedDecl {
    var typeNode: ?ParsedType = None
    var colonPos: ParsePosition = ParsePosition()
    var initializer: ?ParsedExpr = None
    var assignPos: ParsePosition = ParsePosition()
    var isVar: Bool = false
    var isEnumConstruct: Bool = false
    var emptyKeyword: Bool = false

    public open override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        if (let Some(child) <- typeNode) {
            visit(child)
        }
        if (let Some(child) <- initializer) {
            visit(child)
        }
    }
}

class ParsedVarWithPatternDecl <: ParsedDecl {
    var typeNode: ?ParsedType = None
    var colonPos: ParsePosition = ParsePosition()
    var initializer: ?ParsedExpr = None
    var pattern: ?ParsedPattern = None
    var assignPos: ParsePosition = ParsePosition()
    var isVar: Bool = false

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        if (let Some(child) <- typeNode) {
            visit(child)
        }
        if (let Some(child) <- initializer) {
            visit(child)
        }
        if (let Some(child) <- pattern) {
            visit(child)
        }
    }
}

class ParsedFuncDecl <: ParsedDecl {
    var leftParenPos: ParsePosition = ParsePosition()
    var rightParenPos: ParsePosition = ParsePosition()
    var funcBody: ?ParsedFuncBody = None
    var isSetter: Bool = false
    var isGetter: Bool = false
    var opKind: Int32 = 0
    var isEnumConstruct: Bool = false

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        if (let Some(child) <- funcBody) {
            visit(child)
        }
    }
}

class ParsedMainDecl <: ParsedDecl {
    var funcBody: ?ParsedFuncBody = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        if (let Some(child) <- funcBody) {
            visit(child)
        }
    }
}

class ParsedMacroDecl <: ParsedDecl {
    var funcBody: ?ParsedFuncBody = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        if (let Some(child) <- funcBody) {
            visit(child)
        }
    }
}

class ParsedStructBody <: ParsedNode {
    var leftCurlPos: ParsePosition = ParsePosition()
    var decls: Array<?ParsedDecl> = []
    var rightCurlPos: ParsePosition = ParsePosition()

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in decls) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedStructDecl <: ParsedDecl {
    var body: ?ParsedStructBody = None
    var upperBoundPos: ParsePosition = ParsePosition()
    var superTypes: Array<?ParsedType> = []
    var generic: ?ParsedGeneric = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        if (let Some(child) <- body) {
            visit(child)
        }
        for (item in superTypes) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- generic) {
            visit(child)
        }
    }
}

class ParsedClassBody <: ParsedNode {
    var leftCurlPos: ParsePosition = ParsePosition()
    var decls: Array<?ParsedDecl> = []
    var rightCurlPos: ParsePosition = ParsePosition()

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in decls) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedClassDecl <: ParsedDecl {
    var upperBoundPos: ParsePosition = ParsePosition()
    var superTypes: Array<?ParsedType> = []
    var body: ?ParsedClassBody = None
    var subDecls: Array<?ParsedDecl> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        for (item in superTypes) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- body) {
            visit(child)
        }
        for (item in subDecls) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedInterfaceBody <: ParsedNode {
    var leftCurlPos: ParsePosition = ParsePosition()
    var decls: Array<?ParsedDecl> = []
    var rightCurlPos: ParsePosition = ParsePosition()

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in decls) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedInterfaceDecl <: ParsedDecl {
    var upperBoundPos: ParsePosition = ParsePosition()
    var superTypes: Array<?ParsedType> = []
    var body: ?ParsedInterfaceBody = None
    var subDecls: Array<?ParsedDecl> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        for (item in superTypes) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- body) {
            visit(child)
        }
        for (item in subDecls) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedEnumDecl <: ParsedDecl {
    var hasArguments: Bool = false
    var leftCurlPos: ParsePosition = ParsePosition()
    var constructors: Array<?ParsedDecl> = []
    var bitOrPosVec: Array<ParsePosition> = []
    var members: Array<?ParsedDecl> = []
    var rightCurlPos: ParsePosition = ParsePosition()
    var upperBoundPos: ParsePosition = ParsePosition()
    var superInterfaceTypes: Array<?ParsedType> = []
    var hasEllipsis: Bool = false
    var ellipsisPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        for (item in constructors) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        for (item in members) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        for (item in superInterfaceTypes) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedGenericParamDecl <: ParsedDecl {
    var commaPos: ParsePosition = ParsePosition()
}

class ParsedPrimaryCtorDecl <: ParsedDecl {
    var funcBody: ?ParsedFuncBody = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        if (let Some(child) <- funcBody) {
            visit(child)
        }
    }
}

class ParsedPropDecl <: ParsedVarDecl {
    var leftCurlPos: ParsePosition = ParsePosition()
    var getters: Array<?ParsedFuncDecl> = []
    var setters: Array<?ParsedFuncDecl> = []
    var rightCurlPos: ParsePosition = ParsePosition()

    prop baseVar: ?ParsedVarDecl {
        get() {
            this
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        for (item in getters) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        for (item in setters) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedGenericConstraint <: ParsedNode {
    var wherePos: ParsePosition = ParsePosition()
    var typeNode: ?ParsedRefType = None
    var operatorPos: ParsePosition = ParsePosition()
    var upperBound: Array<?ParsedType> = []
    var bitAndPosVec: Array<ParsePosition> = []
    var commaPos: ParsePosition = ParsePosition()

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- typeNode) {
            visit(child)
        }
        for (item in upperBound) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedGeneric <: ParsedNode {
    var leftAnglePos: ParsePosition = ParsePosition()
    var typeParameters: Array<?ParsedGenericParamDecl> = []
    var rightAnglePos: ParsePosition = ParsePosition()
    var genericConstraints: Array<?ParsedGenericConstraint> = []
    var content: String = ""

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in typeParameters) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        for (item in genericConstraints) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedAnnotation <: ParsedNode {
    var kind: UInt16 = 0
    var identPos: ParsePosition = ParsePosition()
    var identifier: String = ""
    var args: Array<?ParsedFuncArg> = []
    var overflowStrategy: String = ""
    var attrs: Array<?ParsedToken> = []
    var attrCommasPos: Array<ParsePosition> = []
    var condExpr: ?ParsedExpr = None
    var leftSquarePos: ParsePosition = ParsePosition()
    var rightSquarePos: ParsePosition = ParsePosition()
    var isCompileTimeVisible: Bool = false

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in args) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- condExpr) {
            visit(child)
        }
    }
}

class ParsedModifier <: ParsedNode {
    var kind: UInt16 = 0
    var isExplicit: Bool = false

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }
}

class ParsedTypeAliasDecl <: ParsedDecl {
    var assignPos: ParsePosition = ParsePosition()
    var typeNode: ?ParsedType = None
    var generic: ?ParsedGeneric = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        if (let Some(child) <- typeNode) {
            visit(child)
        }
        if (let Some(child) <- generic) {
            visit(child)
        }
    }
}

class ParsedExtendDecl <: ParsedDecl {
    var extendedType: ?ParsedType = None
    var upperBoundPos: ParsePosition = ParsePosition()
    var interfaces: Array<?ParsedType> = []
    var wherePos: ParsePosition = ParsePosition()
    var leftCurlPos: ParsePosition = ParsePosition()
    var members: Array<?ParsedDecl> = []
    var rightCurlPos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        if (let Some(child) <- extendedType) {
            visit(child)
        }
        for (item in interfaces) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        for (item in members) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedBlock <: ParsedExpr {
    var leftCurlPos: ParsePosition = ParsePosition()
    var body: Array<?ParsedNode> = []
    var rightCurlPos: ParsePosition = ParsePosition()
    var isUnsafe: Bool = false
    var unsafePos: ParsePosition = ParsePosition()

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in body) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedMacroInvocation {
    var fullName: String = ""
    var identifier: String = ""
    var identifierPos: ParsePosition = ParsePosition()
    var leftSquarePos: ParsePosition = ParsePosition()
    var rightSquarePos: ParsePosition = ParsePosition()
    var leftParenPos: ParsePosition = ParsePosition()
    var rightParenPos: ParsePosition = ParsePosition()
    var atPos: ParsePosition = ParsePosition()
    var attrs: Array<?ParsedToken> = []
    var args: Array<?ParsedToken> = []
    var decl: ?ParsedDecl = None
    var hasParenthesis: Bool = false
    var isCompileTimeVisible: Bool = false
}

class ParsedMacroExpandExpr <: ParsedExpr {
    var invocation: ?ParsedMacroInvocation = None
    var identifier: String = ""
    var identifierPos: ParsePosition = ParsePosition()
    var annotations: Array<?ParsedAnnotation> = []
    var modifiers: Array<?ParsedModifier> = []

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(call) <- invocation && let Some(child) <- call.decl) {
            visit(child)
        }
        for (item in annotations) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        for (item in modifiers) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedMacroExpandDecl <: ParsedDecl {
    var invocation: ?ParsedMacroInvocation = None

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        super.forEachChild(visit)
        if (let Some(call) <- invocation && let Some(child) <- call.decl) {
            visit(child)
        }
    }
}

class ParsedFile <: ParsedNode {
    var fileName: String = ""
    var filePath: String = ""
    var packageSpec: ?ParsedPackageSpec = None
    var imports: Array<?ParsedImportSpec> = []
    var decls: Array<?ParsedDecl> = []
    var feature: ?ParsedFeaturesDirective = None

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- packageSpec) {
            visit(child)
        }
        for (item in imports) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        for (item in decls) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- feature) {
            visit(child)
        }
    }
}

class ParsedFeatureId <: ParsedNode {
    var identifiers: Array<?String> = []
    var identPoses: Array<ParsePosition> = []
    var dotPoses: Array<ParsePosition> = []

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }
}

class ParsedFeaturesSet <: ParsedNode {
    var lCurlPos: ParsePosition = ParsePosition()
    var content: Array<?ParsedFeatureId> = []
    var commaPoses: Array<ParsePosition> = []
    var rCurlPos: ParsePosition = ParsePosition()

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in content) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedFeaturesDirective <: ParsedNode {
    var annotations: Array<?ParsedAnnotation> = []
    var featuresSet: ?ParsedFeaturesSet = None
    var featuresPos: ParsePosition = ParsePosition()

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in annotations) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
        if (let Some(child) <- featuresSet) {
            visit(child)
        }
    }
}

class ParsedPackageSpec <: ParsedNode {
    var macroPos: ParsePosition = ParsePosition()
    var packagePos: ParsePosition = ParsePosition()
    var prefixPaths: Array<?String> = []
    var prefixPoses: Array<ParsePosition> = []
    var prefixDotPoses: Array<ParsePosition> = []
    var packageName: String = ""
    var packageNamePos: ParsePosition = ParsePosition()
    var accessible: UInt16 = 119
    var hasMacro: Bool = false

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }
}

class ParsedImportContent <: ParsedNode {
    var kind: ParsedImportKind = ParsedImportKind.Single
    var prefixPaths: Array<?String> = []
    var prefixPoses: Array<ParsePosition> = []
    var prefixDotPoses: Array<ParsePosition> = []
    var identifier: String = ""
    var identifierPos: ParsePosition = ParsePosition()
    var asPos: ParsePosition = ParsePosition()
    var asIdentifier: String = ""
    var asIdentifierPos: ParsePosition = ParsePosition()
    var leftCurlPos: ParsePosition = ParsePosition()
    var items: Array<?ParsedImportContent> = []
    var commaPoses: Array<ParsePosition> = []
    var rightCurlPos: ParsePosition = ParsePosition()

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        for (item in items) {
            if (let Some(child) <- item) {
                visit(child)
            }
        }
    }
}

class ParsedImportSpec <: ParsedNode {
    var reExport: UInt16 = 120
    var importPos: ParsePosition = ParsePosition()
    var content: ?ParsedImportContent = None

    prop base: ?ParsedNodeBase {
        get() {
            node
        }
    }

    public override func forEachChild(visit: (ParsedNode) -> Unit): Unit {
        if (let Some(child) <- content) {
            visit(child)
        }
    }
}

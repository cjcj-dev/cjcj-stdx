// Internal bindings for StdxChirFormat.fbs. Refresh with chir_format.mjs.
package stdx.chir

enum CHIRFormat_CHIRTypeKind {
    CHIRTypeKind_INVALID |
    CHIRTypeKind_INT8 |
    CHIRTypeKind_INT16 |
    CHIRTypeKind_INT32 |
    CHIRTypeKind_INT64 |
    CHIRTypeKind_INT_NATIVE |
    CHIRTypeKind_UINT8 |
    CHIRTypeKind_UINT16 |
    CHIRTypeKind_UINT32 |
    CHIRTypeKind_UINT64 |
    CHIRTypeKind_UINT_NATIVE |
    CHIRTypeKind_FLOAT16 |
    CHIRTypeKind_FLOAT32 |
    CHIRTypeKind_FLOAT64 |
    CHIRTypeKind_RUNE |
    CHIRTypeKind_BOOLEAN |
    CHIRTypeKind_UNIT |
    CHIRTypeKind_NOTHING |
    CHIRTypeKind_VOID |
    CHIRTypeKind_TUPLE |
    CHIRTypeKind_STRUCT |
    CHIRTypeKind_ENUM |
    CHIRTypeKind_FUNC |
    CHIRTypeKind_CLASS |
    CHIRTypeKind_RAWARRAY |
    CHIRTypeKind_VARRAY |
    CHIRTypeKind_C_POINTER |
    CHIRTypeKind_C_STRING |
    CHIRTypeKind_GENERIC |
    CHIRTypeKind_REFTYPE |
    CHIRTypeKind_BOXTYPE |
    CHIRTypeKind_THIS

    func bits(): UInt64 {
        match (this) {
            case CHIRTypeKind_INVALID => 0
            case CHIRTypeKind_INT8 => 1
            case CHIRTypeKind_INT16 => 2
            case CHIRTypeKind_INT32 => 3
            case CHIRTypeKind_INT64 => 4
            case CHIRTypeKind_INT_NATIVE => 5
            case CHIRTypeKind_UINT8 => 6
            case CHIRTypeKind_UINT16 => 7
            case CHIRTypeKind_UINT32 => 8
            case CHIRTypeKind_UINT64 => 9
            case CHIRTypeKind_UINT_NATIVE => 10
            case CHIRTypeKind_FLOAT16 => 11
            case CHIRTypeKind_FLOAT32 => 12
            case CHIRTypeKind_FLOAT64 => 13
            case CHIRTypeKind_RUNE => 14
            case CHIRTypeKind_BOOLEAN => 15
            case CHIRTypeKind_UNIT => 16
            case CHIRTypeKind_NOTHING => 17
            case CHIRTypeKind_VOID => 18
            case CHIRTypeKind_TUPLE => 19
            case CHIRTypeKind_STRUCT => 20
            case CHIRTypeKind_ENUM => 21
            case CHIRTypeKind_FUNC => 22
            case CHIRTypeKind_CLASS => 23
            case CHIRTypeKind_RAWARRAY => 24
            case CHIRTypeKind_VARRAY => 25
            case CHIRTypeKind_C_POINTER => 26
            case CHIRTypeKind_C_STRING => 27
            case CHIRTypeKind_GENERIC => 28
            case CHIRTypeKind_REFTYPE => 29
            case CHIRTypeKind_BOXTYPE => 30
            case CHIRTypeKind_THIS => 31
        }
    }

    static func decode(bits: UInt64): CHIRFormat_CHIRTypeKind {
        match (bits) {
            case 0 => CHIRTypeKind_INVALID
            case 1 => CHIRTypeKind_INT8
            case 2 => CHIRTypeKind_INT16
            case 3 => CHIRTypeKind_INT32
            case 4 => CHIRTypeKind_INT64
            case 5 => CHIRTypeKind_INT_NATIVE
            case 6 => CHIRTypeKind_UINT8
            case 7 => CHIRTypeKind_UINT16
            case 8 => CHIRTypeKind_UINT32
            case 9 => CHIRTypeKind_UINT64
            case 10 => CHIRTypeKind_UINT_NATIVE
            case 11 => CHIRTypeKind_FLOAT16
            case 12 => CHIRTypeKind_FLOAT32
            case 13 => CHIRTypeKind_FLOAT64
            case 14 => CHIRTypeKind_RUNE
            case 15 => CHIRTypeKind_BOOLEAN
            case 16 => CHIRTypeKind_UNIT
            case 17 => CHIRTypeKind_NOTHING
            case 18 => CHIRTypeKind_VOID
            case 19 => CHIRTypeKind_TUPLE
            case 20 => CHIRTypeKind_STRUCT
            case 21 => CHIRTypeKind_ENUM
            case 22 => CHIRTypeKind_FUNC
            case 23 => CHIRTypeKind_CLASS
            case 24 => CHIRTypeKind_RAWARRAY
            case 25 => CHIRTypeKind_VARRAY
            case 26 => CHIRTypeKind_C_POINTER
            case 27 => CHIRTypeKind_C_STRING
            case 28 => CHIRTypeKind_GENERIC
            case 29 => CHIRTypeKind_REFTYPE
            case 30 => CHIRTypeKind_BOXTYPE
            case 31 => CHIRTypeKind_THIS
            case _ => throw CHIRException("Invalid CHIRTypeKind: ${bits}")
        }
    }
}

enum CHIRFormat_SourceExpr {
    SourceExpr_IF_EXPR |
    SourceExpr_WHILE_EXPR |
    SourceExpr_DO_WHILE_EXPR |
    SourceExpr_MATCH_EXPR |
    SourceExpr_IF_LET_OR_WHILE_LET |
    SourceExpr_QUEST |
    SourceExpr_BINARY |
    SourceExpr_FOR_IN_EXPR |
    SourceExpr_MATCH_CASE |
    SourceExpr_OTHER

    func bits(): UInt64 {
        match (this) {
            case SourceExpr_IF_EXPR => 0
            case SourceExpr_WHILE_EXPR => 1
            case SourceExpr_DO_WHILE_EXPR => 2
            case SourceExpr_MATCH_EXPR => 3
            case SourceExpr_IF_LET_OR_WHILE_LET => 4
            case SourceExpr_QUEST => 5
            case SourceExpr_BINARY => 6
            case SourceExpr_FOR_IN_EXPR => 7
            case SourceExpr_MATCH_CASE => 8
            case SourceExpr_OTHER => 9
        }
    }

    static func decode(bits: UInt64): CHIRFormat_SourceExpr {
        match (bits) {
            case 0 => SourceExpr_IF_EXPR
            case 1 => SourceExpr_WHILE_EXPR
            case 2 => SourceExpr_DO_WHILE_EXPR
            case 3 => SourceExpr_MATCH_EXPR
            case 4 => SourceExpr_IF_LET_OR_WHILE_LET
            case 5 => SourceExpr_QUEST
            case 6 => SourceExpr_BINARY
            case 7 => SourceExpr_FOR_IN_EXPR
            case 8 => SourceExpr_MATCH_CASE
            case 9 => SourceExpr_OTHER
            case _ => throw CHIRException("Invalid SourceExpr: ${bits}")
        }
    }
}

enum CHIRFormat_Mode {
    Mode_NONE |
    Mode_MAYBE |
    Mode_MUST

    func bits(): UInt64 {
        match (this) {
            case Mode_NONE => 0
            case Mode_MAYBE => 1
            case Mode_MUST => 2
        }
    }

    static func decode(bits: UInt64): CHIRFormat_Mode {
        match (bits) {
            case 0 => Mode_NONE
            case 1 => Mode_MAYBE
            case 2 => Mode_MUST
            case _ => throw CHIRException("Invalid Mode: ${bits}")
        }
    }
}

enum CHIRFormat_Linkage {
    Linkage_WEAK_ODR |
    Linkage_EXTERNAL |
    Linkage_INTERNAL |
    Linkage_LINKONCE_ODR |
    Linkage_EXTERNAL_WEAK

    func bits(): UInt64 {
        match (this) {
            case Linkage_WEAK_ODR => 0
            case Linkage_EXTERNAL => 1
            case Linkage_INTERNAL => 2
            case Linkage_LINKONCE_ODR => 3
            case Linkage_EXTERNAL_WEAK => 4
        }
    }

    static func decode(bits: UInt64): CHIRFormat_Linkage {
        match (bits) {
            case 0 => Linkage_WEAK_ODR
            case 1 => Linkage_EXTERNAL
            case 2 => Linkage_INTERNAL
            case 3 => Linkage_LINKONCE_ODR
            case 4 => Linkage_EXTERNAL_WEAK
            case _ => throw CHIRException("Invalid Linkage: ${bits}")
        }
    }
}

enum CHIRFormat_SkipKind {
    SkipKind_NO_SKIP |
    SkipKind_SKIP_DCE_WARNING |
    SkipKind_SKIP_FORIN_EXIT |
    SkipKind_SKIP_VIC

    func bits(): UInt64 {
        match (this) {
            case SkipKind_NO_SKIP => 0
            case SkipKind_SKIP_DCE_WARNING => 1
            case SkipKind_SKIP_FORIN_EXIT => 2
            case SkipKind_SKIP_VIC => 3
        }
    }

    static func decode(bits: UInt64): CHIRFormat_SkipKind {
        match (bits) {
            case 0 => SkipKind_NO_SKIP
            case 1 => SkipKind_SKIP_DCE_WARNING
            case 2 => SkipKind_SKIP_FORIN_EXIT
            case 3 => SkipKind_SKIP_VIC
            case _ => throw CHIRException("Invalid SkipKind: ${bits}")
        }
    }
}

enum CHIRFormat_OverflowStrategy {
    OverflowStrategy_NA |
    OverflowStrategy_WRAPPING |
    OverflowStrategy_THROWING |
    OverflowStrategy_SATURATING

    func bits(): UInt64 {
        match (this) {
            case OverflowStrategy_NA => 0
            case OverflowStrategy_WRAPPING => 1
            case OverflowStrategy_THROWING => 2
            case OverflowStrategy_SATURATING => 3
        }
    }

    static func decode(bits: UInt64): CHIRFormat_OverflowStrategy {
        match (bits) {
            case 0 => OverflowStrategy_NA
            case 1 => OverflowStrategy_WRAPPING
            case 2 => OverflowStrategy_THROWING
            case 3 => OverflowStrategy_SATURATING
            case _ => throw CHIRException("Invalid OverflowStrategy: ${bits}")
        }
    }
}

enum CHIRFormat_Annotation {
    Annotation_NONE |
    Annotation_NEEDCHECKARRAYBOUND |
    Annotation_NEEDCHECKCAST |
    Annotation_DEBUGLOCATIONINFOFORWARNING |
    Annotation_GENERATEDFROMFORIN |
    Annotation_ISAUTOENVCLASS |
    Annotation_ISCAPTUREDCLASSINCC |
    Annotation_LINKTYPEINFO |
    Annotation_SKIPCHECK |
    Annotation_NEVEROVERFLOWINFO |
    Annotation_ENUMCASEINDEX |
    Annotation_VIRMETHODOFFSET |
    Annotation_WRAPPEDRAWMETHOD |
    Annotation_OVERRIDESRCFUNCTYPE |
    Annotation_MATCHCASEID

    func bits(): UInt8 {
        match (this) {
            case Annotation_NONE => 0
            case Annotation_NEEDCHECKARRAYBOUND => 1
            case Annotation_NEEDCHECKCAST => 2
            case Annotation_DEBUGLOCATIONINFOFORWARNING => 3
            case Annotation_GENERATEDFROMFORIN => 4
            case Annotation_ISAUTOENVCLASS => 5
            case Annotation_ISCAPTUREDCLASSINCC => 6
            case Annotation_LINKTYPEINFO => 7
            case Annotation_SKIPCHECK => 8
            case Annotation_NEVEROVERFLOWINFO => 9
            case Annotation_ENUMCASEINDEX => 10
            case Annotation_VIRMETHODOFFSET => 11
            case Annotation_WRAPPEDRAWMETHOD => 12
            case Annotation_OVERRIDESRCFUNCTYPE => 13
            case Annotation_MATCHCASEID => 14
        }
    }

    static func decode(bits: UInt8): CHIRFormat_Annotation {
        match (bits) {
            case 0 => Annotation_NONE
            case 1 => Annotation_NEEDCHECKARRAYBOUND
            case 2 => Annotation_NEEDCHECKCAST
            case 3 => Annotation_DEBUGLOCATIONINFOFORWARNING
            case 4 => Annotation_GENERATEDFROMFORIN
            case 5 => Annotation_ISAUTOENVCLASS
            case 6 => Annotation_ISCAPTUREDCLASSINCC
            case 7 => Annotation_LINKTYPEINFO
            case 8 => Annotation_SKIPCHECK
            case 9 => Annotation_NEVEROVERFLOWINFO
            case 10 => Annotation_ENUMCASEINDEX
            case 11 => Annotation_VIRMETHODOFFSET
            case 12 => Annotation_WRAPPEDRAWMETHOD
            case 13 => Annotation_OVERRIDESRCFUNCTYPE
            case 14 => Annotation_MATCHCASEID
            case _ => throw CHIRException("Invalid Annotation: ${bits}")
        }
    }
}

func EnumCHIRFormat_AnnotationValues(value: CHIRFormat_Annotation): UInt8 { value.bits() }

enum CHIRFormat_ValueKind {
    ValueKind_LITERAL |
    ValueKind_GLOBALVAR |
    ValueKind_PARAMETER |
    ValueKind_LOCALVAR |
    ValueKind_FUNC |
    ValueKind_BLOCK |
    ValueKind_BLOCK_GROUP

    func bits(): UInt64 {
        match (this) {
            case ValueKind_LITERAL => 0
            case ValueKind_GLOBALVAR => 1
            case ValueKind_PARAMETER => 2
            case ValueKind_LOCALVAR => 3
            case ValueKind_FUNC => 4
            case ValueKind_BLOCK => 5
            case ValueKind_BLOCK_GROUP => 6
        }
    }
}

enum CHIRFormat_ConstantValueKind {
    ConstantValueKind_BOOL |
    ConstantValueKind_RUNE |
    ConstantValueKind_INT |
    ConstantValueKind_FLOAT |
    ConstantValueKind_STRING |
    ConstantValueKind_UNIT |
    ConstantValueKind_NULL |
    ConstantValueKind_FUNC

    func bits(): UInt64 {
        match (this) {
            case ConstantValueKind_BOOL => 0
            case ConstantValueKind_RUNE => 1
            case ConstantValueKind_INT => 2
            case ConstantValueKind_FLOAT => 3
            case ConstantValueKind_STRING => 4
            case ConstantValueKind_UNIT => 5
            case ConstantValueKind_NULL => 6
            case ConstantValueKind_FUNC => 7
        }
    }
}

enum CHIRFormat_FuncKind {
    FuncKind_DEFAULT |
    FuncKind_GETTER |
    FuncKind_SETTER |
    FuncKind_LAMBDA |
    FuncKind_CLASS_CONSTRUCTOR |
    FuncKind_PRIMAL_CLASS_CONSTRUCTOR |
    FuncKind_STRUCT_CONSTRUCTOR |
    FuncKind_PRIMAL_STRUCT_CONSTRUCTOR |
    FuncKind_GLOBALVAR_INIT |
    FuncKind_FINALIZER |
    FuncKind_MAIN_ENTRY |
    FuncKind_ANNOFACTORY_FUNC |
    FuncKind_MACRO_FUNC |
    FuncKind_DEFAULT_PARAMETER_FUNC |
    FuncKind_INSTANCEVAR_INIT |
    FuncKind_NATIVE_ENTRY

    func bits(): UInt64 {
        match (this) {
            case FuncKind_DEFAULT => 0
            case FuncKind_GETTER => 1
            case FuncKind_SETTER => 2
            case FuncKind_LAMBDA => 3
            case FuncKind_CLASS_CONSTRUCTOR => 4
            case FuncKind_PRIMAL_CLASS_CONSTRUCTOR => 5
            case FuncKind_STRUCT_CONSTRUCTOR => 6
            case FuncKind_PRIMAL_STRUCT_CONSTRUCTOR => 7
            case FuncKind_GLOBALVAR_INIT => 8
            case FuncKind_FINALIZER => 9
            case FuncKind_MAIN_ENTRY => 10
            case FuncKind_ANNOFACTORY_FUNC => 11
            case FuncKind_MACRO_FUNC => 12
            case FuncKind_DEFAULT_PARAMETER_FUNC => 13
            case FuncKind_INSTANCEVAR_INIT => 14
            case FuncKind_NATIVE_ENTRY => 15
        }
    }

    static func decode(bits: UInt64): CHIRFormat_FuncKind {
        match (bits) {
            case 0 => FuncKind_DEFAULT
            case 1 => FuncKind_GETTER
            case 2 => FuncKind_SETTER
            case 3 => FuncKind_LAMBDA
            case 4 => FuncKind_CLASS_CONSTRUCTOR
            case 5 => FuncKind_PRIMAL_CLASS_CONSTRUCTOR
            case 6 => FuncKind_STRUCT_CONSTRUCTOR
            case 7 => FuncKind_PRIMAL_STRUCT_CONSTRUCTOR
            case 8 => FuncKind_GLOBALVAR_INIT
            case 9 => FuncKind_FINALIZER
            case 10 => FuncKind_MAIN_ENTRY
            case 11 => FuncKind_ANNOFACTORY_FUNC
            case 12 => FuncKind_MACRO_FUNC
            case 13 => FuncKind_DEFAULT_PARAMETER_FUNC
            case 14 => FuncKind_INSTANCEVAR_INIT
            case 15 => FuncKind_NATIVE_ENTRY
            case _ => throw CHIRException("Invalid FuncKind: ${bits}")
        }
    }
}

enum CHIRFormat_CustomDefKind {
    CustomDefKind_STRUCT |
    CustomDefKind_ENUM |
    CustomDefKind_CLASS |
    CustomDefKind_EXTEND

    func bits(): UInt64 {
        match (this) {
            case CustomDefKind_STRUCT => 0
            case CustomDefKind_ENUM => 1
            case CustomDefKind_CLASS => 2
            case CustomDefKind_EXTEND => 3
        }
    }
}

enum CHIRFormat_CHIRExprKind {
    CHIRExprKind_INVALID |
    CHIRExprKind_GOTO |
    CHIRExprKind_BRANCH |
    CHIRExprKind_MULTIBRANCH |
    CHIRExprKind_EXIT |
    CHIRExprKind_TRYAPPLY |
    CHIRExprKind_TRYINVOKE |
    CHIRExprKind_TRYINTRINSIC |
    CHIRExprKind_RAISEEXCEPTION |
    CHIRExprKind_TRYSPAWN |
    CHIRExprKind_TRYNUMERICCAST |
    CHIRExprKind_TRYALLOCATE |
    CHIRExprKind_TRYRAWARRAYALLOCATE |
    CHIRExprKind_TRYNEG |
    CHIRExprKind_TRYADD |
    CHIRExprKind_TRYSUB |
    CHIRExprKind_TRYMUL |
    CHIRExprKind_TRYDIV |
    CHIRExprKind_TRYMOD |
    CHIRExprKind_TRYEXP |
    CHIRExprKind_TRYLSHIFT |
    CHIRExprKind_TRYRSHIFT |
    CHIRExprKind_NEG |
    CHIRExprKind_NOT |
    CHIRExprKind_BITNOT |
    CHIRExprKind_ADD |
    CHIRExprKind_SUB |
    CHIRExprKind_MUL |
    CHIRExprKind_DIV |
    CHIRExprKind_MOD |
    CHIRExprKind_EXP |
    CHIRExprKind_LSHIFT |
    CHIRExprKind_RSHIFT |
    CHIRExprKind_BITAND |
    CHIRExprKind_BITOR |
    CHIRExprKind_BITXOR |
    CHIRExprKind_LT |
    CHIRExprKind_GT |
    CHIRExprKind_LE |
    CHIRExprKind_GE |
    CHIRExprKind_EQUAL |
    CHIRExprKind_NOTEQUAL |
    CHIRExprKind_AND |
    CHIRExprKind_OR |
    CHIRExprKind_STATICCAST |
    CHIRExprKind_BOX |
    CHIRExprKind_UNBOXTOVALUE |
    CHIRExprKind_UNBOXTOREF |
    CHIRExprKind_NUMERICCAST |
    CHIRExprKind_CASTTOCONCRETE |
    CHIRExprKind_CASTTOGENERIC |
    CHIRExprKind_ALLOCATE |
    CHIRExprKind_LOAD |
    CHIRExprKind_STORE |
    CHIRExprKind_GETELEMENTBYNAME |
    CHIRExprKind_GETELEMENTREF |
    CHIRExprKind_STOREELEMENTBYNAME |
    CHIRExprKind_STOREELEMENTREF |
    CHIRExprKind_FIELD |
    CHIRExprKind_FIELDBYNAME |
    CHIRExprKind_RAWARRAYALLOCATE |
    CHIRExprKind_RAWARRAYLITERALINIT |
    CHIRExprKind_RAWARRAYINITBYVALUE |
    CHIRExprKind_VARRAYEXPR |
    CHIRExprKind_VARRAYBUILDER |
    CHIRExprKind_CONSTANT |
    CHIRExprKind_DEBUG |
    CHIRExprKind_TUPLE |
    CHIRExprKind_INSTANCEOF |
    CHIRExprKind_GETEXCEPTION |
    CHIRExprKind_SPAWN |
    CHIRExprKind_LAMBDA |
    CHIRExprKind_GETINSTANTIATEVALUE |
    CHIRExprKind_APPLY |
    CHIRExprKind_INVOKE |
    CHIRExprKind_INTRINSIC |
    CHIRExprKind_GETRTTI |
    CHIRExprKind_GETRTTISTATIC |
    CHIRExprKind_EXCLAVE |
    CHIRExprKind_STARTREGION |
    CHIRExprKind_ENDREGION |
    CHIRExprKind_INLINEASM

    func bits(): UInt64 {
        match (this) {
            case CHIRExprKind_INVALID => 0
            case CHIRExprKind_GOTO => 1
            case CHIRExprKind_BRANCH => 2
            case CHIRExprKind_MULTIBRANCH => 3
            case CHIRExprKind_EXIT => 4
            case CHIRExprKind_TRYAPPLY => 5
            case CHIRExprKind_TRYINVOKE => 6
            case CHIRExprKind_TRYINTRINSIC => 7
            case CHIRExprKind_RAISEEXCEPTION => 8
            case CHIRExprKind_TRYSPAWN => 9
            case CHIRExprKind_TRYNUMERICCAST => 10
            case CHIRExprKind_TRYALLOCATE => 11
            case CHIRExprKind_TRYRAWARRAYALLOCATE => 12
            case CHIRExprKind_TRYNEG => 13
            case CHIRExprKind_TRYADD => 14
            case CHIRExprKind_TRYSUB => 15
            case CHIRExprKind_TRYMUL => 16
            case CHIRExprKind_TRYDIV => 17
            case CHIRExprKind_TRYMOD => 18
            case CHIRExprKind_TRYEXP => 19
            case CHIRExprKind_TRYLSHIFT => 20
            case CHIRExprKind_TRYRSHIFT => 21
            case CHIRExprKind_NEG => 22
            case CHIRExprKind_NOT => 23
            case CHIRExprKind_BITNOT => 24
            case CHIRExprKind_ADD => 25
            case CHIRExprKind_SUB => 26
            case CHIRExprKind_MUL => 27
            case CHIRExprKind_DIV => 28
            case CHIRExprKind_MOD => 29
            case CHIRExprKind_EXP => 30
            case CHIRExprKind_LSHIFT => 31
            case CHIRExprKind_RSHIFT => 32
            case CHIRExprKind_BITAND => 33
            case CHIRExprKind_BITOR => 34
            case CHIRExprKind_BITXOR => 35
            case CHIRExprKind_LT => 36
            case CHIRExprKind_GT => 37
            case CHIRExprKind_LE => 38
            case CHIRExprKind_GE => 39
            case CHIRExprKind_EQUAL => 40
            case CHIRExprKind_NOTEQUAL => 41
            case CHIRExprKind_AND => 42
            case CHIRExprKind_OR => 43
            case CHIRExprKind_STATICCAST => 44
            case CHIRExprKind_BOX => 45
            case CHIRExprKind_UNBOXTOVALUE => 46
            case CHIRExprKind_UNBOXTOREF => 47
            case CHIRExprKind_NUMERICCAST => 48
            case CHIRExprKind_CASTTOCONCRETE => 49
            case CHIRExprKind_CASTTOGENERIC => 50
            case CHIRExprKind_ALLOCATE => 51
            case CHIRExprKind_LOAD => 52
            case CHIRExprKind_STORE => 53
            case CHIRExprKind_GETELEMENTBYNAME => 54
            case CHIRExprKind_GETELEMENTREF => 55
            case CHIRExprKind_STOREELEMENTBYNAME => 56
            case CHIRExprKind_STOREELEMENTREF => 57
            case CHIRExprKind_FIELD => 58
            case CHIRExprKind_FIELDBYNAME => 59
            case CHIRExprKind_RAWARRAYALLOCATE => 60
            case CHIRExprKind_RAWARRAYLITERALINIT => 61
            case CHIRExprKind_RAWARRAYINITBYVALUE => 62
            case CHIRExprKind_VARRAYEXPR => 63
            case CHIRExprKind_VARRAYBUILDER => 64
            case CHIRExprKind_CONSTANT => 65
            case CHIRExprKind_DEBUG => 66
            case CHIRExprKind_TUPLE => 67
            case CHIRExprKind_INSTANCEOF => 68
            case CHIRExprKind_GETEXCEPTION => 69
            case CHIRExprKind_SPAWN => 70
            case CHIRExprKind_LAMBDA => 71
            case CHIRExprKind_GETINSTANTIATEVALUE => 72
            case CHIRExprKind_APPLY => 73
            case CHIRExprKind_INVOKE => 74
            case CHIRExprKind_INTRINSIC => 75
            case CHIRExprKind_GETRTTI => 76
            case CHIRExprKind_GETRTTISTATIC => 77
            case CHIRExprKind_EXCLAVE => 78
            case CHIRExprKind_STARTREGION => 79
            case CHIRExprKind_ENDREGION => 80
            case CHIRExprKind_INLINEASM => 81
        }
    }

    static func decode(bits: UInt64): CHIRFormat_CHIRExprKind {
        match (bits) {
            case 0 => CHIRExprKind_INVALID
            case 1 => CHIRExprKind_GOTO
            case 2 => CHIRExprKind_BRANCH
            case 3 => CHIRExprKind_MULTIBRANCH
            case 4 => CHIRExprKind_EXIT
            case 5 => CHIRExprKind_TRYAPPLY
            case 6 => CHIRExprKind_TRYINVOKE
            case 7 => CHIRExprKind_TRYINTRINSIC
            case 8 => CHIRExprKind_RAISEEXCEPTION
            case 9 => CHIRExprKind_TRYSPAWN
            case 10 => CHIRExprKind_TRYNUMERICCAST
            case 11 => CHIRExprKind_TRYALLOCATE
            case 12 => CHIRExprKind_TRYRAWARRAYALLOCATE
            case 13 => CHIRExprKind_TRYNEG
            case 14 => CHIRExprKind_TRYADD
            case 15 => CHIRExprKind_TRYSUB
            case 16 => CHIRExprKind_TRYMUL
            case 17 => CHIRExprKind_TRYDIV
            case 18 => CHIRExprKind_TRYMOD
            case 19 => CHIRExprKind_TRYEXP
            case 20 => CHIRExprKind_TRYLSHIFT
            case 21 => CHIRExprKind_TRYRSHIFT
            case 22 => CHIRExprKind_NEG
            case 23 => CHIRExprKind_NOT
            case 24 => CHIRExprKind_BITNOT
            case 25 => CHIRExprKind_ADD
            case 26 => CHIRExprKind_SUB
            case 27 => CHIRExprKind_MUL
            case 28 => CHIRExprKind_DIV
            case 29 => CHIRExprKind_MOD
            case 30 => CHIRExprKind_EXP
            case 31 => CHIRExprKind_LSHIFT
            case 32 => CHIRExprKind_RSHIFT
            case 33 => CHIRExprKind_BITAND
            case 34 => CHIRExprKind_BITOR
            case 35 => CHIRExprKind_BITXOR
            case 36 => CHIRExprKind_LT
            case 37 => CHIRExprKind_GT
            case 38 => CHIRExprKind_LE
            case 39 => CHIRExprKind_GE
            case 40 => CHIRExprKind_EQUAL
            case 41 => CHIRExprKind_NOTEQUAL
            case 42 => CHIRExprKind_AND
            case 43 => CHIRExprKind_OR
            case 44 => CHIRExprKind_STATICCAST
            case 45 => CHIRExprKind_BOX
            case 46 => CHIRExprKind_UNBOXTOVALUE
            case 47 => CHIRExprKind_UNBOXTOREF
            case 48 => CHIRExprKind_NUMERICCAST
            case 49 => CHIRExprKind_CASTTOCONCRETE
            case 50 => CHIRExprKind_CASTTOGENERIC
            case 51 => CHIRExprKind_ALLOCATE
            case 52 => CHIRExprKind_LOAD
            case 53 => CHIRExprKind_STORE
            case 54 => CHIRExprKind_GETELEMENTBYNAME
            case 55 => CHIRExprKind_GETELEMENTREF
            case 56 => CHIRExprKind_STOREELEMENTBYNAME
            case 57 => CHIRExprKind_STOREELEMENTREF
            case 58 => CHIRExprKind_FIELD
            case 59 => CHIRExprKind_FIELDBYNAME
            case 60 => CHIRExprKind_RAWARRAYALLOCATE
            case 61 => CHIRExprKind_RAWARRAYLITERALINIT
            case 62 => CHIRExprKind_RAWARRAYINITBYVALUE
            case 63 => CHIRExprKind_VARRAYEXPR
            case 64 => CHIRExprKind_VARRAYBUILDER
            case 65 => CHIRExprKind_CONSTANT
            case 66 => CHIRExprKind_DEBUG
            case 67 => CHIRExprKind_TUPLE
            case 68 => CHIRExprKind_INSTANCEOF
            case 69 => CHIRExprKind_GETEXCEPTION
            case 70 => CHIRExprKind_SPAWN
            case 71 => CHIRExprKind_LAMBDA
            case 72 => CHIRExprKind_GETINSTANTIATEVALUE
            case 73 => CHIRExprKind_APPLY
            case 74 => CHIRExprKind_INVOKE
            case 75 => CHIRExprKind_INTRINSIC
            case 76 => CHIRExprKind_GETRTTI
            case 77 => CHIRExprKind_GETRTTISTATIC
            case 78 => CHIRExprKind_EXCLAVE
            case 79 => CHIRExprKind_STARTREGION
            case 80 => CHIRExprKind_ENDREGION
            case 81 => CHIRExprKind_INLINEASM
            case _ => throw CHIRException("Invalid CHIRExprKind: ${bits}")
        }
    }
}

enum CHIRFormat_IntrinsicKind {
    IntrinsicKind_NOT_INTRINSIC |
    IntrinsicKind_NOT_IMPLEMENTED |
    IntrinsicKind_ARRAY_INIT |
    IntrinsicKind_SIZE_OF |
    IntrinsicKind_ALIGN_OF |
    IntrinsicKind_ARRAY_ACQUIRE_RAW_DATA |
    IntrinsicKind_ARRAY_RELEASE_RAW_DATA |
    IntrinsicKind_ARRAY_BUILT_IN_COPY_TO |
    IntrinsicKind_ARRAY_GET |
    IntrinsicKind_ARRAY_SET |
    IntrinsicKind_ARRAY_GET_UNCHECKED |
    IntrinsicKind_ARRAY_GET_REF_UNCHECKED |
    IntrinsicKind_ARRAY_SET_UNCHECKED |
    IntrinsicKind_ARRAY_SIZE |
    IntrinsicKind_ARRAY_CLONE |
    IntrinsicKind_ARRAY_SLICE_INIT |
    IntrinsicKind_ARRAY_SLICE |
    IntrinsicKind_ARRAY_SLICE_RAWARRAY |
    IntrinsicKind_ARRAY_SLICE_START |
    IntrinsicKind_ARRAY_SLICE_SIZE |
    IntrinsicKind_ARRAY_SLICE_GET_ELEMENT |
    IntrinsicKind_ARRAY_SLICE_GET_ELEMENT_UNCHECKED |
    IntrinsicKind_ARRAY_SLICE_SET_ELEMENT |
    IntrinsicKind_ARRAY_SLICE_SET_ELEMENT_UNCHECKED |
    IntrinsicKind_FILL_IN_STACK_TRACE |
    IntrinsicKind_DECODE_STACK_TRACE |
    IntrinsicKind_DUMP_CURRENT_THREAD_INFO |
    IntrinsicKind_DUMP_ALL_THREADS_INFO |
    IntrinsicKind_CHR |
    IntrinsicKind_ORD |
    IntrinsicKind_CPOINTER_GET_POINTER_ADDRESS |
    IntrinsicKind_CPOINTER_INIT0 |
    IntrinsicKind_CPOINTER_INIT1 |
    IntrinsicKind_CPOINTER_READ |
    IntrinsicKind_CPOINTER_WRITE |
    IntrinsicKind_CPOINTER_ADD |
    IntrinsicKind_CSTRING_INIT |
    IntrinsicKind_CSTRING_CONVERT_CSTR_TO_PTR |
    IntrinsicKind_INOUT_PARAM |
    IntrinsicKind_REGISTER_WATCHED_OBJECT |
    IntrinsicKind_OBJECT_REFEQ |
    IntrinsicKind_RAW_ARRAY_REFEQ |
    IntrinsicKind_FUNC_REFEQ |
    IntrinsicKind_OBJECT_ZERO_VALUE |
    IntrinsicKind_INVOKE_GC |
    IntrinsicKind_SET_GC_THRESHOLD |
    IntrinsicKind_DUMP_CJ_HEAP_DATA |
    IntrinsicKind_GET_GC_COUNT |
    IntrinsicKind_GET_GC_TIME_US |
    IntrinsicKind_GET_GC_FREED_SIZE |
    IntrinsicKind_START_CJ_CPU_PROFILING |
    IntrinsicKind_STOP_CJ_CPU_PROFILING |
    IntrinsicKind_BLACK_BOX |
    IntrinsicKind_GET_MAX_HEAP_SIZE |
    IntrinsicKind_GET_ALLOCATE_HEAP_SIZE |
    IntrinsicKind_GET_REAL_HEAP_SIZE |
    IntrinsicKind_GET_THREAD_NUMBER |
    IntrinsicKind_GET_BLOCKING_THREAD_NUMBER |
    IntrinsicKind_GET_NATIVE_THREAD_NUMBER |
    IntrinsicKind_VARRAY_SET |
    IntrinsicKind_VARRAY_GET |
    IntrinsicKind_FUTURE_INIT |
    IntrinsicKind_FUTURE_IS_COMPLETE |
    IntrinsicKind_FUTURE_WAIT |
    IntrinsicKind_FUTURE_NOTIFYALL |
    IntrinsicKind_IS_THREAD_OBJECT_INITED |
    IntrinsicKind_GET_THREAD_OBJECT |
    IntrinsicKind_SET_THREAD_OBJECT |
    IntrinsicKind_OVERFLOW_CHECKED_ADD |
    IntrinsicKind_OVERFLOW_CHECKED_SUB |
    IntrinsicKind_OVERFLOW_CHECKED_MUL |
    IntrinsicKind_OVERFLOW_CHECKED_DIV |
    IntrinsicKind_OVERFLOW_CHECKED_MOD |
    IntrinsicKind_OVERFLOW_CHECKED_POW |
    IntrinsicKind_OVERFLOW_CHECKED_INC |
    IntrinsicKind_OVERFLOW_CHECKED_DEC |
    IntrinsicKind_OVERFLOW_CHECKED_NEG |
    IntrinsicKind_OVERFLOW_THROWING_ADD |
    IntrinsicKind_OVERFLOW_THROWING_SUB |
    IntrinsicKind_OVERFLOW_THROWING_MUL |
    IntrinsicKind_OVERFLOW_THROWING_DIV |
    IntrinsicKind_OVERFLOW_THROWING_MOD |
    IntrinsicKind_OVERFLOW_THROWING_POW |
    IntrinsicKind_OVERFLOW_THROWING_INC |
    IntrinsicKind_OVERFLOW_THROWING_DEC |
    IntrinsicKind_OVERFLOW_THROWING_NEG |
    IntrinsicKind_OVERFLOW_SATURATING_ADD |
    IntrinsicKind_OVERFLOW_SATURATING_SUB |
    IntrinsicKind_OVERFLOW_SATURATING_MUL |
    IntrinsicKind_OVERFLOW_SATURATING_DIV |
    IntrinsicKind_OVERFLOW_SATURATING_MOD |
    IntrinsicKind_OVERFLOW_SATURATING_POW |
    IntrinsicKind_OVERFLOW_SATURATING_INC |
    IntrinsicKind_OVERFLOW_SATURATING_DEC |
    IntrinsicKind_OVERFLOW_SATURATING_NEG |
    IntrinsicKind_OVERFLOW_WRAPPING_ADD |
    IntrinsicKind_OVERFLOW_WRAPPING_SUB |
    IntrinsicKind_OVERFLOW_WRAPPING_MUL |
    IntrinsicKind_OVERFLOW_WRAPPING_DIV |
    IntrinsicKind_OVERFLOW_WRAPPING_MOD |
    IntrinsicKind_OVERFLOW_WRAPPING_POW |
    IntrinsicKind_OVERFLOW_WRAPPING_INC |
    IntrinsicKind_OVERFLOW_WRAPPING_DEC |
    IntrinsicKind_OVERFLOW_WRAPPING_NEG |
    IntrinsicKind_VECTOR_COMPARE_32 |
    IntrinsicKind_VECTOR_INDEX_BYTE_32 |
    IntrinsicKind_CJ_CORE_CAN_USE_SIMD |
    IntrinsicKind_CJ_TLS_DYN_SET_SESSION_CALLBACK |
    IntrinsicKind_CJ_TLS_DYN_SSL_INIT |
    IntrinsicKind_REFLECTION_INTRINSIC_START_FLAG |
    IntrinsicKind_IS_INTERFACE |
    IntrinsicKind_IS_CLASS |
    IntrinsicKind_IS_PRIMITIVE |
    IntrinsicKind_IS_STRUCT |
    IntrinsicKind_IS_GENERIC |
    IntrinsicKind_IS_TUPLE |
    IntrinsicKind_IS_FUNCTION |
    IntrinsicKind_IS_ENUM |
    IntrinsicKind_IS_BOX |
    IntrinsicKind_GET_OR_CREATE_TYPEINFO_FOR_REFLECT |
    IntrinsicKind_GET_TYPETEMPLATE |
    IntrinsicKind_CHECK_METHOD_ACTUAL_ARGS |
    IntrinsicKind_METHOD_ENTRYPOINT_IS_NULL |
    IntrinsicKind_IS_RELECT_UNSUPPORTED_TYPE |
    IntrinsicKind_GET_TYPE_FOR_ANY |
    IntrinsicKind_GET_TYPE_BY_MANGLED_NAME |
    IntrinsicKind_GET_TYPE_NAME |
    IntrinsicKind_GET_TYPE_BY_QUALIFIED_NAME |
    IntrinsicKind_GET_TYPE_QUALIFIED_NAME_LENGTH |
    IntrinsicKind_GET_TYPE_QUALIFIED_NAME |
    IntrinsicKind_GET_NUM_OF_INTERFACE |
    IntrinsicKind_GET_INTERFACE |
    IntrinsicKind_IS_SUBTYPE |
    IntrinsicKind_GET_TYPE_INFO_MODIFIER |
    IntrinsicKind_GET_TYPE_INFO_ANNOTATIONS |
    IntrinsicKind_GET_OBJ_CLASS |
    IntrinsicKind_GET_SUPER_TYPE_INFO |
    IntrinsicKind_GET_TYPE_ARGS |
    IntrinsicKind_GET_NUM_OF_INSTANCE_METHOD_INFOS |
    IntrinsicKind_GET_INSTANCE_METHOD_INFO |
    IntrinsicKind_GET_NUM_OF_STATIC_METHOD_INFOS |
    IntrinsicKind_GET_STATIC_METHOD_INFO |
    IntrinsicKind_GET_METHOD_NAME |
    IntrinsicKind_GET_METHOD_RETURN_TYPE |
    IntrinsicKind_GET_METHOD_MODIFIER |
    IntrinsicKind_GET_METHOD_ANNOTATIONS |
    IntrinsicKind_APPLY_CJ_METHOD |
    IntrinsicKind_APPLY_CJ_STATIC_METHOD |
    IntrinsicKind_APPLY_CJ_GENERIC_METHOD |
    IntrinsicKind_APPLY_CJ_GENERIC_STATIC_METHOD |
    IntrinsicKind_GET_NUM_OF_ACTUAL_PARAMETERS |
    IntrinsicKind_GET_NUM_OF_GENERIC_PARAMETERS |
    IntrinsicKind_GET_ACTUAL_PARAMETER_INFO |
    IntrinsicKind_GET_GENERIC_PARAMETER_INFO |
    IntrinsicKind_GET_NUM_OF_INSTANCE_FIELD_INFOS |
    IntrinsicKind_GET_INSTANCE_FIELD_INFO |
    IntrinsicKind_GET_NUM_OF_STATIC_FIELD_INFOS |
    IntrinsicKind_GET_STATIC_FIELD_INFO |
    IntrinsicKind_GET_STATIC_FIELD_NAME |
    IntrinsicKind_GET_STATIC_FIELD_TYPE |
    IntrinsicKind_GET_STATIC_FIELD_ANNOTATIONS |
    IntrinsicKind_GET_INSTANCE_FIELD_NAME |
    IntrinsicKind_GET_INSTANCE_FIELD_TYPE |
    IntrinsicKind_GET_INSTANCE_FIELD_ANNOTATIONS |
    IntrinsicKind_GET_INSTANCE_FIELD_MODIFIER |
    IntrinsicKind_GET_STATIC_FIELD_MODIFIER |
    IntrinsicKind_GET_FIELD_VALUE |
    IntrinsicKind_SET_FIELD_VALUE |
    IntrinsicKind_GET_STATIC_FIELD_VALUE |
    IntrinsicKind_SET_STATIC_FIELD_VALUE |
    IntrinsicKind_GET_FIELD_DECLARING_TYPE |
    IntrinsicKind_GET_PARAMETER_INDEX |
    IntrinsicKind_GET_PARAMETER_NAME |
    IntrinsicKind_GET_PARAMETER_TYPE |
    IntrinsicKind_GET_PARAMETER_ANNOTATIONS |
    IntrinsicKind_GET_RELATED_PACKAGE_INF |
    IntrinsicKind_GET_PACKAGE_NAME |
    IntrinsicKind_GET_PACKAGE_NUM_OF_TYPE_INFOS |
    IntrinsicKind_GET_PACKAGE_TYPE_INFO |
    IntrinsicKind_GET_PACKAGE_NUM_OF_GLOBAL_METHODS |
    IntrinsicKind_GET_PACKAGE_GLOBAL_METHOD_INFO |
    IntrinsicKind_GET_PACKAGE_NUM_OF_GLOBAL_FIELD_INFOS |
    IntrinsicKind_GET_PACKAGE_GLOBAL_FIELD_INFO |
    IntrinsicKind_LOAD_PACKAGE |
    IntrinsicKind_GET_PACKAGE_BY_QUALIFIEDNAME |
    IntrinsicKind_GET_PACKAGE_VERSION |
    IntrinsicKind_GET_SUB_PACKAGES |
    IntrinsicKind_GET_NUM_OF_FIELD_TYPES |
    IntrinsicKind_GET_FIELD_TYPES |
    IntrinsicKind_NEW_AND_INIT_OBJECT |
    IntrinsicKind_GET_ASSOCIATED_VALUES |
    IntrinsicKind_GET_NUM_OF_FUNCTION_SIGNATURETYPES |
    IntrinsicKind_GET_FUNCTION_SIGNATURE_TYPES |
    IntrinsicKind_GET_NUM_OF_ENUM_CONSTRUCTOR_INFOS |
    IntrinsicKind_GET_ENUM_CONSTRUCTOR_INFO |
    IntrinsicKind_GET_ENUM_CONSTRUCTOR_NAME |
    IntrinsicKind_GET_ENUM_CONSTRUCTOR_INFO_FROM_ANY |
    IntrinsicKind_REFLECTION_INTRINSIC_END_FLAG |
    IntrinsicKind_SLEEP |
    IntrinsicKind_SOURCE_FILE |
    IntrinsicKind_SOURCE_LINE |
    IntrinsicKind_IDENTITY_HASHCODE |
    IntrinsicKind_IDENTITY_HASHCODE_FOR_ARRAY |
    IntrinsicKind_ATOMIC_LOAD |
    IntrinsicKind_ATOMIC_STORE |
    IntrinsicKind_ATOMIC_SWAP |
    IntrinsicKind_ATOMIC_COMPARE_AND_SWAP |
    IntrinsicKind_ATOMIC_FETCH_ADD |
    IntrinsicKind_ATOMIC_FETCH_SUB |
    IntrinsicKind_ATOMIC_FETCH_AND |
    IntrinsicKind_ATOMIC_FETCH_OR |
    IntrinsicKind_ATOMIC_FETCH_XOR |
    IntrinsicKind_MUTEX_INIT |
    IntrinsicKind_CJ_MUTEX_LOCK |
    IntrinsicKind_MUTEX_TRY_LOCK |
    IntrinsicKind_MUTEX_CHECK_STATUS |
    IntrinsicKind_MUTEX_UNLOCK |
    IntrinsicKind_WAITQUEUE_INIT |
    IntrinsicKind_MONITOR_INIT |
    IntrinsicKind_MOITIOR_WAIT |
    IntrinsicKind_MOITIOR_NOTIFY |
    IntrinsicKind_MOITIOR_NOTIFY_ALL |
    IntrinsicKind_MULTICONDITION_WAIT |
    IntrinsicKind_MULTICONDITION_NOTIFY |
    IntrinsicKind_MULTICONDITION_NOTIFY_ALL |
    IntrinsicKind_CROSS_ACCESS_BARRIER |
    IntrinsicKind_CREATE_EXPORT_HANDLE |
    IntrinsicKind_GET_EXPORTED_REF |
    IntrinsicKind_REMOVE_EXPORTED_REF |
    IntrinsicKind_GET_JSLAMBDA_ADDR |
    IntrinsicKind_FFI_CJ_AST_LEX |
    IntrinsicKind_FFI_CJ_AST_PARSEEXPR |
    IntrinsicKind_FFI_CJ_AST_PARSEDECL |
    IntrinsicKind_FFI_CJ_AST_PARSE_PROPMEMBERDECL |
    IntrinsicKind_FFI_CJ_AST_PARSE_PRICONSTRUCTOR |
    IntrinsicKind_FFI_CJ_AST_PARSE_PATTERN |
    IntrinsicKind_FFI_CJ_AST_PARSE_TYPE |
    IntrinsicKind_FFI_CJ_AST_PARSETOPLEVEL |
    IntrinsicKind_FFI_CJ_AST_DIAGREPORT |
    IntrinsicKind_FFI_CJ_PARENT_CONTEXT |
    IntrinsicKind_FFI_CJ_MACRO_ITEM_INFO |
    IntrinsicKind_FFI_CJ_GET_CHILD_MESSAGES |
    IntrinsicKind_FFI_CJ_CHECK_ADD_SPACE |
    IntrinsicKind_CG_UNSAFE_BEGIN |
    IntrinsicKind_CG_UNSAFE_END |
    IntrinsicKind_STRLEN |
    IntrinsicKind_MEMCPY_S |
    IntrinsicKind_MEMSET_S |
    IntrinsicKind_FREE |
    IntrinsicKind_MALLOC |
    IntrinsicKind_STRCMP |
    IntrinsicKind_MEMCMP |
    IntrinsicKind_STRNCMP |
    IntrinsicKind_STRCASECMP |
    IntrinsicKind_ATOMIC_INT8_LOAD |
    IntrinsicKind_ATOMIC_INT8_STORE |
    IntrinsicKind_ATOMIC_INT8_SWAP |
    IntrinsicKind_ATOMIC_INT8_CAS |
    IntrinsicKind_ATOMIC_INT8_FETCH_ADD |
    IntrinsicKind_ATOMIC_INT8_FETCH_SUB |
    IntrinsicKind_ATOMIC_INT8_FETCH_AND |
    IntrinsicKind_ATOMIC_INT8_FETCH_OR |
    IntrinsicKind_ATOMIC_INT8_FETCH_XOR |
    IntrinsicKind_ATOMIC_INT16_LOAD |
    IntrinsicKind_ATOMIC_INT16_STORE |
    IntrinsicKind_ATOMIC_INT16_SWAP |
    IntrinsicKind_ATOMIC_INT16_CAS |
    IntrinsicKind_ATOMIC_INT16_FETCH_ADD |
    IntrinsicKind_ATOMIC_INT16_FETCH_SUB |
    IntrinsicKind_ATOMIC_INT16_FETCH_AND |
    IntrinsicKind_ATOMIC_INT16_FETCH_OR |
    IntrinsicKind_ATOMIC_INT16_FETCH_XOR |
    IntrinsicKind_ATOMIC_INT32_LOAD |
    IntrinsicKind_ATOMIC_INT32_STORE |
    IntrinsicKind_ATOMIC_INT32_SWAP |
    IntrinsicKind_ATOMIC_INT32_CAS |
    IntrinsicKind_ATOMIC_INT32_FETCH_ADD |
    IntrinsicKind_ATOMIC_INT32_FETCH_SUB |
    IntrinsicKind_ATOMIC_INT32_FETCH_AND |
    IntrinsicKind_ATOMIC_INT32_FETCH_OR |
    IntrinsicKind_ATOMIC_INT32_FETCH_XOR |
    IntrinsicKind_ATOMIC_INT64_LOAD |
    IntrinsicKind_ATOMIC_INT64_STORE |
    IntrinsicKind_ATOMIC_INT64_SWAP |
    IntrinsicKind_ATOMIC_INT64_CAS |
    IntrinsicKind_ATOMIC_INT64_FETCH_ADD |
    IntrinsicKind_ATOMIC_INT64_FETCH_SUB |
    IntrinsicKind_ATOMIC_INT64_FETCH_AND |
    IntrinsicKind_ATOMIC_INT64_FETCH_OR |
    IntrinsicKind_ATOMIC_INT64_FETCH_XOR |
    IntrinsicKind_ATOMIC_UINT8_LOAD |
    IntrinsicKind_ATOMIC_UINT8_STORE |
    IntrinsicKind_ATOMIC_UINT8_SWAP |
    IntrinsicKind_ATOMIC_UINT8_CAS |
    IntrinsicKind_ATOMIC_UINT8_FETCH_ADD |
    IntrinsicKind_ATOMIC_UINT8_FETCH_SUB |
    IntrinsicKind_ATOMIC_UINT8_FETCH_AND |
    IntrinsicKind_ATOMIC_UINT8_FETCH_OR |
    IntrinsicKind_ATOMIC_UINT8_FETCH_XOR |
    IntrinsicKind_ATOMIC_UINT16_LOAD |
    IntrinsicKind_ATOMIC_UINT16_STORE |
    IntrinsicKind_ATOMIC_UINT16_SWAP |
    IntrinsicKind_ATOMIC_UINT16_CAS |
    IntrinsicKind_ATOMIC_UINT16_FETCH_ADD |
    IntrinsicKind_ATOMIC_UINT16_FETCH_SUB |
    IntrinsicKind_ATOMIC_UINT16_FETCH_AND |
    IntrinsicKind_ATOMIC_UINT16_FETCH_OR |
    IntrinsicKind_ATOMIC_UINT16_FETCH_XOR |
    IntrinsicKind_ATOMIC_UINT32_LOAD |
    IntrinsicKind_ATOMIC_UINT32_STORE |
    IntrinsicKind_ATOMIC_UINT32_SWAP |
    IntrinsicKind_ATOMIC_UINT32_CAS |
    IntrinsicKind_ATOMIC_UINT32_FETCH_ADD |
    IntrinsicKind_ATOMIC_UINT32_FETCH_SUB |
    IntrinsicKind_ATOMIC_UINT32_FETCH_AND |
    IntrinsicKind_ATOMIC_UINT32_FETCH_OR |
    IntrinsicKind_ATOMIC_UINT32_FETCH_XOR |
    IntrinsicKind_ATOMIC_UINT64_LOAD |
    IntrinsicKind_ATOMIC_UINT64_STORE |
    IntrinsicKind_ATOMIC_UINT64_SWAP |
    IntrinsicKind_ATOMIC_UINT64_CAS |
    IntrinsicKind_ATOMIC_UINT64_FETCH_ADD |
    IntrinsicKind_ATOMIC_UINT64_FETCH_SUB |
    IntrinsicKind_ATOMIC_UINT64_FETCH_AND |
    IntrinsicKind_ATOMIC_UINT64_FETCH_OR |
    IntrinsicKind_ATOMIC_UINT64_FETCH_XOR |
    IntrinsicKind_ATOMIC_BOOL_LOAD |
    IntrinsicKind_ATOMIC_BOOL_STORE |
    IntrinsicKind_ATOMIC_BOOL_SWAP |
    IntrinsicKind_ATOMIC_BOOL_CAS |
    IntrinsicKind_ATOMIC_REFERENCEBASE_LOAD |
    IntrinsicKind_ATOMIC_REFERENCEBASE_STORE |
    IntrinsicKind_ATOMIC_REFERENCEBASE_SWAP |
    IntrinsicKind_ATOMIC_REFERENCEBASE_CAS |
    IntrinsicKind_ATOMIC_OPTIONREFERENCE_LOAD |
    IntrinsicKind_ATOMIC_OPTIONREFERENCE_STORE |
    IntrinsicKind_ATOMIC_OPTIONREFERENCE_SWAP |
    IntrinsicKind_ATOMIC_OPTIONREFERENCE_CAS |
    IntrinsicKind_BEGIN_CATCH |
    IntrinsicKind_ABS |
    IntrinsicKind_FABS |
    IntrinsicKind_FLOOR |
    IntrinsicKind_CEIL |
    IntrinsicKind_TRUNC |
    IntrinsicKind_SIN |
    IntrinsicKind_COS |
    IntrinsicKind_EXP |
    IntrinsicKind_EXP2 |
    IntrinsicKind_LOG |
    IntrinsicKind_LOG2 |
    IntrinsicKind_LOG10 |
    IntrinsicKind_SQRT |
    IntrinsicKind_ROUND |
    IntrinsicKind_POW |
    IntrinsicKind_POWI |
    IntrinsicKind_BIT_CAST |
    IntrinsicKind_PREINITIALIZE |
    IntrinsicKind_OBJECT_AS |
    IntrinsicKind_IS_NULL |
    IntrinsicKind_GET_TYPE_FOR_TYPE_PARAMETER |
    IntrinsicKind_IS_SUBTYPE_TYPES |
    IntrinsicKind_EXCLUSIVE_SCOPE |
    IntrinsicKind_CANONICALIZE_STRING_BACKING |
    IntrinsicKind_REFERENCE_INVOKE_FINALIZE |
    IntrinsicKind_REFERENCE_WAIT_PENDING |
    IntrinsicKind_REFERENCE_RUNTIME_RUNNING |
    IntrinsicKind_REFERENCE_NANO_TIME |
    IntrinsicKind_REGISTER_FINALIZER

    func bits(): UInt64 {
        match (this) {
            case IntrinsicKind_NOT_INTRINSIC => 0
            case IntrinsicKind_NOT_IMPLEMENTED => 1
            case IntrinsicKind_ARRAY_INIT => 2
            case IntrinsicKind_SIZE_OF => 3
            case IntrinsicKind_ALIGN_OF => 4
            case IntrinsicKind_ARRAY_ACQUIRE_RAW_DATA => 5
            case IntrinsicKind_ARRAY_RELEASE_RAW_DATA => 6
            case IntrinsicKind_ARRAY_BUILT_IN_COPY_TO => 7
            case IntrinsicKind_ARRAY_GET => 8
            case IntrinsicKind_ARRAY_SET => 9
            case IntrinsicKind_ARRAY_GET_UNCHECKED => 10
            case IntrinsicKind_ARRAY_GET_REF_UNCHECKED => 11
            case IntrinsicKind_ARRAY_SET_UNCHECKED => 12
            case IntrinsicKind_ARRAY_SIZE => 13
            case IntrinsicKind_ARRAY_CLONE => 14
            case IntrinsicKind_ARRAY_SLICE_INIT => 15
            case IntrinsicKind_ARRAY_SLICE => 16
            case IntrinsicKind_ARRAY_SLICE_RAWARRAY => 17
            case IntrinsicKind_ARRAY_SLICE_START => 18
            case IntrinsicKind_ARRAY_SLICE_SIZE => 19
            case IntrinsicKind_ARRAY_SLICE_GET_ELEMENT => 20
            case IntrinsicKind_ARRAY_SLICE_GET_ELEMENT_UNCHECKED => 21
            case IntrinsicKind_ARRAY_SLICE_SET_ELEMENT => 22
            case IntrinsicKind_ARRAY_SLICE_SET_ELEMENT_UNCHECKED => 23
            case IntrinsicKind_FILL_IN_STACK_TRACE => 24
            case IntrinsicKind_DECODE_STACK_TRACE => 25
            case IntrinsicKind_DUMP_CURRENT_THREAD_INFO => 26
            case IntrinsicKind_DUMP_ALL_THREADS_INFO => 27
            case IntrinsicKind_CHR => 28
            case IntrinsicKind_ORD => 29
            case IntrinsicKind_CPOINTER_GET_POINTER_ADDRESS => 30
            case IntrinsicKind_CPOINTER_INIT0 => 31
            case IntrinsicKind_CPOINTER_INIT1 => 32
            case IntrinsicKind_CPOINTER_READ => 33
            case IntrinsicKind_CPOINTER_WRITE => 34
            case IntrinsicKind_CPOINTER_ADD => 35
            case IntrinsicKind_CSTRING_INIT => 36
            case IntrinsicKind_CSTRING_CONVERT_CSTR_TO_PTR => 37
            case IntrinsicKind_INOUT_PARAM => 38
            case IntrinsicKind_REGISTER_WATCHED_OBJECT => 39
            case IntrinsicKind_OBJECT_REFEQ => 40
            case IntrinsicKind_RAW_ARRAY_REFEQ => 41
            case IntrinsicKind_FUNC_REFEQ => 42
            case IntrinsicKind_OBJECT_ZERO_VALUE => 43
            case IntrinsicKind_INVOKE_GC => 44
            case IntrinsicKind_SET_GC_THRESHOLD => 45
            case IntrinsicKind_DUMP_CJ_HEAP_DATA => 46
            case IntrinsicKind_GET_GC_COUNT => 47
            case IntrinsicKind_GET_GC_TIME_US => 48
            case IntrinsicKind_GET_GC_FREED_SIZE => 49
            case IntrinsicKind_START_CJ_CPU_PROFILING => 50
            case IntrinsicKind_STOP_CJ_CPU_PROFILING => 51
            case IntrinsicKind_BLACK_BOX => 52
            case IntrinsicKind_GET_MAX_HEAP_SIZE => 53
            case IntrinsicKind_GET_ALLOCATE_HEAP_SIZE => 54
            case IntrinsicKind_GET_REAL_HEAP_SIZE => 55
            case IntrinsicKind_GET_THREAD_NUMBER => 56
            case IntrinsicKind_GET_BLOCKING_THREAD_NUMBER => 57
            case IntrinsicKind_GET_NATIVE_THREAD_NUMBER => 58
            case IntrinsicKind_VARRAY_SET => 59
            case IntrinsicKind_VARRAY_GET => 60
            case IntrinsicKind_FUTURE_INIT => 61
            case IntrinsicKind_FUTURE_IS_COMPLETE => 62
            case IntrinsicKind_FUTURE_WAIT => 63
            case IntrinsicKind_FUTURE_NOTIFYALL => 64
            case IntrinsicKind_IS_THREAD_OBJECT_INITED => 65
            case IntrinsicKind_GET_THREAD_OBJECT => 66
            case IntrinsicKind_SET_THREAD_OBJECT => 67
            case IntrinsicKind_OVERFLOW_CHECKED_ADD => 68
            case IntrinsicKind_OVERFLOW_CHECKED_SUB => 69
            case IntrinsicKind_OVERFLOW_CHECKED_MUL => 70
            case IntrinsicKind_OVERFLOW_CHECKED_DIV => 71
            case IntrinsicKind_OVERFLOW_CHECKED_MOD => 72
            case IntrinsicKind_OVERFLOW_CHECKED_POW => 73
            case IntrinsicKind_OVERFLOW_CHECKED_INC => 74
            case IntrinsicKind_OVERFLOW_CHECKED_DEC => 75
            case IntrinsicKind_OVERFLOW_CHECKED_NEG => 76
            case IntrinsicKind_OVERFLOW_THROWING_ADD => 77
            case IntrinsicKind_OVERFLOW_THROWING_SUB => 78
            case IntrinsicKind_OVERFLOW_THROWING_MUL => 79
            case IntrinsicKind_OVERFLOW_THROWING_DIV => 80
            case IntrinsicKind_OVERFLOW_THROWING_MOD => 81
            case IntrinsicKind_OVERFLOW_THROWING_POW => 82
            case IntrinsicKind_OVERFLOW_THROWING_INC => 83
            case IntrinsicKind_OVERFLOW_THROWING_DEC => 84
            case IntrinsicKind_OVERFLOW_THROWING_NEG => 85
            case IntrinsicKind_OVERFLOW_SATURATING_ADD => 86
            case IntrinsicKind_OVERFLOW_SATURATING_SUB => 87
            case IntrinsicKind_OVERFLOW_SATURATING_MUL => 88
            case IntrinsicKind_OVERFLOW_SATURATING_DIV => 89
            case IntrinsicKind_OVERFLOW_SATURATING_MOD => 90
            case IntrinsicKind_OVERFLOW_SATURATING_POW => 91
            case IntrinsicKind_OVERFLOW_SATURATING_INC => 92
            case IntrinsicKind_OVERFLOW_SATURATING_DEC => 93
            case IntrinsicKind_OVERFLOW_SATURATING_NEG => 94
            case IntrinsicKind_OVERFLOW_WRAPPING_ADD => 95
            case IntrinsicKind_OVERFLOW_WRAPPING_SUB => 96
            case IntrinsicKind_OVERFLOW_WRAPPING_MUL => 97
            case IntrinsicKind_OVERFLOW_WRAPPING_DIV => 98
            case IntrinsicKind_OVERFLOW_WRAPPING_MOD => 99
            case IntrinsicKind_OVERFLOW_WRAPPING_POW => 100
            case IntrinsicKind_OVERFLOW_WRAPPING_INC => 101
            case IntrinsicKind_OVERFLOW_WRAPPING_DEC => 102
            case IntrinsicKind_OVERFLOW_WRAPPING_NEG => 103
            case IntrinsicKind_VECTOR_COMPARE_32 => 104
            case IntrinsicKind_VECTOR_INDEX_BYTE_32 => 105
            case IntrinsicKind_CJ_CORE_CAN_USE_SIMD => 106
            case IntrinsicKind_CJ_TLS_DYN_SET_SESSION_CALLBACK => 107
            case IntrinsicKind_CJ_TLS_DYN_SSL_INIT => 108
            case IntrinsicKind_REFLECTION_INTRINSIC_START_FLAG => 109
            case IntrinsicKind_IS_INTERFACE => 110
            case IntrinsicKind_IS_CLASS => 111
            case IntrinsicKind_IS_PRIMITIVE => 112
            case IntrinsicKind_IS_STRUCT => 113
            case IntrinsicKind_IS_GENERIC => 114
            case IntrinsicKind_IS_TUPLE => 115
            case IntrinsicKind_IS_FUNCTION => 116
            case IntrinsicKind_IS_ENUM => 117
            case IntrinsicKind_IS_BOX => 118
            case IntrinsicKind_GET_OR_CREATE_TYPEINFO_FOR_REFLECT => 119
            case IntrinsicKind_GET_TYPETEMPLATE => 120
            case IntrinsicKind_CHECK_METHOD_ACTUAL_ARGS => 121
            case IntrinsicKind_METHOD_ENTRYPOINT_IS_NULL => 122
            case IntrinsicKind_IS_RELECT_UNSUPPORTED_TYPE => 123
            case IntrinsicKind_GET_TYPE_FOR_ANY => 124
            case IntrinsicKind_GET_TYPE_BY_MANGLED_NAME => 125
            case IntrinsicKind_GET_TYPE_NAME => 126
            case IntrinsicKind_GET_TYPE_BY_QUALIFIED_NAME => 127
            case IntrinsicKind_GET_TYPE_QUALIFIED_NAME_LENGTH => 128
            case IntrinsicKind_GET_TYPE_QUALIFIED_NAME => 129
            case IntrinsicKind_GET_NUM_OF_INTERFACE => 130
            case IntrinsicKind_GET_INTERFACE => 131
            case IntrinsicKind_IS_SUBTYPE => 132
            case IntrinsicKind_GET_TYPE_INFO_MODIFIER => 133
            case IntrinsicKind_GET_TYPE_INFO_ANNOTATIONS => 134
            case IntrinsicKind_GET_OBJ_CLASS => 135
            case IntrinsicKind_GET_SUPER_TYPE_INFO => 136
            case IntrinsicKind_GET_TYPE_ARGS => 137
            case IntrinsicKind_GET_NUM_OF_INSTANCE_METHOD_INFOS => 138
            case IntrinsicKind_GET_INSTANCE_METHOD_INFO => 139
            case IntrinsicKind_GET_NUM_OF_STATIC_METHOD_INFOS => 140
            case IntrinsicKind_GET_STATIC_METHOD_INFO => 141
            case IntrinsicKind_GET_METHOD_NAME => 142
            case IntrinsicKind_GET_METHOD_RETURN_TYPE => 143
            case IntrinsicKind_GET_METHOD_MODIFIER => 144
            case IntrinsicKind_GET_METHOD_ANNOTATIONS => 145
            case IntrinsicKind_APPLY_CJ_METHOD => 146
            case IntrinsicKind_APPLY_CJ_STATIC_METHOD => 147
            case IntrinsicKind_APPLY_CJ_GENERIC_METHOD => 148
            case IntrinsicKind_APPLY_CJ_GENERIC_STATIC_METHOD => 149
            case IntrinsicKind_GET_NUM_OF_ACTUAL_PARAMETERS => 150
            case IntrinsicKind_GET_NUM_OF_GENERIC_PARAMETERS => 151
            case IntrinsicKind_GET_ACTUAL_PARAMETER_INFO => 152
            case IntrinsicKind_GET_GENERIC_PARAMETER_INFO => 153
            case IntrinsicKind_GET_NUM_OF_INSTANCE_FIELD_INFOS => 154
            case IntrinsicKind_GET_INSTANCE_FIELD_INFO => 155
            case IntrinsicKind_GET_NUM_OF_STATIC_FIELD_INFOS => 156
            case IntrinsicKind_GET_STATIC_FIELD_INFO => 157
            case IntrinsicKind_GET_STATIC_FIELD_NAME => 158
            case IntrinsicKind_GET_STATIC_FIELD_TYPE => 159
            case IntrinsicKind_GET_STATIC_FIELD_ANNOTATIONS => 160
            case IntrinsicKind_GET_INSTANCE_FIELD_NAME => 161
            case IntrinsicKind_GET_INSTANCE_FIELD_TYPE => 162
            case IntrinsicKind_GET_INSTANCE_FIELD_ANNOTATIONS => 163
            case IntrinsicKind_GET_INSTANCE_FIELD_MODIFIER => 164
            case IntrinsicKind_GET_STATIC_FIELD_MODIFIER => 165
            case IntrinsicKind_GET_FIELD_VALUE => 166
            case IntrinsicKind_SET_FIELD_VALUE => 167
            case IntrinsicKind_GET_STATIC_FIELD_VALUE => 168
            case IntrinsicKind_SET_STATIC_FIELD_VALUE => 169
            case IntrinsicKind_GET_FIELD_DECLARING_TYPE => 170
            case IntrinsicKind_GET_PARAMETER_INDEX => 171
            case IntrinsicKind_GET_PARAMETER_NAME => 172
            case IntrinsicKind_GET_PARAMETER_TYPE => 173
            case IntrinsicKind_GET_PARAMETER_ANNOTATIONS => 174
            case IntrinsicKind_GET_RELATED_PACKAGE_INF => 175
            case IntrinsicKind_GET_PACKAGE_NAME => 176
            case IntrinsicKind_GET_PACKAGE_NUM_OF_TYPE_INFOS => 177
            case IntrinsicKind_GET_PACKAGE_TYPE_INFO => 178
            case IntrinsicKind_GET_PACKAGE_NUM_OF_GLOBAL_METHODS => 179
            case IntrinsicKind_GET_PACKAGE_GLOBAL_METHOD_INFO => 180
            case IntrinsicKind_GET_PACKAGE_NUM_OF_GLOBAL_FIELD_INFOS => 181
            case IntrinsicKind_GET_PACKAGE_GLOBAL_FIELD_INFO => 182
            case IntrinsicKind_LOAD_PACKAGE => 183
            case IntrinsicKind_GET_PACKAGE_BY_QUALIFIEDNAME => 184
            case IntrinsicKind_GET_PACKAGE_VERSION => 185
            case IntrinsicKind_GET_SUB_PACKAGES => 186
            case IntrinsicKind_GET_NUM_OF_FIELD_TYPES => 187
            case IntrinsicKind_GET_FIELD_TYPES => 188
            case IntrinsicKind_NEW_AND_INIT_OBJECT => 189
            case IntrinsicKind_GET_ASSOCIATED_VALUES => 190
            case IntrinsicKind_GET_NUM_OF_FUNCTION_SIGNATURETYPES => 191
            case IntrinsicKind_GET_FUNCTION_SIGNATURE_TYPES => 192
            case IntrinsicKind_GET_NUM_OF_ENUM_CONSTRUCTOR_INFOS => 193
            case IntrinsicKind_GET_ENUM_CONSTRUCTOR_INFO => 194
            case IntrinsicKind_GET_ENUM_CONSTRUCTOR_NAME => 195
            case IntrinsicKind_GET_ENUM_CONSTRUCTOR_INFO_FROM_ANY => 196
            case IntrinsicKind_REFLECTION_INTRINSIC_END_FLAG => 197
            case IntrinsicKind_SLEEP => 198
            case IntrinsicKind_SOURCE_FILE => 199
            case IntrinsicKind_SOURCE_LINE => 200
            case IntrinsicKind_IDENTITY_HASHCODE => 201
            case IntrinsicKind_IDENTITY_HASHCODE_FOR_ARRAY => 202
            case IntrinsicKind_ATOMIC_LOAD => 203
            case IntrinsicKind_ATOMIC_STORE => 204
            case IntrinsicKind_ATOMIC_SWAP => 205
            case IntrinsicKind_ATOMIC_COMPARE_AND_SWAP => 206
            case IntrinsicKind_ATOMIC_FETCH_ADD => 207
            case IntrinsicKind_ATOMIC_FETCH_SUB => 208
            case IntrinsicKind_ATOMIC_FETCH_AND => 209
            case IntrinsicKind_ATOMIC_FETCH_OR => 210
            case IntrinsicKind_ATOMIC_FETCH_XOR => 211
            case IntrinsicKind_MUTEX_INIT => 212
            case IntrinsicKind_CJ_MUTEX_LOCK => 213
            case IntrinsicKind_MUTEX_TRY_LOCK => 214
            case IntrinsicKind_MUTEX_CHECK_STATUS => 215
            case IntrinsicKind_MUTEX_UNLOCK => 216
            case IntrinsicKind_WAITQUEUE_INIT => 217
            case IntrinsicKind_MONITOR_INIT => 218
            case IntrinsicKind_MOITIOR_WAIT => 219
            case IntrinsicKind_MOITIOR_NOTIFY => 220
            case IntrinsicKind_MOITIOR_NOTIFY_ALL => 221
            case IntrinsicKind_MULTICONDITION_WAIT => 222
            case IntrinsicKind_MULTICONDITION_NOTIFY => 223
            case IntrinsicKind_MULTICONDITION_NOTIFY_ALL => 224
            case IntrinsicKind_CROSS_ACCESS_BARRIER => 225
            case IntrinsicKind_CREATE_EXPORT_HANDLE => 226
            case IntrinsicKind_GET_EXPORTED_REF => 227
            case IntrinsicKind_REMOVE_EXPORTED_REF => 228
            case IntrinsicKind_GET_JSLAMBDA_ADDR => 229
            case IntrinsicKind_FFI_CJ_AST_LEX => 230
            case IntrinsicKind_FFI_CJ_AST_PARSEEXPR => 231
            case IntrinsicKind_FFI_CJ_AST_PARSEDECL => 232
            case IntrinsicKind_FFI_CJ_AST_PARSE_PROPMEMBERDECL => 233
            case IntrinsicKind_FFI_CJ_AST_PARSE_PRICONSTRUCTOR => 234
            case IntrinsicKind_FFI_CJ_AST_PARSE_PATTERN => 235
            case IntrinsicKind_FFI_CJ_AST_PARSE_TYPE => 236
            case IntrinsicKind_FFI_CJ_AST_PARSETOPLEVEL => 237
            case IntrinsicKind_FFI_CJ_AST_DIAGREPORT => 238
            case IntrinsicKind_FFI_CJ_PARENT_CONTEXT => 239
            case IntrinsicKind_FFI_CJ_MACRO_ITEM_INFO => 240
            case IntrinsicKind_FFI_CJ_GET_CHILD_MESSAGES => 241
            case IntrinsicKind_FFI_CJ_CHECK_ADD_SPACE => 242
            case IntrinsicKind_CG_UNSAFE_BEGIN => 243
            case IntrinsicKind_CG_UNSAFE_END => 244
            case IntrinsicKind_STRLEN => 245
            case IntrinsicKind_MEMCPY_S => 246
            case IntrinsicKind_MEMSET_S => 247
            case IntrinsicKind_FREE => 248
            case IntrinsicKind_MALLOC => 249
            case IntrinsicKind_STRCMP => 250
            case IntrinsicKind_MEMCMP => 251
            case IntrinsicKind_STRNCMP => 252
            case IntrinsicKind_STRCASECMP => 253
            case IntrinsicKind_ATOMIC_INT8_LOAD => 254
            case IntrinsicKind_ATOMIC_INT8_STORE => 255
            case IntrinsicKind_ATOMIC_INT8_SWAP => 256
            case IntrinsicKind_ATOMIC_INT8_CAS => 257
            case IntrinsicKind_ATOMIC_INT8_FETCH_ADD => 258
            case IntrinsicKind_ATOMIC_INT8_FETCH_SUB => 259
            case IntrinsicKind_ATOMIC_INT8_FETCH_AND => 260
            case IntrinsicKind_ATOMIC_INT8_FETCH_OR => 261
            case IntrinsicKind_ATOMIC_INT8_FETCH_XOR => 262
            case IntrinsicKind_ATOMIC_INT16_LOAD => 263
            case IntrinsicKind_ATOMIC_INT16_STORE => 264
            case IntrinsicKind_ATOMIC_INT16_SWAP => 265
            case IntrinsicKind_ATOMIC_INT16_CAS => 266
            case IntrinsicKind_ATOMIC_INT16_FETCH_ADD => 267
            case IntrinsicKind_ATOMIC_INT16_FETCH_SUB => 268
            case IntrinsicKind_ATOMIC_INT16_FETCH_AND => 269
            case IntrinsicKind_ATOMIC_INT16_FETCH_OR => 270
            case IntrinsicKind_ATOMIC_INT16_FETCH_XOR => 271
            case IntrinsicKind_ATOMIC_INT32_LOAD => 272
            case IntrinsicKind_ATOMIC_INT32_STORE => 273
            case IntrinsicKind_ATOMIC_INT32_SWAP => 274
            case IntrinsicKind_ATOMIC_INT32_CAS => 275
            case IntrinsicKind_ATOMIC_INT32_FETCH_ADD => 276
            case IntrinsicKind_ATOMIC_INT32_FETCH_SUB => 277
            case IntrinsicKind_ATOMIC_INT32_FETCH_AND => 278
            case IntrinsicKind_ATOMIC_INT32_FETCH_OR => 279
            case IntrinsicKind_ATOMIC_INT32_FETCH_XOR => 280
            case IntrinsicKind_ATOMIC_INT64_LOAD => 281
            case IntrinsicKind_ATOMIC_INT64_STORE => 282
            case IntrinsicKind_ATOMIC_INT64_SWAP => 283
            case IntrinsicKind_ATOMIC_INT64_CAS => 284
            case IntrinsicKind_ATOMIC_INT64_FETCH_ADD => 285
            case IntrinsicKind_ATOMIC_INT64_FETCH_SUB => 286
            case IntrinsicKind_ATOMIC_INT64_FETCH_AND => 287
            case IntrinsicKind_ATOMIC_INT64_FETCH_OR => 288
            case IntrinsicKind_ATOMIC_INT64_FETCH_XOR => 289
            case IntrinsicKind_ATOMIC_UINT8_LOAD => 290
            case IntrinsicKind_ATOMIC_UINT8_STORE => 291
            case IntrinsicKind_ATOMIC_UINT8_SWAP => 292
            case IntrinsicKind_ATOMIC_UINT8_CAS => 293
            case IntrinsicKind_ATOMIC_UINT8_FETCH_ADD => 294
            case IntrinsicKind_ATOMIC_UINT8_FETCH_SUB => 295
            case IntrinsicKind_ATOMIC_UINT8_FETCH_AND => 296
            case IntrinsicKind_ATOMIC_UINT8_FETCH_OR => 297
            case IntrinsicKind_ATOMIC_UINT8_FETCH_XOR => 298
            case IntrinsicKind_ATOMIC_UINT16_LOAD => 299
            case IntrinsicKind_ATOMIC_UINT16_STORE => 300
            case IntrinsicKind_ATOMIC_UINT16_SWAP => 301
            case IntrinsicKind_ATOMIC_UINT16_CAS => 302
            case IntrinsicKind_ATOMIC_UINT16_FETCH_ADD => 303
            case IntrinsicKind_ATOMIC_UINT16_FETCH_SUB => 304
            case IntrinsicKind_ATOMIC_UINT16_FETCH_AND => 305
            case IntrinsicKind_ATOMIC_UINT16_FETCH_OR => 306
            case IntrinsicKind_ATOMIC_UINT16_FETCH_XOR => 307
            case IntrinsicKind_ATOMIC_UINT32_LOAD => 308
            case IntrinsicKind_ATOMIC_UINT32_STORE => 309
            case IntrinsicKind_ATOMIC_UINT32_SWAP => 310
            case IntrinsicKind_ATOMIC_UINT32_CAS => 311
            case IntrinsicKind_ATOMIC_UINT32_FETCH_ADD => 312
            case IntrinsicKind_ATOMIC_UINT32_FETCH_SUB => 313
            case IntrinsicKind_ATOMIC_UINT32_FETCH_AND => 314
            case IntrinsicKind_ATOMIC_UINT32_FETCH_OR => 315
            case IntrinsicKind_ATOMIC_UINT32_FETCH_XOR => 316
            case IntrinsicKind_ATOMIC_UINT64_LOAD => 317
            case IntrinsicKind_ATOMIC_UINT64_STORE => 318
            case IntrinsicKind_ATOMIC_UINT64_SWAP => 319
            case IntrinsicKind_ATOMIC_UINT64_CAS => 320
            case IntrinsicKind_ATOMIC_UINT64_FETCH_ADD => 321
            case IntrinsicKind_ATOMIC_UINT64_FETCH_SUB => 322
            case IntrinsicKind_ATOMIC_UINT64_FETCH_AND => 323
            case IntrinsicKind_ATOMIC_UINT64_FETCH_OR => 324
            case IntrinsicKind_ATOMIC_UINT64_FETCH_XOR => 325
            case IntrinsicKind_ATOMIC_BOOL_LOAD => 326
            case IntrinsicKind_ATOMIC_BOOL_STORE => 327
            case IntrinsicKind_ATOMIC_BOOL_SWAP => 328
            case IntrinsicKind_ATOMIC_BOOL_CAS => 329
            case IntrinsicKind_ATOMIC_REFERENCEBASE_LOAD => 330
            case IntrinsicKind_ATOMIC_REFERENCEBASE_STORE => 331
            case IntrinsicKind_ATOMIC_REFERENCEBASE_SWAP => 332
            case IntrinsicKind_ATOMIC_REFERENCEBASE_CAS => 333
            case IntrinsicKind_ATOMIC_OPTIONREFERENCE_LOAD => 334
            case IntrinsicKind_ATOMIC_OPTIONREFERENCE_STORE => 335
            case IntrinsicKind_ATOMIC_OPTIONREFERENCE_SWAP => 336
            case IntrinsicKind_ATOMIC_OPTIONREFERENCE_CAS => 337
            case IntrinsicKind_BEGIN_CATCH => 338
            case IntrinsicKind_ABS => 339
            case IntrinsicKind_FABS => 340
            case IntrinsicKind_FLOOR => 341
            case IntrinsicKind_CEIL => 342
            case IntrinsicKind_TRUNC => 343
            case IntrinsicKind_SIN => 344
            case IntrinsicKind_COS => 345
            case IntrinsicKind_EXP => 346
            case IntrinsicKind_EXP2 => 347
            case IntrinsicKind_LOG => 348
            case IntrinsicKind_LOG2 => 349
            case IntrinsicKind_LOG10 => 350
            case IntrinsicKind_SQRT => 351
            case IntrinsicKind_ROUND => 352
            case IntrinsicKind_POW => 353
            case IntrinsicKind_POWI => 354
            case IntrinsicKind_BIT_CAST => 355
            case IntrinsicKind_PREINITIALIZE => 356
            case IntrinsicKind_OBJECT_AS => 357
            case IntrinsicKind_IS_NULL => 358
            case IntrinsicKind_GET_TYPE_FOR_TYPE_PARAMETER => 359
            case IntrinsicKind_IS_SUBTYPE_TYPES => 360
            case IntrinsicKind_EXCLUSIVE_SCOPE => 361
            case IntrinsicKind_CANONICALIZE_STRING_BACKING => 362
            case IntrinsicKind_REFERENCE_INVOKE_FINALIZE => 363
            case IntrinsicKind_REFERENCE_WAIT_PENDING => 364
            case IntrinsicKind_REFERENCE_RUNTIME_RUNNING => 365
            case IntrinsicKind_REFERENCE_NANO_TIME => 366
            case IntrinsicKind_REGISTER_FINALIZER => 367
        }
    }

    static func decode(bits: UInt64): CHIRFormat_IntrinsicKind {
        match (bits) {
            case 0 => IntrinsicKind_NOT_INTRINSIC
            case 1 => IntrinsicKind_NOT_IMPLEMENTED
            case 2 => IntrinsicKind_ARRAY_INIT
            case 3 => IntrinsicKind_SIZE_OF
            case 4 => IntrinsicKind_ALIGN_OF
            case 5 => IntrinsicKind_ARRAY_ACQUIRE_RAW_DATA
            case 6 => IntrinsicKind_ARRAY_RELEASE_RAW_DATA
            case 7 => IntrinsicKind_ARRAY_BUILT_IN_COPY_TO
            case 8 => IntrinsicKind_ARRAY_GET
            case 9 => IntrinsicKind_ARRAY_SET
            case 10 => IntrinsicKind_ARRAY_GET_UNCHECKED
            case 11 => IntrinsicKind_ARRAY_GET_REF_UNCHECKED
            case 12 => IntrinsicKind_ARRAY_SET_UNCHECKED
            case 13 => IntrinsicKind_ARRAY_SIZE
            case 14 => IntrinsicKind_ARRAY_CLONE
            case 15 => IntrinsicKind_ARRAY_SLICE_INIT
            case 16 => IntrinsicKind_ARRAY_SLICE
            case 17 => IntrinsicKind_ARRAY_SLICE_RAWARRAY
            case 18 => IntrinsicKind_ARRAY_SLICE_START
            case 19 => IntrinsicKind_ARRAY_SLICE_SIZE
            case 20 => IntrinsicKind_ARRAY_SLICE_GET_ELEMENT
            case 21 => IntrinsicKind_ARRAY_SLICE_GET_ELEMENT_UNCHECKED
            case 22 => IntrinsicKind_ARRAY_SLICE_SET_ELEMENT
            case 23 => IntrinsicKind_ARRAY_SLICE_SET_ELEMENT_UNCHECKED
            case 24 => IntrinsicKind_FILL_IN_STACK_TRACE
            case 25 => IntrinsicKind_DECODE_STACK_TRACE
            case 26 => IntrinsicKind_DUMP_CURRENT_THREAD_INFO
            case 27 => IntrinsicKind_DUMP_ALL_THREADS_INFO
            case 28 => IntrinsicKind_CHR
            case 29 => IntrinsicKind_ORD
            case 30 => IntrinsicKind_CPOINTER_GET_POINTER_ADDRESS
            case 31 => IntrinsicKind_CPOINTER_INIT0
            case 32 => IntrinsicKind_CPOINTER_INIT1
            case 33 => IntrinsicKind_CPOINTER_READ
            case 34 => IntrinsicKind_CPOINTER_WRITE
            case 35 => IntrinsicKind_CPOINTER_ADD
            case 36 => IntrinsicKind_CSTRING_INIT
            case 37 => IntrinsicKind_CSTRING_CONVERT_CSTR_TO_PTR
            case 38 => IntrinsicKind_INOUT_PARAM
            case 39 => IntrinsicKind_REGISTER_WATCHED_OBJECT
            case 40 => IntrinsicKind_OBJECT_REFEQ
            case 41 => IntrinsicKind_RAW_ARRAY_REFEQ
            case 42 => IntrinsicKind_FUNC_REFEQ
            case 43 => IntrinsicKind_OBJECT_ZERO_VALUE
            case 44 => IntrinsicKind_INVOKE_GC
            case 45 => IntrinsicKind_SET_GC_THRESHOLD
            case 46 => IntrinsicKind_DUMP_CJ_HEAP_DATA
            case 47 => IntrinsicKind_GET_GC_COUNT
            case 48 => IntrinsicKind_GET_GC_TIME_US
            case 49 => IntrinsicKind_GET_GC_FREED_SIZE
            case 50 => IntrinsicKind_START_CJ_CPU_PROFILING
            case 51 => IntrinsicKind_STOP_CJ_CPU_PROFILING
            case 52 => IntrinsicKind_BLACK_BOX
            case 53 => IntrinsicKind_GET_MAX_HEAP_SIZE
            case 54 => IntrinsicKind_GET_ALLOCATE_HEAP_SIZE
            case 55 => IntrinsicKind_GET_REAL_HEAP_SIZE
            case 56 => IntrinsicKind_GET_THREAD_NUMBER
            case 57 => IntrinsicKind_GET_BLOCKING_THREAD_NUMBER
            case 58 => IntrinsicKind_GET_NATIVE_THREAD_NUMBER
            case 59 => IntrinsicKind_VARRAY_SET
            case 60 => IntrinsicKind_VARRAY_GET
            case 61 => IntrinsicKind_FUTURE_INIT
            case 62 => IntrinsicKind_FUTURE_IS_COMPLETE
            case 63 => IntrinsicKind_FUTURE_WAIT
            case 64 => IntrinsicKind_FUTURE_NOTIFYALL
            case 65 => IntrinsicKind_IS_THREAD_OBJECT_INITED
            case 66 => IntrinsicKind_GET_THREAD_OBJECT
            case 67 => IntrinsicKind_SET_THREAD_OBJECT
            case 68 => IntrinsicKind_OVERFLOW_CHECKED_ADD
            case 69 => IntrinsicKind_OVERFLOW_CHECKED_SUB
            case 70 => IntrinsicKind_OVERFLOW_CHECKED_MUL
            case 71 => IntrinsicKind_OVERFLOW_CHECKED_DIV
            case 72 => IntrinsicKind_OVERFLOW_CHECKED_MOD
            case 73 => IntrinsicKind_OVERFLOW_CHECKED_POW
            case 74 => IntrinsicKind_OVERFLOW_CHECKED_INC
            case 75 => IntrinsicKind_OVERFLOW_CHECKED_DEC
            case 76 => IntrinsicKind_OVERFLOW_CHECKED_NEG
            case 77 => IntrinsicKind_OVERFLOW_THROWING_ADD
            case 78 => IntrinsicKind_OVERFLOW_THROWING_SUB
            case 79 => IntrinsicKind_OVERFLOW_THROWING_MUL
            case 80 => IntrinsicKind_OVERFLOW_THROWING_DIV
            case 81 => IntrinsicKind_OVERFLOW_THROWING_MOD
            case 82 => IntrinsicKind_OVERFLOW_THROWING_POW
            case 83 => IntrinsicKind_OVERFLOW_THROWING_INC
            case 84 => IntrinsicKind_OVERFLOW_THROWING_DEC
            case 85 => IntrinsicKind_OVERFLOW_THROWING_NEG
            case 86 => IntrinsicKind_OVERFLOW_SATURATING_ADD
            case 87 => IntrinsicKind_OVERFLOW_SATURATING_SUB
            case 88 => IntrinsicKind_OVERFLOW_SATURATING_MUL
            case 89 => IntrinsicKind_OVERFLOW_SATURATING_DIV
            case 90 => IntrinsicKind_OVERFLOW_SATURATING_MOD
            case 91 => IntrinsicKind_OVERFLOW_SATURATING_POW
            case 92 => IntrinsicKind_OVERFLOW_SATURATING_INC
            case 93 => IntrinsicKind_OVERFLOW_SATURATING_DEC
            case 94 => IntrinsicKind_OVERFLOW_SATURATING_NEG
            case 95 => IntrinsicKind_OVERFLOW_WRAPPING_ADD
            case 96 => IntrinsicKind_OVERFLOW_WRAPPING_SUB
            case 97 => IntrinsicKind_OVERFLOW_WRAPPING_MUL
            case 98 => IntrinsicKind_OVERFLOW_WRAPPING_DIV
            case 99 => IntrinsicKind_OVERFLOW_WRAPPING_MOD
            case 100 => IntrinsicKind_OVERFLOW_WRAPPING_POW
            case 101 => IntrinsicKind_OVERFLOW_WRAPPING_INC
            case 102 => IntrinsicKind_OVERFLOW_WRAPPING_DEC
            case 103 => IntrinsicKind_OVERFLOW_WRAPPING_NEG
            case 104 => IntrinsicKind_VECTOR_COMPARE_32
            case 105 => IntrinsicKind_VECTOR_INDEX_BYTE_32
            case 106 => IntrinsicKind_CJ_CORE_CAN_USE_SIMD
            case 107 => IntrinsicKind_CJ_TLS_DYN_SET_SESSION_CALLBACK
            case 108 => IntrinsicKind_CJ_TLS_DYN_SSL_INIT
            case 109 => IntrinsicKind_REFLECTION_INTRINSIC_START_FLAG
            case 110 => IntrinsicKind_IS_INTERFACE
            case 111 => IntrinsicKind_IS_CLASS
            case 112 => IntrinsicKind_IS_PRIMITIVE
            case 113 => IntrinsicKind_IS_STRUCT
            case 114 => IntrinsicKind_IS_GENERIC
            case 115 => IntrinsicKind_IS_TUPLE
            case 116 => IntrinsicKind_IS_FUNCTION
            case 117 => IntrinsicKind_IS_ENUM
            case 118 => IntrinsicKind_IS_BOX
            case 119 => IntrinsicKind_GET_OR_CREATE_TYPEINFO_FOR_REFLECT
            case 120 => IntrinsicKind_GET_TYPETEMPLATE
            case 121 => IntrinsicKind_CHECK_METHOD_ACTUAL_ARGS
            case 122 => IntrinsicKind_METHOD_ENTRYPOINT_IS_NULL
            case 123 => IntrinsicKind_IS_RELECT_UNSUPPORTED_TYPE
            case 124 => IntrinsicKind_GET_TYPE_FOR_ANY
            case 125 => IntrinsicKind_GET_TYPE_BY_MANGLED_NAME
            case 126 => IntrinsicKind_GET_TYPE_NAME
            case 127 => IntrinsicKind_GET_TYPE_BY_QUALIFIED_NAME
            case 128 => IntrinsicKind_GET_TYPE_QUALIFIED_NAME_LENGTH
            case 129 => IntrinsicKind_GET_TYPE_QUALIFIED_NAME
            case 130 => IntrinsicKind_GET_NUM_OF_INTERFACE
            case 131 => IntrinsicKind_GET_INTERFACE
            case 132 => IntrinsicKind_IS_SUBTYPE
            case 133 => IntrinsicKind_GET_TYPE_INFO_MODIFIER
            case 134 => IntrinsicKind_GET_TYPE_INFO_ANNOTATIONS
            case 135 => IntrinsicKind_GET_OBJ_CLASS
            case 136 => IntrinsicKind_GET_SUPER_TYPE_INFO
            case 137 => IntrinsicKind_GET_TYPE_ARGS
            case 138 => IntrinsicKind_GET_NUM_OF_INSTANCE_METHOD_INFOS
            case 139 => IntrinsicKind_GET_INSTANCE_METHOD_INFO
            case 140 => IntrinsicKind_GET_NUM_OF_STATIC_METHOD_INFOS
            case 141 => IntrinsicKind_GET_STATIC_METHOD_INFO
            case 142 => IntrinsicKind_GET_METHOD_NAME
            case 143 => IntrinsicKind_GET_METHOD_RETURN_TYPE
            case 144 => IntrinsicKind_GET_METHOD_MODIFIER
            case 145 => IntrinsicKind_GET_METHOD_ANNOTATIONS
            case 146 => IntrinsicKind_APPLY_CJ_METHOD
            case 147 => IntrinsicKind_APPLY_CJ_STATIC_METHOD
            case 148 => IntrinsicKind_APPLY_CJ_GENERIC_METHOD
            case 149 => IntrinsicKind_APPLY_CJ_GENERIC_STATIC_METHOD
            case 150 => IntrinsicKind_GET_NUM_OF_ACTUAL_PARAMETERS
            case 151 => IntrinsicKind_GET_NUM_OF_GENERIC_PARAMETERS
            case 152 => IntrinsicKind_GET_ACTUAL_PARAMETER_INFO
            case 153 => IntrinsicKind_GET_GENERIC_PARAMETER_INFO
            case 154 => IntrinsicKind_GET_NUM_OF_INSTANCE_FIELD_INFOS
            case 155 => IntrinsicKind_GET_INSTANCE_FIELD_INFO
            case 156 => IntrinsicKind_GET_NUM_OF_STATIC_FIELD_INFOS
            case 157 => IntrinsicKind_GET_STATIC_FIELD_INFO
            case 158 => IntrinsicKind_GET_STATIC_FIELD_NAME
            case 159 => IntrinsicKind_GET_STATIC_FIELD_TYPE
            case 160 => IntrinsicKind_GET_STATIC_FIELD_ANNOTATIONS
            case 161 => IntrinsicKind_GET_INSTANCE_FIELD_NAME
            case 162 => IntrinsicKind_GET_INSTANCE_FIELD_TYPE
            case 163 => IntrinsicKind_GET_INSTANCE_FIELD_ANNOTATIONS
            case 164 => IntrinsicKind_GET_INSTANCE_FIELD_MODIFIER
            case 165 => IntrinsicKind_GET_STATIC_FIELD_MODIFIER
            case 166 => IntrinsicKind_GET_FIELD_VALUE
            case 167 => IntrinsicKind_SET_FIELD_VALUE
            case 168 => IntrinsicKind_GET_STATIC_FIELD_VALUE
            case 169 => IntrinsicKind_SET_STATIC_FIELD_VALUE
            case 170 => IntrinsicKind_GET_FIELD_DECLARING_TYPE
            case 171 => IntrinsicKind_GET_PARAMETER_INDEX
            case 172 => IntrinsicKind_GET_PARAMETER_NAME
            case 173 => IntrinsicKind_GET_PARAMETER_TYPE
            case 174 => IntrinsicKind_GET_PARAMETER_ANNOTATIONS
            case 175 => IntrinsicKind_GET_RELATED_PACKAGE_INF
            case 176 => IntrinsicKind_GET_PACKAGE_NAME
            case 177 => IntrinsicKind_GET_PACKAGE_NUM_OF_TYPE_INFOS
            case 178 => IntrinsicKind_GET_PACKAGE_TYPE_INFO
            case 179 => IntrinsicKind_GET_PACKAGE_NUM_OF_GLOBAL_METHODS
            case 180 => IntrinsicKind_GET_PACKAGE_GLOBAL_METHOD_INFO
            case 181 => IntrinsicKind_GET_PACKAGE_NUM_OF_GLOBAL_FIELD_INFOS
            case 182 => IntrinsicKind_GET_PACKAGE_GLOBAL_FIELD_INFO
            case 183 => IntrinsicKind_LOAD_PACKAGE
            case 184 => IntrinsicKind_GET_PACKAGE_BY_QUALIFIEDNAME
            case 185 => IntrinsicKind_GET_PACKAGE_VERSION
            case 186 => IntrinsicKind_GET_SUB_PACKAGES
            case 187 => IntrinsicKind_GET_NUM_OF_FIELD_TYPES
            case 188 => IntrinsicKind_GET_FIELD_TYPES
            case 189 => IntrinsicKind_NEW_AND_INIT_OBJECT
            case 190 => IntrinsicKind_GET_ASSOCIATED_VALUES
            case 191 => IntrinsicKind_GET_NUM_OF_FUNCTION_SIGNATURETYPES
            case 192 => IntrinsicKind_GET_FUNCTION_SIGNATURE_TYPES
            case 193 => IntrinsicKind_GET_NUM_OF_ENUM_CONSTRUCTOR_INFOS
            case 194 => IntrinsicKind_GET_ENUM_CONSTRUCTOR_INFO
            case 195 => IntrinsicKind_GET_ENUM_CONSTRUCTOR_NAME
            case 196 => IntrinsicKind_GET_ENUM_CONSTRUCTOR_INFO_FROM_ANY
            case 197 => IntrinsicKind_REFLECTION_INTRINSIC_END_FLAG
            case 198 => IntrinsicKind_SLEEP
            case 199 => IntrinsicKind_SOURCE_FILE
            case 200 => IntrinsicKind_SOURCE_LINE
            case 201 => IntrinsicKind_IDENTITY_HASHCODE
            case 202 => IntrinsicKind_IDENTITY_HASHCODE_FOR_ARRAY
            case 203 => IntrinsicKind_ATOMIC_LOAD
            case 204 => IntrinsicKind_ATOMIC_STORE
            case 205 => IntrinsicKind_ATOMIC_SWAP
            case 206 => IntrinsicKind_ATOMIC_COMPARE_AND_SWAP
            case 207 => IntrinsicKind_ATOMIC_FETCH_ADD
            case 208 => IntrinsicKind_ATOMIC_FETCH_SUB
            case 209 => IntrinsicKind_ATOMIC_FETCH_AND
            case 210 => IntrinsicKind_ATOMIC_FETCH_OR
            case 211 => IntrinsicKind_ATOMIC_FETCH_XOR
            case 212 => IntrinsicKind_MUTEX_INIT
            case 213 => IntrinsicKind_CJ_MUTEX_LOCK
            case 214 => IntrinsicKind_MUTEX_TRY_LOCK
            case 215 => IntrinsicKind_MUTEX_CHECK_STATUS
            case 216 => IntrinsicKind_MUTEX_UNLOCK
            case 217 => IntrinsicKind_WAITQUEUE_INIT
            case 218 => IntrinsicKind_MONITOR_INIT
            case 219 => IntrinsicKind_MOITIOR_WAIT
            case 220 => IntrinsicKind_MOITIOR_NOTIFY
            case 221 => IntrinsicKind_MOITIOR_NOTIFY_ALL
            case 222 => IntrinsicKind_MULTICONDITION_WAIT
            case 223 => IntrinsicKind_MULTICONDITION_NOTIFY
            case 224 => IntrinsicKind_MULTICONDITION_NOTIFY_ALL
            case 225 => IntrinsicKind_CROSS_ACCESS_BARRIER
            case 226 => IntrinsicKind_CREATE_EXPORT_HANDLE
            case 227 => IntrinsicKind_GET_EXPORTED_REF
            case 228 => IntrinsicKind_REMOVE_EXPORTED_REF
            case 229 => IntrinsicKind_GET_JSLAMBDA_ADDR
            case 230 => IntrinsicKind_FFI_CJ_AST_LEX
            case 231 => IntrinsicKind_FFI_CJ_AST_PARSEEXPR
            case 232 => IntrinsicKind_FFI_CJ_AST_PARSEDECL
            case 233 => IntrinsicKind_FFI_CJ_AST_PARSE_PROPMEMBERDECL
            case 234 => IntrinsicKind_FFI_CJ_AST_PARSE_PRICONSTRUCTOR
            case 235 => IntrinsicKind_FFI_CJ_AST_PARSE_PATTERN
            case 236 => IntrinsicKind_FFI_CJ_AST_PARSE_TYPE
            case 237 => IntrinsicKind_FFI_CJ_AST_PARSETOPLEVEL
            case 238 => IntrinsicKind_FFI_CJ_AST_DIAGREPORT
            case 239 => IntrinsicKind_FFI_CJ_PARENT_CONTEXT
            case 240 => IntrinsicKind_FFI_CJ_MACRO_ITEM_INFO
            case 241 => IntrinsicKind_FFI_CJ_GET_CHILD_MESSAGES
            case 242 => IntrinsicKind_FFI_CJ_CHECK_ADD_SPACE
            case 243 => IntrinsicKind_CG_UNSAFE_BEGIN
            case 244 => IntrinsicKind_CG_UNSAFE_END
            case 245 => IntrinsicKind_STRLEN
            case 246 => IntrinsicKind_MEMCPY_S
            case 247 => IntrinsicKind_MEMSET_S
            case 248 => IntrinsicKind_FREE
            case 249 => IntrinsicKind_MALLOC
            case 250 => IntrinsicKind_STRCMP
            case 251 => IntrinsicKind_MEMCMP
            case 252 => IntrinsicKind_STRNCMP
            case 253 => IntrinsicKind_STRCASECMP
            case 254 => IntrinsicKind_ATOMIC_INT8_LOAD
            case 255 => IntrinsicKind_ATOMIC_INT8_STORE
            case 256 => IntrinsicKind_ATOMIC_INT8_SWAP
            case 257 => IntrinsicKind_ATOMIC_INT8_CAS
            case 258 => IntrinsicKind_ATOMIC_INT8_FETCH_ADD
            case 259 => IntrinsicKind_ATOMIC_INT8_FETCH_SUB
            case 260 => IntrinsicKind_ATOMIC_INT8_FETCH_AND
            case 261 => IntrinsicKind_ATOMIC_INT8_FETCH_OR
            case 262 => IntrinsicKind_ATOMIC_INT8_FETCH_XOR
            case 263 => IntrinsicKind_ATOMIC_INT16_LOAD
            case 264 => IntrinsicKind_ATOMIC_INT16_STORE
            case 265 => IntrinsicKind_ATOMIC_INT16_SWAP
            case 266 => IntrinsicKind_ATOMIC_INT16_CAS
            case 267 => IntrinsicKind_ATOMIC_INT16_FETCH_ADD
            case 268 => IntrinsicKind_ATOMIC_INT16_FETCH_SUB
            case 269 => IntrinsicKind_ATOMIC_INT16_FETCH_AND
            case 270 => IntrinsicKind_ATOMIC_INT16_FETCH_OR
            case 271 => IntrinsicKind_ATOMIC_INT16_FETCH_XOR
            case 272 => IntrinsicKind_ATOMIC_INT32_LOAD
            case 273 => IntrinsicKind_ATOMIC_INT32_STORE
            case 274 => IntrinsicKind_ATOMIC_INT32_SWAP
            case 275 => IntrinsicKind_ATOMIC_INT32_CAS
            case 276 => IntrinsicKind_ATOMIC_INT32_FETCH_ADD
            case 277 => IntrinsicKind_ATOMIC_INT32_FETCH_SUB
            case 278 => IntrinsicKind_ATOMIC_INT32_FETCH_AND
            case 279 => IntrinsicKind_ATOMIC_INT32_FETCH_OR
            case 280 => IntrinsicKind_ATOMIC_INT32_FETCH_XOR
            case 281 => IntrinsicKind_ATOMIC_INT64_LOAD
            case 282 => IntrinsicKind_ATOMIC_INT64_STORE
            case 283 => IntrinsicKind_ATOMIC_INT64_SWAP
            case 284 => IntrinsicKind_ATOMIC_INT64_CAS
            case 285 => IntrinsicKind_ATOMIC_INT64_FETCH_ADD
            case 286 => IntrinsicKind_ATOMIC_INT64_FETCH_SUB
            case 287 => IntrinsicKind_ATOMIC_INT64_FETCH_AND
            case 288 => IntrinsicKind_ATOMIC_INT64_FETCH_OR
            case 289 => IntrinsicKind_ATOMIC_INT64_FETCH_XOR
            case 290 => IntrinsicKind_ATOMIC_UINT8_LOAD
            case 291 => IntrinsicKind_ATOMIC_UINT8_STORE
            case 292 => IntrinsicKind_ATOMIC_UINT8_SWAP
            case 293 => IntrinsicKind_ATOMIC_UINT8_CAS
            case 294 => IntrinsicKind_ATOMIC_UINT8_FETCH_ADD
            case 295 => IntrinsicKind_ATOMIC_UINT8_FETCH_SUB
            case 296 => IntrinsicKind_ATOMIC_UINT8_FETCH_AND
            case 297 => IntrinsicKind_ATOMIC_UINT8_FETCH_OR
            case 298 => IntrinsicKind_ATOMIC_UINT8_FETCH_XOR
            case 299 => IntrinsicKind_ATOMIC_UINT16_LOAD
            case 300 => IntrinsicKind_ATOMIC_UINT16_STORE
            case 301 => IntrinsicKind_ATOMIC_UINT16_SWAP
            case 302 => IntrinsicKind_ATOMIC_UINT16_CAS
            case 303 => IntrinsicKind_ATOMIC_UINT16_FETCH_ADD
            case 304 => IntrinsicKind_ATOMIC_UINT16_FETCH_SUB
            case 305 => IntrinsicKind_ATOMIC_UINT16_FETCH_AND
            case 306 => IntrinsicKind_ATOMIC_UINT16_FETCH_OR
            case 307 => IntrinsicKind_ATOMIC_UINT16_FETCH_XOR
            case 308 => IntrinsicKind_ATOMIC_UINT32_LOAD
            case 309 => IntrinsicKind_ATOMIC_UINT32_STORE
            case 310 => IntrinsicKind_ATOMIC_UINT32_SWAP
            case 311 => IntrinsicKind_ATOMIC_UINT32_CAS
            case 312 => IntrinsicKind_ATOMIC_UINT32_FETCH_ADD
            case 313 => IntrinsicKind_ATOMIC_UINT32_FETCH_SUB
            case 314 => IntrinsicKind_ATOMIC_UINT32_FETCH_AND
            case 315 => IntrinsicKind_ATOMIC_UINT32_FETCH_OR
            case 316 => IntrinsicKind_ATOMIC_UINT32_FETCH_XOR
            case 317 => IntrinsicKind_ATOMIC_UINT64_LOAD
            case 318 => IntrinsicKind_ATOMIC_UINT64_STORE
            case 319 => IntrinsicKind_ATOMIC_UINT64_SWAP
            case 320 => IntrinsicKind_ATOMIC_UINT64_CAS
            case 321 => IntrinsicKind_ATOMIC_UINT64_FETCH_ADD
            case 322 => IntrinsicKind_ATOMIC_UINT64_FETCH_SUB
            case 323 => IntrinsicKind_ATOMIC_UINT64_FETCH_AND
            case 324 => IntrinsicKind_ATOMIC_UINT64_FETCH_OR
            case 325 => IntrinsicKind_ATOMIC_UINT64_FETCH_XOR
            case 326 => IntrinsicKind_ATOMIC_BOOL_LOAD
            case 327 => IntrinsicKind_ATOMIC_BOOL_STORE
            case 328 => IntrinsicKind_ATOMIC_BOOL_SWAP
            case 329 => IntrinsicKind_ATOMIC_BOOL_CAS
            case 330 => IntrinsicKind_ATOMIC_REFERENCEBASE_LOAD
            case 331 => IntrinsicKind_ATOMIC_REFERENCEBASE_STORE
            case 332 => IntrinsicKind_ATOMIC_REFERENCEBASE_SWAP
            case 333 => IntrinsicKind_ATOMIC_REFERENCEBASE_CAS
            case 334 => IntrinsicKind_ATOMIC_OPTIONREFERENCE_LOAD
            case 335 => IntrinsicKind_ATOMIC_OPTIONREFERENCE_STORE
            case 336 => IntrinsicKind_ATOMIC_OPTIONREFERENCE_SWAP
            case 337 => IntrinsicKind_ATOMIC_OPTIONREFERENCE_CAS
            case 338 => IntrinsicKind_BEGIN_CATCH
            case 339 => IntrinsicKind_ABS
            case 340 => IntrinsicKind_FABS
            case 341 => IntrinsicKind_FLOOR
            case 342 => IntrinsicKind_CEIL
            case 343 => IntrinsicKind_TRUNC
            case 344 => IntrinsicKind_SIN
            case 345 => IntrinsicKind_COS
            case 346 => IntrinsicKind_EXP
            case 347 => IntrinsicKind_EXP2
            case 348 => IntrinsicKind_LOG
            case 349 => IntrinsicKind_LOG2
            case 350 => IntrinsicKind_LOG10
            case 351 => IntrinsicKind_SQRT
            case 352 => IntrinsicKind_ROUND
            case 353 => IntrinsicKind_POW
            case 354 => IntrinsicKind_POWI
            case 355 => IntrinsicKind_BIT_CAST
            case 356 => IntrinsicKind_PREINITIALIZE
            case 357 => IntrinsicKind_OBJECT_AS
            case 358 => IntrinsicKind_IS_NULL
            case 359 => IntrinsicKind_GET_TYPE_FOR_TYPE_PARAMETER
            case 360 => IntrinsicKind_IS_SUBTYPE_TYPES
            case 361 => IntrinsicKind_EXCLUSIVE_SCOPE
            case 362 => IntrinsicKind_CANONICALIZE_STRING_BACKING
            case 363 => IntrinsicKind_REFERENCE_INVOKE_FINALIZE
            case 364 => IntrinsicKind_REFERENCE_WAIT_PENDING
            case 365 => IntrinsicKind_REFERENCE_RUNTIME_RUNNING
            case 366 => IntrinsicKind_REFERENCE_NANO_TIME
            case 367 => IntrinsicKind_REGISTER_FINALIZER
            case _ => throw CHIRException("Invalid IntrinsicKind: ${bits}")
        }
    }
}

enum CHIRFormat_TypeElem {
    TypeElem_NONE |
    TypeElem_TYPE |
    TypeElem_RAWARRAYTYPE |
    TypeElem_VARRAYTYPE |
    TypeElem_FUNCTYPE |
    TypeElem_CUSTOMTYPE |
    TypeElem_GENERICTYPE

    func bits(): UInt8 {
        match (this) {
            case TypeElem_NONE => 0
            case TypeElem_TYPE => 1
            case TypeElem_RAWARRAYTYPE => 2
            case TypeElem_VARRAYTYPE => 3
            case TypeElem_FUNCTYPE => 4
            case TypeElem_CUSTOMTYPE => 5
            case TypeElem_GENERICTYPE => 6
        }
    }

    static func decode(bits: UInt8): CHIRFormat_TypeElem {
        match (bits) {
            case 0 => TypeElem_NONE
            case 1 => TypeElem_TYPE
            case 2 => TypeElem_RAWARRAYTYPE
            case 3 => TypeElem_VARRAYTYPE
            case 4 => TypeElem_FUNCTYPE
            case 5 => TypeElem_CUSTOMTYPE
            case 6 => TypeElem_GENERICTYPE
            case _ => throw CHIRException("Invalid TypeElem: ${bits}")
        }
    }
}

func EnumCHIRFormat_TypeElemValues(value: CHIRFormat_TypeElem): UInt8 { value.bits() }

enum CHIRFormat_CustomTypeDefElem {
    CustomTypeDefElem_NONE |
    CustomTypeDefElem_ENUMDEF |
    CustomTypeDefElem_STRUCTDEF |
    CustomTypeDefElem_CLASSDEF |
    CustomTypeDefElem_EXTENDDEF

    func bits(): UInt8 {
        match (this) {
            case CustomTypeDefElem_NONE => 0
            case CustomTypeDefElem_ENUMDEF => 1
            case CustomTypeDefElem_STRUCTDEF => 2
            case CustomTypeDefElem_CLASSDEF => 3
            case CustomTypeDefElem_EXTENDDEF => 4
        }
    }

    static func decode(bits: UInt8): CHIRFormat_CustomTypeDefElem {
        match (bits) {
            case 0 => CustomTypeDefElem_NONE
            case 1 => CustomTypeDefElem_ENUMDEF
            case 2 => CustomTypeDefElem_STRUCTDEF
            case 3 => CustomTypeDefElem_CLASSDEF
            case 4 => CustomTypeDefElem_EXTENDDEF
            case _ => throw CHIRException("Invalid CustomTypeDefElem: ${bits}")
        }
    }
}

func EnumCHIRFormat_CustomTypeDefElemValues(value: CHIRFormat_CustomTypeDefElem): UInt8 { value.bits() }

enum CHIRFormat_ExpressionElem {
    ExpressionElem_NONE |
    ExpressionElem_EXPRESSION |
    ExpressionElem_ALLOCATEBASE |
    ExpressionElem_APPLYBASE |
    ExpressionElem_BINARYEXPRESSIONBASE |
    ExpressionElem_BRANCH |
    ExpressionElem_DEBUG |
    ExpressionElem_FIELD |
    ExpressionElem_FIELDBYNAME |
    ExpressionElem_GETELEMENTBYNAME |
    ExpressionElem_GETELEMENTREF |
    ExpressionElem_GETINSTANTIATEVALUE |
    ExpressionElem_GETRTTISTATIC |
    ExpressionElem_INSTANCEOF |
    ExpressionElem_INTRINSICBASE |
    ExpressionElem_INVOKEBASE |
    ExpressionElem_LAMBDA |
    ExpressionElem_MULTIBRANCH |
    ExpressionElem_NUMERICCASTBASE |
    ExpressionElem_RAWARRAYALLOCATEBASE |
    ExpressionElem_SPAWNBASE |
    ExpressionElem_STOREELEMENTBYNAME |
    ExpressionElem_STOREELEMENTREF |
    ExpressionElem_UNARYEXPRESSIONBASE |
    ExpressionElem_INLINEASM

    func bits(): UInt8 {
        match (this) {
            case ExpressionElem_NONE => 0
            case ExpressionElem_EXPRESSION => 1
            case ExpressionElem_ALLOCATEBASE => 2
            case ExpressionElem_APPLYBASE => 3
            case ExpressionElem_BINARYEXPRESSIONBASE => 4
            case ExpressionElem_BRANCH => 5
            case ExpressionElem_DEBUG => 6
            case ExpressionElem_FIELD => 7
            case ExpressionElem_FIELDBYNAME => 8
            case ExpressionElem_GETELEMENTBYNAME => 9
            case ExpressionElem_GETELEMENTREF => 10
            case ExpressionElem_GETINSTANTIATEVALUE => 11
            case ExpressionElem_GETRTTISTATIC => 12
            case ExpressionElem_INSTANCEOF => 13
            case ExpressionElem_INTRINSICBASE => 14
            case ExpressionElem_INVOKEBASE => 15
            case ExpressionElem_LAMBDA => 16
            case ExpressionElem_MULTIBRANCH => 17
            case ExpressionElem_NUMERICCASTBASE => 18
            case ExpressionElem_RAWARRAYALLOCATEBASE => 19
            case ExpressionElem_SPAWNBASE => 20
            case ExpressionElem_STOREELEMENTBYNAME => 21
            case ExpressionElem_STOREELEMENTREF => 22
            case ExpressionElem_UNARYEXPRESSIONBASE => 23
            case ExpressionElem_INLINEASM => 24
        }
    }

    static func decode(bits: UInt8): CHIRFormat_ExpressionElem {
        match (bits) {
            case 0 => ExpressionElem_NONE
            case 1 => ExpressionElem_EXPRESSION
            case 2 => ExpressionElem_ALLOCATEBASE
            case 3 => ExpressionElem_APPLYBASE
            case 4 => ExpressionElem_BINARYEXPRESSIONBASE
            case 5 => ExpressionElem_BRANCH
            case 6 => ExpressionElem_DEBUG
            case 7 => ExpressionElem_FIELD
            case 8 => ExpressionElem_FIELDBYNAME
            case 9 => ExpressionElem_GETELEMENTBYNAME
            case 10 => ExpressionElem_GETELEMENTREF
            case 11 => ExpressionElem_GETINSTANTIATEVALUE
            case 12 => ExpressionElem_GETRTTISTATIC
            case 13 => ExpressionElem_INSTANCEOF
            case 14 => ExpressionElem_INTRINSICBASE
            case 15 => ExpressionElem_INVOKEBASE
            case 16 => ExpressionElem_LAMBDA
            case 17 => ExpressionElem_MULTIBRANCH
            case 18 => ExpressionElem_NUMERICCASTBASE
            case 19 => ExpressionElem_RAWARRAYALLOCATEBASE
            case 20 => ExpressionElem_SPAWNBASE
            case 21 => ExpressionElem_STOREELEMENTBYNAME
            case 22 => ExpressionElem_STOREELEMENTREF
            case 23 => ExpressionElem_UNARYEXPRESSIONBASE
            case 24 => ExpressionElem_INLINEASM
            case _ => throw CHIRException("Invalid ExpressionElem: ${bits}")
        }
    }
}

func EnumCHIRFormat_ExpressionElemValues(value: CHIRFormat_ExpressionElem): UInt8 { value.bits() }

enum CHIRFormat_ValueElem {
    ValueElem_NONE |
    ValueElem_BOOLLITERAL |
    ValueElem_RUNELITERAL |
    ValueElem_STRINGLITERAL |
    ValueElem_INTLITERAL |
    ValueElem_FLOATLITERAL |
    ValueElem_UNITLITERAL |
    ValueElem_NULLLITERAL |
    ValueElem_PARAMETER |
    ValueElem_LOCALVAR |
    ValueElem_GLOBALVAR |
    ValueElem_FUNCTION |
    ValueElem_BLOCK |
    ValueElem_BLOCKGROUP

    func bits(): UInt8 {
        match (this) {
            case ValueElem_NONE => 0
            case ValueElem_BOOLLITERAL => 1
            case ValueElem_RUNELITERAL => 2
            case ValueElem_STRINGLITERAL => 3
            case ValueElem_INTLITERAL => 4
            case ValueElem_FLOATLITERAL => 5
            case ValueElem_UNITLITERAL => 6
            case ValueElem_NULLLITERAL => 7
            case ValueElem_PARAMETER => 8
            case ValueElem_LOCALVAR => 9
            case ValueElem_GLOBALVAR => 10
            case ValueElem_FUNCTION => 11
            case ValueElem_BLOCK => 12
            case ValueElem_BLOCKGROUP => 13
        }
    }

    static func decode(bits: UInt8): CHIRFormat_ValueElem {
        match (bits) {
            case 0 => ValueElem_NONE
            case 1 => ValueElem_BOOLLITERAL
            case 2 => ValueElem_RUNELITERAL
            case 3 => ValueElem_STRINGLITERAL
            case 4 => ValueElem_INTLITERAL
            case 5 => ValueElem_FLOATLITERAL
            case 6 => ValueElem_UNITLITERAL
            case 7 => ValueElem_NULLLITERAL
            case 8 => ValueElem_PARAMETER
            case 9 => ValueElem_LOCALVAR
            case 10 => ValueElem_GLOBALVAR
            case 11 => ValueElem_FUNCTION
            case 12 => ValueElem_BLOCK
            case 13 => ValueElem_BLOCKGROUP
            case _ => throw CHIRException("Invalid ValueElem: ${bits}")
        }
    }
}

func EnumCHIRFormat_ValueElemValues(value: CHIRFormat_ValueElem): UInt8 { value.bits() }

enum CHIRFormat_PackageAccessLevel {
    PackageAccessLevel_INVALID |
    PackageAccessLevel_INTERNAL |
    PackageAccessLevel_PROTECTED |
    PackageAccessLevel_PUBLIC

    func bits(): UInt64 {
        match (this) {
            case PackageAccessLevel_INVALID => 0
            case PackageAccessLevel_INTERNAL => 1
            case PackageAccessLevel_PROTECTED => 2
            case PackageAccessLevel_PUBLIC => 3
        }
    }

    static func decode(bits: UInt64): CHIRFormat_PackageAccessLevel {
        match (bits) {
            case 0 => PackageAccessLevel_INVALID
            case 1 => PackageAccessLevel_INTERNAL
            case 2 => PackageAccessLevel_PROTECTED
            case 3 => PackageAccessLevel_PUBLIC
            case _ => throw CHIRException("Invalid PackageAccessLevel: ${bits}")
        }
    }
}

enum CHIRFormat_Phase {
    Phase_RAW |
    Phase_OPT |
    Phase_PLUGIN |
    Phase_ANALYSIS_FOR_CJLINT

    func bits(): UInt64 {
        match (this) {
            case Phase_RAW => 0
            case Phase_OPT => 1
            case Phase_PLUGIN => 2
            case Phase_ANALYSIS_FOR_CJLINT => 3
        }
    }
}

struct CHIRFormat_Type {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetKind(): CHIRFormat_CHIRTypeKind { CHIRFormat_CHIRTypeKind.decode(table.scalar(0, 1)) }
    func GetArgTys(): Array<UInt32> { table.scalars(1, 4, { v => UInt32(v) }) }
    func GetModal(): ?CHIRFormat_ModalInfo { table.child(2).map({ child => CHIRFormat_ModalInfo(child) }) }

    static func createType(
        builder: CHIRWireBuilder,
        kind: CHIRFormat_CHIRTypeKind,
        argTys: UInt32,
        modal: UInt32
    ): UInt32 {
        builder.beginTable(3)
        builder.offset(2, modal)
        builder.offset(1, argTys)
        builder.scalar(0, kind.bits(), 1)
        return builder.endTable()
    }
}

struct CHIRFormat_ModalInfo {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetLocal(): CHIRFormat_Mode { CHIRFormat_Mode.decode(table.scalar(0, 2)) }

    static func createModalInfo(
        builder: CHIRWireBuilder,
        local: CHIRFormat_Mode
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, local.bits(), 2)
        return builder.endTable()
    }
}

struct CHIRFormat_RawArrayType {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Type { table.child(0).map({ child => CHIRFormat_Type(child) }) }
    func GetDims(): UInt32 { UInt32(table.scalar(1, 4)) }

    static func createRawArrayType(
        builder: CHIRWireBuilder,
        base: UInt32,
        dims: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, UInt64(dims), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_VArrayType {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Type { table.child(0).map({ child => CHIRFormat_Type(child) }) }
    func GetSize(): Int64 { chirInt64(table.scalar(1, 8)) }

    static func createVArrayType(
        builder: CHIRWireBuilder,
        base: UInt32,
        size: Int64
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, chirBits(size), 8)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_FuncType {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Type { table.child(0).map({ child => CHIRFormat_Type(child) }) }
    func GetIsCFuncType(): Bool { table.scalar(1, 1) != 0 }
    func GetHasVarArg(): Bool { table.scalar(2, 1) != 0 }

    static func createFuncType(
        builder: CHIRWireBuilder,
        base: UInt32,
        isCFuncType: Bool,
        hasVarArg: Bool
    ): UInt32 {
        builder.beginTable(3)
        builder.scalar(2, if (hasVarArg) { 1u64 } else { 0u64 }, 1)
        builder.scalar(1, if (isCFuncType) { 1u64 } else { 0u64 }, 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_CustomType {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Type { table.child(0).map({ child => CHIRFormat_Type(child) }) }
    func GetCustomTypeDef(): UInt32 { UInt32(table.scalar(1, 4)) }

    static func createCustomType(
        builder: CHIRWireBuilder,
        base: UInt32,
        customTypeDef: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, UInt64(customTypeDef), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_GenericType {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Type { table.child(0).map({ child => CHIRFormat_Type(child) }) }
    func GetIdentifier(): String { table.stringField(1) }
    func GetSrcCodeIdentifier(): String { table.stringField(2) }
    func GetUpperBounds(): Array<UInt32> { table.scalars(3, 4, { v => UInt32(v) }) }

    static func createGenericType(
        builder: CHIRWireBuilder,
        base: UInt32,
        identifier: UInt32,
        srcCodeIdentifier: UInt32,
        upperBounds: UInt32
    ): UInt32 {
        builder.beginTable(4)
        builder.offset(3, upperBounds)
        builder.offset(2, srcCodeIdentifier)
        builder.offset(1, identifier)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_Pos {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetLine(): UInt32 { UInt32(table.scalar(0, 4)) }
    func GetColumn(): UInt32 { UInt32(table.scalar(1, 4)) }

    static func createPos(
        builder: CHIRWireBuilder,
        line: UInt32,
        column: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, UInt64(column), 4)
        builder.scalar(0, UInt64(line), 4)
        return builder.endTable()
    }
}

struct CHIRFormat_DebugLocation {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetFilePath(): String { table.stringField(0) }
    func GetFileId(): UInt32 { UInt32(table.scalar(1, 4)) }
    func GetBeginPos(): ?CHIRFormat_Pos { table.child(2).map({ child => CHIRFormat_Pos(child) }) }
    func GetEndPos(): ?CHIRFormat_Pos { table.child(3).map({ child => CHIRFormat_Pos(child) }) }
    func GetScope(): Array<Int32> { table.scalars(4, 4, { v => chirInt32(v) }) }

    static func createDebugLocation(
        builder: CHIRWireBuilder,
        filePath: UInt32,
        fileId: UInt32,
        beginPos: UInt32,
        endPos: UInt32,
        scope: UInt32
    ): UInt32 {
        builder.beginTable(5)
        builder.offset(4, scope)
        builder.offset(3, endPos)
        builder.offset(2, beginPos)
        builder.scalar(1, UInt64(fileId), 4)
        builder.offset(0, filePath)
        return builder.endTable()
    }
}

struct CHIRFormat_LinkTypeInfo {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetLinkage(): CHIRFormat_Linkage { CHIRFormat_Linkage.decode(table.scalar(0, 2)) }

    static func createLinkTypeInfo(
        builder: CHIRWireBuilder,
        linkage: CHIRFormat_Linkage
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, linkage.bits(), 2)
        return builder.endTable()
    }
}

struct CHIRFormat_SkipCheck {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetSkipKind(): CHIRFormat_SkipKind { CHIRFormat_SkipKind.decode(table.scalar(0, 1)) }

    static func createSkipCheck(
        builder: CHIRWireBuilder,
        skipKind: CHIRFormat_SkipKind
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, skipKind.bits(), 1)
        return builder.endTable()
    }
}

struct CHIRFormat_NeedCheckArrayBound {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetNeed(): Bool { table.scalar(0, 1, fallback: 1) != 0 }

    static func createNeedCheckArrayBound(
        builder: CHIRWireBuilder,
        need: Bool
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, if (need) { 1u64 } else { 0u64 }, 1, fallback: 1)
        return builder.endTable()
    }
}

struct CHIRFormat_NeedCheckCast {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetNeed(): Bool { table.scalar(0, 1, fallback: 1) != 0 }

    static func createNeedCheckCast(
        builder: CHIRWireBuilder,
        need: Bool
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, if (need) { 1u64 } else { 0u64 }, 1, fallback: 1)
        return builder.endTable()
    }
}

struct CHIRFormat_NeverOverflowInfo {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetNeverOverflow(): Bool { table.scalar(0, 1) != 0 }

    static func createNeverOverflowInfo(
        builder: CHIRWireBuilder,
        neverOverflow: Bool
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, if (neverOverflow) { 1u64 } else { 0u64 }, 1)
        return builder.endTable()
    }
}

struct CHIRFormat_GeneratedFromForIn {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetValue(): Bool { table.scalar(0, 1) != 0 }

    static func createGeneratedFromForIn(
        builder: CHIRWireBuilder,
        value: Bool
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, if (value) { 1u64 } else { 0u64 }, 1)
        return builder.endTable()
    }
}

struct CHIRFormat_IsAutoEnvClass {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetValue(): Bool { table.scalar(0, 1) != 0 }

    static func createIsAutoEnvClass(
        builder: CHIRWireBuilder,
        value: Bool
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, if (value) { 1u64 } else { 0u64 }, 1)
        return builder.endTable()
    }
}

struct CHIRFormat_IsCapturedClassInCC {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetValue(): Bool { table.scalar(0, 1) != 0 }

    static func createIsCapturedClassInCC(
        builder: CHIRWireBuilder,
        value: Bool
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, if (value) { 1u64 } else { 0u64 }, 1)
        return builder.endTable()
    }
}

struct CHIRFormat_EnumCaseIndex {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetIndex(): Int64 { chirInt64(table.scalar(0, 8, fallback: UInt64.Max)) }

    static func createEnumCaseIndex(
        builder: CHIRWireBuilder,
        index: Int64
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, chirBits(index), 8, fallback: UInt64.Max)
        return builder.endTable()
    }
}

struct CHIRFormat_VirMethodOffset {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetOffset(): Int64 { chirInt64(table.scalar(0, 8, fallback: UInt64.Max)) }

    static func createVirMethodOffset(
        builder: CHIRWireBuilder,
        offset: Int64
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, chirBits(offset), 8, fallback: UInt64.Max)
        return builder.endTable()
    }
}

struct CHIRFormat_WrappedRawMethod {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetRawMethod(): UInt32 { UInt32(table.scalar(0, 4)) }

    static func createWrappedRawMethod(
        builder: CHIRWireBuilder,
        rawMethod: UInt32
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, UInt64(rawMethod), 4)
        return builder.endTable()
    }
}

struct CHIRFormat_OverrideSrcFuncType {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetType(): UInt32 { UInt32(table.scalar(0, 4)) }

    static func createOverrideSrcFuncType(
        builder: CHIRWireBuilder,
        typeId: UInt32
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, UInt64(typeId), 4)
        return builder.endTable()
    }
}

struct CHIRFormat_MatchCaseId {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetId(): UInt64 { table.scalar(0, 8) }

    static func createMatchCaseId(
        builder: CHIRWireBuilder,
        id: UInt64
    ): UInt32 {
        builder.beginTable(1)
        builder.scalar(0, id, 8)
        return builder.endTable()
    }
}

struct CHIRFormat_Base {
    private let table: CHIRWireTable
    private let annosSize: Int64

    init(table: CHIRWireTable) {
        this.table = table
        this.annosSize = table.unionSize(0)
    }

    func GetAnnosSize(): Int64 { annosSize }
    func GetAnnosType(i: UInt32): CHIRFormat_Annotation {
        if (Int64(i) >= annosSize) { throw CHIRException("Invalid annos index: ${i}") }
        CHIRFormat_Annotation.decode(table.tag(0, i))
    }
    func GetAnnosAsNeedCheckArrayBound(i: UInt32): ?CHIRFormat_NeedCheckArrayBound {
        table.arm(0, i, 1, { child => CHIRFormat_NeedCheckArrayBound(child) })
    }
    func GetAnnosAsNeedCheckCast(i: UInt32): ?CHIRFormat_NeedCheckCast {
        table.arm(0, i, 2, { child => CHIRFormat_NeedCheckCast(child) })
    }
    func GetAnnosAsDebugLocationInfoForWarning(i: UInt32): ?CHIRFormat_DebugLocation {
        table.arm(0, i, 3, { child => CHIRFormat_DebugLocation(child) })
    }
    func GetAnnosAsGeneratedFromForIn(i: UInt32): ?CHIRFormat_GeneratedFromForIn {
        table.arm(0, i, 4, { child => CHIRFormat_GeneratedFromForIn(child) })
    }
    func GetAnnosAsIsAutoEnvClass(i: UInt32): ?CHIRFormat_IsAutoEnvClass {
        table.arm(0, i, 5, { child => CHIRFormat_IsAutoEnvClass(child) })
    }
    func GetAnnosAsIsCapturedClassInCC(i: UInt32): ?CHIRFormat_IsCapturedClassInCC {
        table.arm(0, i, 6, { child => CHIRFormat_IsCapturedClassInCC(child) })
    }
    func GetAnnosAsLinkTypeInfo(i: UInt32): ?CHIRFormat_LinkTypeInfo {
        table.arm(0, i, 7, { child => CHIRFormat_LinkTypeInfo(child) })
    }
    func GetAnnosAsSkipCheck(i: UInt32): ?CHIRFormat_SkipCheck {
        table.arm(0, i, 8, { child => CHIRFormat_SkipCheck(child) })
    }
    func GetAnnosAsNeverOverflowInfo(i: UInt32): ?CHIRFormat_NeverOverflowInfo {
        table.arm(0, i, 9, { child => CHIRFormat_NeverOverflowInfo(child) })
    }
    func GetAnnosAsEnumCaseIndex(i: UInt32): ?CHIRFormat_EnumCaseIndex {
        table.arm(0, i, 10, { child => CHIRFormat_EnumCaseIndex(child) })
    }
    func GetAnnosAsVirMethodOffset(i: UInt32): ?CHIRFormat_VirMethodOffset {
        table.arm(0, i, 11, { child => CHIRFormat_VirMethodOffset(child) })
    }
    func GetAnnosAsWrappedRawMethod(i: UInt32): ?CHIRFormat_WrappedRawMethod {
        table.arm(0, i, 12, { child => CHIRFormat_WrappedRawMethod(child) })
    }
    func GetAnnosAsOverrideSrcFuncType(i: UInt32): ?CHIRFormat_OverrideSrcFuncType {
        table.arm(0, i, 13, { child => CHIRFormat_OverrideSrcFuncType(child) })
    }
    func GetAnnosAsMatchCaseId(i: UInt32): ?CHIRFormat_MatchCaseId {
        table.arm(0, i, 14, { child => CHIRFormat_MatchCaseId(child) })
    }
    func GetLoc(): ?CHIRFormat_DebugLocation { table.child(2).map({ child => CHIRFormat_DebugLocation(child) }) }
    func GetAttributes(): UInt64 { table.scalar(3, 8) }
    func GetAttributesHigh(): UInt64 { table.scalar(4, 8) }

    static func createBase(
        builder: CHIRWireBuilder,
        annosType: UInt32,
        annos: UInt32,
        loc: UInt32,
        attributes: UInt64,
        attributesHigh: UInt64
    ): UInt32 {
        builder.beginTable(5)
        builder.scalar(4, attributesHigh, 8)
        builder.scalar(3, attributes, 8)
        builder.offset(2, loc)
        builder.offset(1, annos)
        builder.offset(0, annosType)
        return builder.endTable()
    }
}

struct CHIRFormat_Value {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Base { table.child(0).map({ child => CHIRFormat_Base(child) }) }
    func GetType(): UInt32 { UInt32(table.scalar(1, 4)) }
    func GetIdentifier(): String { table.stringField(2) }

    static func createValue(
        builder: CHIRWireBuilder,
        base: UInt32,
        typeId: UInt32,
        identifier: UInt32,
        kind: CHIRFormat_ValueKind
    ): UInt32 {
        builder.beginTable(4)
        builder.scalar(3, kind.bits(), 1)
        builder.offset(2, identifier)
        builder.scalar(1, UInt64(typeId), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_LiteralValue {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Value { table.child(0).map({ child => CHIRFormat_Value(child) }) }

    static func createLiteralValue(
        builder: CHIRWireBuilder,
        base: UInt32,
        literalKind: CHIRFormat_ConstantValueKind
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, literalKind.bits(), 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_BoolLiteral {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_LiteralValue { table.child(0).map({ child => CHIRFormat_LiteralValue(child) }) }
    func GetVal(): Bool { table.scalar(1, 1) != 0 }

    static func createBoolLiteral(
        builder: CHIRWireBuilder,
        base: UInt32,
        val: Bool
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, if (val) { 1u64 } else { 0u64 }, 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_StringLiteral {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_LiteralValue { table.child(0).map({ child => CHIRFormat_LiteralValue(child) }) }
    func GetVal(): String { table.stringField(1) }

    static func createStringLiteral(
        builder: CHIRWireBuilder,
        base: UInt32,
        val: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.offset(1, val)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_RuneLiteral {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_LiteralValue { table.child(0).map({ child => CHIRFormat_LiteralValue(child) }) }
    func GetVal(): UInt32 { UInt32(table.scalar(1, 4)) }

    static func createRuneLiteral(
        builder: CHIRWireBuilder,
        base: UInt32,
        val: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, UInt64(val), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_IntLiteral {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_LiteralValue { table.child(0).map({ child => CHIRFormat_LiteralValue(child) }) }
    func GetVal(): UInt64 { table.scalar(1, 8) }

    static func createIntLiteral(
        builder: CHIRWireBuilder,
        base: UInt32,
        val: UInt64
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, val, 8)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_FloatLiteral {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_LiteralValue { table.child(0).map({ child => CHIRFormat_LiteralValue(child) }) }
    func GetVal(): Float64 { Float64.fromBits(table.scalar(1, 8, fallback: 1.0.toBits())) }

    static func createFloatLiteral(
        builder: CHIRWireBuilder,
        base: UInt32,
        val: Float64
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, val.toBits(), 8, fallback: 1.0.toBits())
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_UnitLiteral {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_LiteralValue { table.child(0).map({ child => CHIRFormat_LiteralValue(child) }) }

    static func createUnitLiteral(
        builder: CHIRWireBuilder,
        base: UInt32
    ): UInt32 {
        builder.beginTable(1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_NullLiteral {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_LiteralValue { table.child(0).map({ child => CHIRFormat_LiteralValue(child) }) }

    static func createNullLiteral(
        builder: CHIRWireBuilder,
        base: UInt32
    ): UInt32 {
        builder.beginTable(1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_Parameter {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Value { table.child(0).map({ child => CHIRFormat_Value(child) }) }
    func GetOwnedFunc(): UInt32 { UInt32(table.scalar(1, 4)) }
    func GetOwnedLambda(): UInt32 { UInt32(table.scalar(2, 4)) }
    func GetSrcCodeIdentifier(): String { table.stringField(3) }
    func GetAnnoInfo(): ?CHIRFormat_AnnoInfo { table.child(4).map({ child => CHIRFormat_AnnoInfo(child) }) }
    func GetParamDftValFunc(): UInt32 { UInt32(table.scalar(5, 4)) }

    static func createParameter(
        builder: CHIRWireBuilder,
        base: UInt32,
        ownedFunc: UInt32,
        ownedLambda: UInt32,
        srcCodeIdentifier: UInt32,
        annoInfo: UInt32,
        paramDftValFunc: UInt32
    ): UInt32 {
        builder.beginTable(6)
        builder.scalar(5, UInt64(paramDftValFunc), 4)
        builder.offset(4, annoInfo)
        builder.offset(3, srcCodeIdentifier)
        builder.scalar(2, UInt64(ownedLambda), 4)
        builder.scalar(1, UInt64(ownedFunc), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_LocalVar {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Value { table.child(0).map({ child => CHIRFormat_Value(child) }) }
    func GetAssociatedExpr(): UInt32 { UInt32(table.scalar(1, 4)) }
    func GetIsRetVal(): Bool { table.scalar(2, 1) != 0 }
    func GetSrcCodeIdentifier(): String { table.stringField(3) }

    static func createLocalVar(
        builder: CHIRWireBuilder,
        base: UInt32,
        associatedExpr: UInt32,
        isRetVal: Bool,
        srcCodeIdentifier: UInt32
    ): UInt32 {
        builder.beginTable(4)
        builder.offset(3, srcCodeIdentifier)
        builder.scalar(2, if (isRetVal) { 1u64 } else { 0u64 }, 1)
        builder.scalar(1, UInt64(associatedExpr), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_GlobalValue {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Value { table.child(0).map({ child => CHIRFormat_Value(child) }) }
    func GetSrcCodeIdentifier(): String { table.stringField(1) }
    func GetRawMangledName(): String { table.stringField(2) }
    func GetPackageName(): String { table.stringField(3) }
    func GetDeclaredParent(): UInt32 { UInt32(table.scalar(4, 4)) }
    func GetFeatures(): Array<?String> { table.strings(5) }
    func GetAnnoInfo(): ?CHIRFormat_AnnoInfo { table.child(6).map({ child => CHIRFormat_AnnoInfo(child) }) }

    static func createGlobalValue(
        builder: CHIRWireBuilder,
        base: UInt32,
        srcCodeIdentifier: UInt32,
        rawMangledName: UInt32,
        packageName: UInt32,
        declaredParent: UInt32,
        features: UInt32,
        annoInfo: UInt32
    ): UInt32 {
        builder.beginTable(7)
        builder.offset(6, annoInfo)
        builder.offset(5, features)
        builder.scalar(4, UInt64(declaredParent), 4)
        builder.offset(3, packageName)
        builder.offset(2, rawMangledName)
        builder.offset(1, srcCodeIdentifier)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_GlobalVar {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_GlobalValue { table.child(0).map({ child => CHIRFormat_GlobalValue(child) }) }
    func GetInitializer(): UInt32 { UInt32(table.scalar(1, 4)) }

    static func createGlobalVar(
        builder: CHIRWireBuilder,
        base: UInt32,
        initializer: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, UInt64(initializer), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_FuncSigInfo {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetFuncName(): String { table.stringField(0) }
    func GetFuncType(): UInt32 { UInt32(table.scalar(1, 4)) }
    func GetGenericTypeParams(): Array<UInt32> { table.scalars(2, 4, { v => UInt32(v) }) }

    static func createFuncSigInfo(
        builder: CHIRWireBuilder,
        funcName: UInt32,
        funcType: UInt32,
        genericTypeParams: UInt32
    ): UInt32 {
        builder.beginTable(3)
        builder.offset(2, genericTypeParams)
        builder.scalar(1, UInt64(funcType), 4)
        builder.offset(0, funcName)
        return builder.endTable()
    }
}

struct CHIRFormat_Function {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_GlobalValue { table.child(0).map({ child => CHIRFormat_GlobalValue(child) }) }
    func GetGenericDecl(): UInt32 { UInt32(table.scalar(1, 4)) }
    func GetFuncKind(): CHIRFormat_FuncKind { CHIRFormat_FuncKind.decode(table.scalar(2, 1)) }
    func GetIsFastNative(): Bool { table.scalar(3, 1) != 0 }
    func GetIsCFFIWrapper(): Bool { table.scalar(4, 1) != 0 }
    func GetOriginalLambdaInfo(): ?CHIRFormat_FuncSigInfo { table.child(5).map({ child => CHIRFormat_FuncSigInfo(child) }) }
    func GetGenericTypeParams(): Array<UInt32> { table.scalars(6, 4, { v => UInt32(v) }) }
    func GetParamDftValHostParam(): UInt32 { UInt32(table.scalar(7, 4)) }
    func GetBody(): UInt32 { UInt32(table.scalar(8, 4)) }
    func GetParams(): Array<UInt32> { table.scalars(9, 4, { v => UInt32(v) }) }
    func GetRetVal(): UInt32 { UInt32(table.scalar(10, 4)) }
    func GetPropLoc(): ?CHIRFormat_DebugLocation { table.child(11).map({ child => CHIRFormat_DebugLocation(child) }) }
    func GetLocalId(): UInt64 { table.scalar(12, 8) }
    func GetBlockId(): UInt64 { table.scalar(13, 8) }
    func GetBlockGroupId(): UInt64 { table.scalar(14, 8) }
    func GetCffiWrapperKind(): UInt8 { UInt8(table.scalar(15, 1)) }

    static func createFunction(
        builder: CHIRWireBuilder,
        base: UInt32,
        genericDecl: UInt32,
        funcKind: CHIRFormat_FuncKind,
        isFastNative: Bool,
        isCFFIWrapper: Bool,
        originalLambdaInfo: UInt32,
        genericTypeParams: UInt32,
        paramDftValHostParam: UInt32,
        body: UInt32,
        params: UInt32,
        retVal: UInt32,
        propLoc: UInt32,
        localId: UInt64,
        blockId: UInt64,
        blockGroupId: UInt64,
        cffiWrapperKind: UInt8
    ): UInt32 {
        builder.beginTable(16)
        builder.scalar(15, UInt64(cffiWrapperKind), 1)
        builder.scalar(14, blockGroupId, 8)
        builder.scalar(13, blockId, 8)
        builder.scalar(12, localId, 8)
        builder.offset(11, propLoc)
        builder.scalar(10, UInt64(retVal), 4)
        builder.offset(9, params)
        builder.scalar(8, UInt64(body), 4)
        builder.scalar(7, UInt64(paramDftValHostParam), 4)
        builder.offset(6, genericTypeParams)
        builder.offset(5, originalLambdaInfo)
        builder.scalar(4, if (isCFFIWrapper) { 1u64 } else { 0u64 }, 1)
        builder.scalar(3, if (isFastNative) { 1u64 } else { 0u64 }, 1)
        builder.scalar(2, funcKind.bits(), 1)
        builder.scalar(1, UInt64(genericDecl), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_Block {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Value { table.child(0).map({ child => CHIRFormat_Value(child) }) }
    func GetParentGroup(): UInt32 { UInt32(table.scalar(1, 4)) }
    func GetExprs(): Array<UInt32> { table.scalars(2, 4, { v => UInt32(v) }) }
    func GetPredecessors(): Array<UInt32> { table.scalars(3, 4, { v => UInt32(v) }) }
    func GetIsLandingPadBlock(): Bool { table.scalar(4, 1) != 0 }
    func GetExceptionCatchList(): Array<UInt32> { table.scalars(5, 4, { v => UInt32(v) }) }

    static func createBlock(
        builder: CHIRWireBuilder,
        base: UInt32,
        parentGroup: UInt32,
        exprs: UInt32,
        predecessors: UInt32,
        isLandingPadBlock: Bool,
        exceptionCatchList: UInt32
    ): UInt32 {
        builder.beginTable(6)
        builder.offset(5, exceptionCatchList)
        builder.scalar(4, if (isLandingPadBlock) { 1u64 } else { 0u64 }, 1)
        builder.offset(3, predecessors)
        builder.offset(2, exprs)
        builder.scalar(1, UInt64(parentGroup), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_BlockGroup {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Value { table.child(0).map({ child => CHIRFormat_Value(child) }) }
    func GetEntryBlock(): UInt32 { UInt32(table.scalar(1, 4)) }
    func GetBlocks(): Array<UInt32> { table.scalars(2, 4, { v => UInt32(v) }) }
    func GetOwnedFunc(): UInt32 { UInt32(table.scalar(3, 4)) }
    func GetOwnedExpression(): UInt32 { UInt32(table.scalar(4, 4)) }

    static func createBlockGroup(
        builder: CHIRWireBuilder,
        base: UInt32,
        entryBlock: UInt32,
        blocks: UInt32,
        ownedFunc: UInt32,
        ownedExpression: UInt32
    ): UInt32 {
        builder.beginTable(5)
        builder.scalar(4, UInt64(ownedExpression), 4)
        builder.scalar(3, UInt64(ownedFunc), 4)
        builder.offset(2, blocks)
        builder.scalar(1, UInt64(entryBlock), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_CustomAnnoInstance {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetAnnoClassName(): String { table.stringField(0) }
    func GetArgValues(): Array<?String> { table.strings(1) }
    func GetLoc(): ?CHIRFormat_DebugLocation { table.child(2).map({ child => CHIRFormat_DebugLocation(child) }) }

    static func createCustomAnnoInstance(
        builder: CHIRWireBuilder,
        annoClassName: UInt32,
        argValues: UInt32,
        loc: UInt32
    ): UInt32 {
        builder.beginTable(3)
        builder.offset(2, loc)
        builder.offset(1, argValues)
        builder.offset(0, annoClassName)
        return builder.endTable()
    }
}

struct CHIRFormat_AnnoInfo {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetMangledName(): String { table.stringField(0) }
    func GetAnnoInstances(): Array<?CHIRFormat_CustomAnnoInstance> { table.tables(1, { child => CHIRFormat_CustomAnnoInstance(child) }) }

    static func createAnnoInfo(
        builder: CHIRWireBuilder,
        mangledName: UInt32,
        annoInstances: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.offset(1, annoInstances)
        builder.offset(0, mangledName)
        return builder.endTable()
    }
}

struct CHIRFormat_MemberVarInfo {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetName(): String { table.stringField(0) }
    func GetRawMangledName(): String { table.stringField(1) }
    func GetType(): UInt32 { UInt32(table.scalar(2, 4)) }
    func GetAttributes(): UInt64 { table.scalar(3, 8) }
    func GetLoc(): ?CHIRFormat_DebugLocation { table.child(4).map({ child => CHIRFormat_DebugLocation(child) }) }
    func GetAnnoInfo(): ?CHIRFormat_AnnoInfo { table.child(5).map({ child => CHIRFormat_AnnoInfo(child) }) }
    func GetInitializerFunc(): UInt32 { UInt32(table.scalar(6, 4)) }
    func GetOuterDef(): UInt32 { UInt32(table.scalar(7, 4)) }
    func GetAttributesHigh(): UInt64 { table.scalar(8, 8) }

    static func createMemberVarInfo(
        builder: CHIRWireBuilder,
        name: UInt32,
        rawMangledName: UInt32,
        typeId: UInt32,
        attributes: UInt64,
        loc: UInt32,
        annoInfo: UInt32,
        initializerFunc: UInt32,
        outerDef: UInt32,
        attributesHigh: UInt64
    ): UInt32 {
        builder.beginTable(9)
        builder.scalar(8, attributesHigh, 8)
        builder.scalar(7, UInt64(outerDef), 4)
        builder.scalar(6, UInt64(initializerFunc), 4)
        builder.offset(5, annoInfo)
        builder.offset(4, loc)
        builder.scalar(3, attributes, 8)
        builder.scalar(2, UInt64(typeId), 4)
        builder.offset(1, rawMangledName)
        builder.offset(0, name)
        return builder.endTable()
    }
}

struct CHIRFormat_VirtualMethodInfo {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetFuncName(): String { table.stringField(0) }
    func GetSigType(): UInt32 { UInt32(table.scalar(1, 4)) }
    func GetMethodGenericTypeParams(): Array<UInt32> { table.scalars(2, 4, { v => UInt32(v) }) }
    func GetInstance(): UInt32 { UInt32(table.scalar(3, 4)) }
    func GetAttributes(): UInt64 { table.scalar(4, 8) }
    func GetOriginalType(): UInt32 { UInt32(table.scalar(5, 4)) }
    func GetParentType(): UInt32 { UInt32(table.scalar(6, 4)) }
    func GetReturnType(): UInt32 { UInt32(table.scalar(7, 4)) }
    func GetAttributesHigh(): UInt64 { table.scalar(8, 8) }

    static func createVirtualMethodInfo(
        builder: CHIRWireBuilder,
        funcName: UInt32,
        sigType: UInt32,
        methodGenericTypeParams: UInt32,
        instance: UInt32,
        attributes: UInt64,
        originalType: UInt32,
        parentType: UInt32,
        returnType: UInt32,
        attributesHigh: UInt64
    ): UInt32 {
        builder.beginTable(9)
        builder.scalar(8, attributesHigh, 8)
        builder.scalar(7, UInt64(returnType), 4)
        builder.scalar(6, UInt64(parentType), 4)
        builder.scalar(5, UInt64(originalType), 4)
        builder.scalar(4, attributes, 8)
        builder.scalar(3, UInt64(instance), 4)
        builder.offset(2, methodGenericTypeParams)
        builder.scalar(1, UInt64(sigType), 4)
        builder.offset(0, funcName)
        return builder.endTable()
    }
}

struct CHIRFormat_VTableInType {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetSrcParentType(): UInt32 { UInt32(table.scalar(0, 4)) }
    func GetVirtualMethods(): Array<?CHIRFormat_VirtualMethodInfo> { table.tables(1, { child => CHIRFormat_VirtualMethodInfo(child) }) }

    static func createVTableInType(
        builder: CHIRWireBuilder,
        srcParentType: UInt32,
        virtualMethods: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.offset(1, virtualMethods)
        builder.scalar(0, UInt64(srcParentType), 4)
        return builder.endTable()
    }
}

struct CHIRFormat_CustomTypeDef {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Base { table.child(0).map({ child => CHIRFormat_Base(child) }) }
    func GetSrcCodeIdentifier(): String { table.stringField(3) }
    func GetIdentifier(): String { table.stringField(4) }
    func GetPackageName(): String { table.stringField(5) }
    func GetType(): UInt32 { UInt32(table.scalar(6, 4)) }
    func GetGenericDecl(): UInt32 { UInt32(table.scalar(7, 4)) }
    func GetMethods(): Array<UInt32> { table.scalars(8, 4, { v => UInt32(v) }) }
    func GetImplementedInterfaces(): Array<UInt32> { table.scalars(9, 4, { v => UInt32(v) }) }
    func GetInstanceMemberVars(): Array<?CHIRFormat_MemberVarInfo> { table.tables(10, { child => CHIRFormat_MemberVarInfo(child) }) }
    func GetStaticMemberVars(): Array<UInt32> { table.scalars(11, 4, { v => UInt32(v) }) }
    func GetAnnoInfo(): ?CHIRFormat_AnnoInfo { table.child(12).map({ child => CHIRFormat_AnnoInfo(child) }) }
    func GetVtable(): Array<?CHIRFormat_VTableInType> { table.tables(13, { child => CHIRFormat_VTableInType(child) }) }
    func GetInstanceVarInitFunc(): UInt32 { UInt32(table.scalar(14, 4)) }

    static func createCustomTypeDef(
        builder: CHIRWireBuilder,
        base: UInt32,
        kind: CHIRFormat_CustomDefKind,
        customTypeDefID: UInt32,
        srcCodeIdentifier: UInt32,
        identifier: UInt32,
        packageName: UInt32,
        typeId: UInt32,
        genericDecl: UInt32,
        methods: UInt32,
        implementedInterfaces: UInt32,
        instanceMemberVars: UInt32,
        staticMemberVars: UInt32,
        annoInfo: UInt32,
        vtable: UInt32,
        instanceVarInitFunc: UInt32
    ): UInt32 {
        builder.beginTable(15)
        builder.scalar(14, UInt64(instanceVarInitFunc), 4)
        builder.offset(13, vtable)
        builder.offset(12, annoInfo)
        builder.offset(11, staticMemberVars)
        builder.offset(10, instanceMemberVars)
        builder.offset(9, implementedInterfaces)
        builder.offset(8, methods)
        builder.scalar(7, UInt64(genericDecl), 4)
        builder.scalar(6, UInt64(typeId), 4)
        builder.offset(5, packageName)
        builder.offset(4, identifier)
        builder.offset(3, srcCodeIdentifier)
        builder.scalar(2, UInt64(customTypeDefID), 4)
        builder.scalar(1, kind.bits(), 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_EnumCtorInfo {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetSrcCodeName(): String { table.stringField(0) }
    func GetMangledName(): String { table.stringField(1) }
    func GetFuncType(): UInt32 { UInt32(table.scalar(2, 4)) }
    func GetAnnoInfo(): ?CHIRFormat_AnnoInfo { table.child(3).map({ child => CHIRFormat_AnnoInfo(child) }) }

    static func createEnumCtorInfo(
        builder: CHIRWireBuilder,
        srcCodeName: UInt32,
        mangledName: UInt32,
        funcType: UInt32,
        annoInfo: UInt32
    ): UInt32 {
        builder.beginTable(4)
        builder.offset(3, annoInfo)
        builder.scalar(2, UInt64(funcType), 4)
        builder.offset(1, mangledName)
        builder.offset(0, srcCodeName)
        return builder.endTable()
    }
}

struct CHIRFormat_EnumDef {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_CustomTypeDef { table.child(0).map({ child => CHIRFormat_CustomTypeDef(child) }) }
    func GetCtors(): Array<?CHIRFormat_EnumCtorInfo> { table.tables(1, { child => CHIRFormat_EnumCtorInfo(child) }) }
    func GetNonExhaustive(): Bool { table.scalar(2, 1) != 0 }

    static func createEnumDef(
        builder: CHIRWireBuilder,
        base: UInt32,
        ctors: UInt32,
        nonExhaustive: Bool
    ): UInt32 {
        builder.beginTable(3)
        builder.scalar(2, if (nonExhaustive) { 1u64 } else { 0u64 }, 1)
        builder.offset(1, ctors)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_StructDef {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_CustomTypeDef { table.child(0).map({ child => CHIRFormat_CustomTypeDef(child) }) }
    func GetIsCStruct(): Bool { table.scalar(1, 1) != 0 }
    func GetAlignment(): Int64 { chirInt64(table.scalar(2, 8)) }
    func GetIsPacked(): Bool { table.scalar(3, 1) != 0 }

    static func createStructDef(
        builder: CHIRWireBuilder,
        base: UInt32,
        isCStruct: Bool,
        alignment: Int64,
        isPacked: Bool
    ): UInt32 {
        builder.beginTable(4)
        builder.scalar(3, if (isPacked) { 1u64 } else { 0u64 }, 1)
        builder.scalar(2, chirBits(alignment), 8)
        builder.scalar(1, if (isCStruct) { 1u64 } else { 0u64 }, 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_ExtendDef {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_CustomTypeDef { table.child(0).map({ child => CHIRFormat_CustomTypeDef(child) }) }
    func GetExtendedType(): UInt32 { UInt32(table.scalar(1, 4)) }
    func GetGenericParams(): Array<UInt32> { table.scalars(2, 4, { v => UInt32(v) }) }

    static func createExtendDef(
        builder: CHIRWireBuilder,
        base: UInt32,
        extendedType: UInt32,
        genericParams: UInt32
    ): UInt32 {
        builder.beginTable(3)
        builder.offset(2, genericParams)
        builder.scalar(1, UInt64(extendedType), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_ClassDef {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_CustomTypeDef { table.child(0).map({ child => CHIRFormat_CustomTypeDef(child) }) }
    func GetIsClass(): Bool { table.scalar(1, 1) != 0 }
    func GetIsAnnotation(): Bool { table.scalar(2, 1) != 0 }
    func GetAnnotationTargets(): Array<UInt32> { table.scalars(3, 4, { v => UInt32(v) }) }
    func GetSuperClass(): UInt32 { UInt32(table.scalar(4, 4)) }

    static func createClassDef(
        builder: CHIRWireBuilder,
        base: UInt32,
        isClass: Bool,
        isAnnotation: Bool,
        annotationTargets: UInt32,
        superClass: UInt32
    ): UInt32 {
        builder.beginTable(5)
        builder.scalar(4, UInt64(superClass), 4)
        builder.offset(3, annotationTargets)
        builder.scalar(2, if (isAnnotation) { 1u64 } else { 0u64 }, 1)
        builder.scalar(1, if (isClass) { 1u64 } else { 0u64 }, 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_Expression {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Base { table.child(0).map({ child => CHIRFormat_Base(child) }) }
    func GetKind(): CHIRFormat_CHIRExprKind { CHIRFormat_CHIRExprKind.decode(table.scalar(1, 1)) }
    func GetOperands(): Array<UInt32> { table.scalars(2, 4, { v => UInt32(v) }) }
    func GetBlockGroups(): Array<UInt32> { table.scalars(3, 4, { v => UInt32(v) }) }
    func GetOwner(): UInt32 { UInt32(table.scalar(4, 4)) }
    func GetResultTy(): UInt32 { UInt32(table.scalar(6, 4)) }

    static func createExpression(
        builder: CHIRWireBuilder,
        base: UInt32,
        kind: CHIRFormat_CHIRExprKind,
        operands: UInt32,
        blockGroups: UInt32,
        owner: UInt32,
        resultLocalVar: UInt32,
        resultTy: UInt32
    ): UInt32 {
        builder.beginTable(7)
        builder.scalar(6, UInt64(resultTy), 4)
        builder.scalar(5, UInt64(resultLocalVar), 4)
        builder.scalar(4, UInt64(owner), 4)
        builder.offset(3, blockGroups)
        builder.offset(2, operands)
        builder.scalar(1, kind.bits(), 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_UnaryExpressionBase {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetOverflowStrategy(): CHIRFormat_OverflowStrategy { CHIRFormat_OverflowStrategy.decode(table.scalar(1, 1)) }

    static func createUnaryExpressionBase(
        builder: CHIRWireBuilder,
        base: UInt32,
        overflowStrategy: CHIRFormat_OverflowStrategy
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, overflowStrategy.bits(), 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_BinaryExpressionBase {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetOverflowStrategy(): CHIRFormat_OverflowStrategy { CHIRFormat_OverflowStrategy.decode(table.scalar(1, 1)) }

    static func createBinaryExpressionBase(
        builder: CHIRWireBuilder,
        base: UInt32,
        overflowStrategy: CHIRFormat_OverflowStrategy
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, overflowStrategy.bits(), 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_AllocateBase {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetAllocatedType(): UInt32 { UInt32(table.scalar(1, 4)) }

    static func createAllocateBase(
        builder: CHIRWireBuilder,
        base: UInt32,
        allocatedType: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, UInt64(allocatedType), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_FuncCall {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetInstantiatedTypeArgs(): Array<UInt32> { table.scalars(1, 4, { v => UInt32(v) }) }
    func GetObjType(): UInt32 { UInt32(table.scalar(2, 4)) }

    static func createFuncCall(
        builder: CHIRWireBuilder,
        base: UInt32,
        instantiatedTypeArgs: UInt32,
        objType: UInt32
    ): UInt32 {
        builder.beginTable(3)
        builder.scalar(2, UInt64(objType), 4)
        builder.offset(1, instantiatedTypeArgs)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_ApplyBase {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_FuncCall { table.child(0).map({ child => CHIRFormat_FuncCall(child) }) }
    func GetIsSuperCall(): Bool { table.scalar(1, 1) != 0 }

    static func createApplyBase(
        builder: CHIRWireBuilder,
        base: UInt32,
        isSuperCall: Bool
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, if (isSuperCall) { 1u64 } else { 0u64 }, 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_InvokeBase {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_FuncCall { table.child(0).map({ child => CHIRFormat_FuncCall(child) }) }
    func GetOverflowStrategy(): CHIRFormat_OverflowStrategy { CHIRFormat_OverflowStrategy.decode(table.scalar(1, 1)) }

    static func createInvokeBase(
        builder: CHIRWireBuilder,
        base: UInt32,
        overflowStrategy: CHIRFormat_OverflowStrategy
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, overflowStrategy.bits(), 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_IntrinsicBase {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_FuncCall { table.child(0).map({ child => CHIRFormat_FuncCall(child) }) }
    func GetIntrinsicKind(): CHIRFormat_IntrinsicKind { CHIRFormat_IntrinsicKind.decode(table.scalar(1, 2)) }

    static func createIntrinsicBase(
        builder: CHIRWireBuilder,
        base: UInt32,
        intrinsicKind: CHIRFormat_IntrinsicKind
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, intrinsicKind.bits(), 2)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_NumericCastBase {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetOverflowStrategy(): CHIRFormat_OverflowStrategy { CHIRFormat_OverflowStrategy.decode(table.scalar(1, 1)) }

    static func createNumericCastBase(
        builder: CHIRWireBuilder,
        base: UInt32,
        overflowStrategy: CHIRFormat_OverflowStrategy
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, overflowStrategy.bits(), 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_Branch {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetSourceExpr(): CHIRFormat_SourceExpr { CHIRFormat_SourceExpr.decode(table.scalar(1, 1)) }

    static func createBranch(
        builder: CHIRWireBuilder,
        base: UInt32,
        sourceExpr: CHIRFormat_SourceExpr
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, sourceExpr.bits(), 1)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_MultiBranch {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetCaseValues(): Array<UInt64> { table.scalars(1, 8, { v => v }) }
    func GetSourceExpr(): CHIRFormat_SourceExpr { CHIRFormat_SourceExpr.decode(table.scalar(2, 1, fallback: 9)) }

    static func createMultiBranch(
        builder: CHIRWireBuilder,
        base: UInt32,
        caseValues: UInt32,
        sourceExpr: CHIRFormat_SourceExpr
    ): UInt32 {
        builder.beginTable(3)
        builder.scalar(2, sourceExpr.bits(), 1, fallback: 9)
        builder.offset(1, caseValues)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_GetElementRef {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetPath(): Array<UInt64> { table.scalars(1, 8, { v => v }) }

    static func createGetElementRef(
        builder: CHIRWireBuilder,
        base: UInt32,
        path: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.offset(1, path)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_GetElementByName {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetFieldNames(): Array<?String> { table.strings(1) }

    static func createGetElementByName(
        builder: CHIRWireBuilder,
        base: UInt32,
        fieldNames: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.offset(1, fieldNames)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_StoreElementRef {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetPath(): Array<UInt64> { table.scalars(1, 8, { v => v }) }

    static func createStoreElementRef(
        builder: CHIRWireBuilder,
        base: UInt32,
        path: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.offset(1, path)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_StoreElementByName {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetFieldNames(): Array<?String> { table.strings(1) }

    static func createStoreElementByName(
        builder: CHIRWireBuilder,
        base: UInt32,
        fieldNames: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.offset(1, fieldNames)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_InstanceOf {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetTargetType(): UInt32 { UInt32(table.scalar(1, 4)) }

    static func createInstanceOf(
        builder: CHIRWireBuilder,
        base: UInt32,
        targetType: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, UInt64(targetType), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_Field {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetPath(): Array<UInt64> { table.scalars(1, 8, { v => v }) }

    static func createField(
        builder: CHIRWireBuilder,
        base: UInt32,
        path: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.offset(1, path)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_FieldByName {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetFieldNames(): Array<?String> { table.strings(1) }

    static func createFieldByName(
        builder: CHIRWireBuilder,
        base: UInt32,
        fieldNames: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.offset(1, fieldNames)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_RawArrayAllocateBase {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetElementType(): UInt32 { UInt32(table.scalar(1, 4)) }

    static func createRawArrayAllocateBase(
        builder: CHIRWireBuilder,
        base: UInt32,
        elementType: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, UInt64(elementType), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_Debug {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetSrcCodeName(): String { table.stringField(1) }

    static func createDebug(
        builder: CHIRWireBuilder,
        base: UInt32,
        srcCodeName: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.offset(1, srcCodeName)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_SpawnBase {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetExecuteClosure(): UInt32 { UInt32(table.scalar(1, 4)) }

    static func createSpawnBase(
        builder: CHIRWireBuilder,
        base: UInt32,
        executeClosure: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, UInt64(executeClosure), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_Lambda {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetFuncTy(): UInt32 { UInt32(table.scalar(1, 4)) }
    func GetIsLocalFunc(): Bool { table.scalar(2, 1) != 0 }
    func GetIdentifier(): String { table.stringField(3) }
    func GetSrcCodeName(): String { table.stringField(4) }
    func GetParams(): Array<UInt32> { table.scalars(5, 4, { v => UInt32(v) }) }
    func GetGenericTypeParams(): Array<UInt32> { table.scalars(6, 4, { v => UInt32(v) }) }
    func GetRetVal(): UInt32 { UInt32(table.scalar(8, 4)) }
    func GetIsCompileTimeValue(): Bool { table.scalar(9, 1) != 0 }
    func GetParamDftValHostParam(): UInt32 { UInt32(table.scalar(10, 4)) }
    func GetGenericDecl(): UInt32 { UInt32(table.scalar(11, 4)) }

    static func createLambda(
        builder: CHIRWireBuilder,
        base: UInt32,
        funcTy: UInt32,
        isLocalFunc: Bool,
        identifier: UInt32,
        srcCodeName: UInt32,
        params: UInt32,
        genericTypeParams: UInt32,
        body: UInt32,
        retVal: UInt32,
        isCompileTimeValue: Bool,
        paramDftValHostParam: UInt32,
        genericDecl: UInt32
    ): UInt32 {
        builder.beginTable(12)
        builder.scalar(11, UInt64(genericDecl), 4)
        builder.scalar(10, UInt64(paramDftValHostParam), 4)
        builder.scalar(9, if (isCompileTimeValue) { 1u64 } else { 0u64 }, 1)
        builder.scalar(8, UInt64(retVal), 4)
        builder.scalar(7, UInt64(body), 4)
        builder.offset(6, genericTypeParams)
        builder.offset(5, params)
        builder.offset(4, srcCodeName)
        builder.offset(3, identifier)
        builder.scalar(2, if (isLocalFunc) { 1u64 } else { 0u64 }, 1)
        builder.scalar(1, UInt64(funcTy), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_GetInstantiateValue {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetInstantiateTypes(): Array<UInt32> { table.scalars(1, 4, { v => UInt32(v) }) }

    static func createGetInstantiateValue(
        builder: CHIRWireBuilder,
        base: UInt32,
        instantiateTypes: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.offset(1, instantiateTypes)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_GetRTTIStatic {
    private let table: CHIRWireTable

    init(table: CHIRWireTable) {
        this.table = table
    }

    func GetBase(): ?CHIRFormat_Expression { table.child(0).map({ child => CHIRFormat_Expression(child) }) }
    func GetRttiType(): UInt32 { UInt32(table.scalar(1, 4)) }

    static func createGetRTTIStatic(
        builder: CHIRWireBuilder,
        base: UInt32,
        rttiType: UInt32
    ): UInt32 {
        builder.beginTable(2)
        builder.scalar(1, UInt64(rttiType), 4)
        builder.offset(0, base)
        return builder.endTable()
    }
}

struct CHIRFormat_CHIRPackage {
    private let table: CHIRWireTable
    private let typesSize: Int64
    private let valuesSize: Int64
    private let exprsSize: Int64
    private let defsSize: Int64

    init(table: CHIRWireTable) {
        this.table = table
        this.typesSize = table.unionSize(3)
        this.valuesSize = table.unionSize(5)
        this.exprsSize = table.unionSize(7)
        this.defsSize = table.unionSize(9)
    }

    func GetName(): String { table.stringField(0) }
    func GetPkgAccessLevel(): CHIRFormat_PackageAccessLevel { CHIRFormat_PackageAccessLevel.decode(table.scalar(2, 1)) }
    func GetTypesType(i: UInt32): CHIRFormat_TypeElem {
        if (Int64(i) >= typesSize) { throw CHIRException("Invalid types index: ${i}") }
        CHIRFormat_TypeElem.decode(table.tag(3, i))
    }
    func GetTypesAsType(i: UInt32): ?CHIRFormat_Type {
        table.arm(3, i, 1, { child => CHIRFormat_Type(child) })
    }
    func GetTypesAsRawArrayType(i: UInt32): ?CHIRFormat_RawArrayType {
        table.arm(3, i, 2, { child => CHIRFormat_RawArrayType(child) })
    }
    func GetTypesAsVArrayType(i: UInt32): ?CHIRFormat_VArrayType {
        table.arm(3, i, 3, { child => CHIRFormat_VArrayType(child) })
    }
    func GetTypesAsFuncType(i: UInt32): ?CHIRFormat_FuncType {
        table.arm(3, i, 4, { child => CHIRFormat_FuncType(child) })
    }
    func GetTypesAsCustomType(i: UInt32): ?CHIRFormat_CustomType {
        table.arm(3, i, 5, { child => CHIRFormat_CustomType(child) })
    }
    func GetTypesAsGenericType(i: UInt32): ?CHIRFormat_GenericType {
        table.arm(3, i, 6, { child => CHIRFormat_GenericType(child) })
    }
    func GetValuesSize(): Int64 { valuesSize }
    func GetValuesType(i: UInt32): CHIRFormat_ValueElem {
        if (Int64(i) >= valuesSize) { throw CHIRException("Invalid values index: ${i}") }
        CHIRFormat_ValueElem.decode(table.tag(5, i))
    }
    func GetValuesAsBoolLiteral(i: UInt32): ?CHIRFormat_BoolLiteral {
        table.arm(5, i, 1, { child => CHIRFormat_BoolLiteral(child) })
    }
    func GetValuesAsRuneLiteral(i: UInt32): ?CHIRFormat_RuneLiteral {
        table.arm(5, i, 2, { child => CHIRFormat_RuneLiteral(child) })
    }
    func GetValuesAsStringLiteral(i: UInt32): ?CHIRFormat_StringLiteral {
        table.arm(5, i, 3, { child => CHIRFormat_StringLiteral(child) })
    }
    func GetValuesAsIntLiteral(i: UInt32): ?CHIRFormat_IntLiteral {
        table.arm(5, i, 4, { child => CHIRFormat_IntLiteral(child) })
    }
    func GetValuesAsFloatLiteral(i: UInt32): ?CHIRFormat_FloatLiteral {
        table.arm(5, i, 5, { child => CHIRFormat_FloatLiteral(child) })
    }
    func GetValuesAsUnitLiteral(i: UInt32): ?CHIRFormat_UnitLiteral {
        table.arm(5, i, 6, { child => CHIRFormat_UnitLiteral(child) })
    }
    func GetValuesAsNullLiteral(i: UInt32): ?CHIRFormat_NullLiteral {
        table.arm(5, i, 7, { child => CHIRFormat_NullLiteral(child) })
    }
    func GetValuesAsParameter(i: UInt32): ?CHIRFormat_Parameter {
        table.arm(5, i, 8, { child => CHIRFormat_Parameter(child) })
    }
    func GetValuesAsLocalVar(i: UInt32): ?CHIRFormat_LocalVar {
        table.arm(5, i, 9, { child => CHIRFormat_LocalVar(child) })
    }
    func GetValuesAsGlobalVar(i: UInt32): ?CHIRFormat_GlobalVar {
        table.arm(5, i, 10, { child => CHIRFormat_GlobalVar(child) })
    }
    func GetValuesAsFunction(i: UInt32): ?CHIRFormat_Function {
        table.arm(5, i, 11, { child => CHIRFormat_Function(child) })
    }
    func GetValuesAsBlock(i: UInt32): ?CHIRFormat_Block {
        table.arm(5, i, 12, { child => CHIRFormat_Block(child) })
    }
    func GetValuesAsBlockGroup(i: UInt32): ?CHIRFormat_BlockGroup {
        table.arm(5, i, 13, { child => CHIRFormat_BlockGroup(child) })
    }
    func GetExprsType(i: UInt32): CHIRFormat_ExpressionElem {
        if (Int64(i) >= exprsSize) { throw CHIRException("Invalid exprs index: ${i}") }
        CHIRFormat_ExpressionElem.decode(table.tag(7, i))
    }
    func GetExprsAsExpression(i: UInt32): ?CHIRFormat_Expression {
        table.arm(7, i, 1, { child => CHIRFormat_Expression(child) })
    }
    func GetExprsAsAllocateBase(i: UInt32): ?CHIRFormat_AllocateBase {
        table.arm(7, i, 2, { child => CHIRFormat_AllocateBase(child) })
    }
    func GetExprsAsApplyBase(i: UInt32): ?CHIRFormat_ApplyBase {
        table.arm(7, i, 3, { child => CHIRFormat_ApplyBase(child) })
    }
    func GetExprsAsBinaryExpressionBase(i: UInt32): ?CHIRFormat_BinaryExpressionBase {
        table.arm(7, i, 4, { child => CHIRFormat_BinaryExpressionBase(child) })
    }
    func GetExprsAsBranch(i: UInt32): ?CHIRFormat_Branch {
        table.arm(7, i, 5, { child => CHIRFormat_Branch(child) })
    }
    func GetExprsAsDebug(i: UInt32): ?CHIRFormat_Debug {
        table.arm(7, i, 6, { child => CHIRFormat_Debug(child) })
    }
    func GetExprsAsField(i: UInt32): ?CHIRFormat_Field {
        table.arm(7, i, 7, { child => CHIRFormat_Field(child) })
    }
    func GetExprsAsFieldByName(i: UInt32): ?CHIRFormat_FieldByName {
        table.arm(7, i, 8, { child => CHIRFormat_FieldByName(child) })
    }
    func GetExprsAsGetElementByName(i: UInt32): ?CHIRFormat_GetElementByName {
        table.arm(7, i, 9, { child => CHIRFormat_GetElementByName(child) })
    }
    func GetExprsAsGetElementRef(i: UInt32): ?CHIRFormat_GetElementRef {
        table.arm(7, i, 10, { child => CHIRFormat_GetElementRef(child) })
    }
    func GetExprsAsGetInstantiateValue(i: UInt32): ?CHIRFormat_GetInstantiateValue {
        table.arm(7, i, 11, { child => CHIRFormat_GetInstantiateValue(child) })
    }
    func GetExprsAsGetRTTIStatic(i: UInt32): ?CHIRFormat_GetRTTIStatic {
        table.arm(7, i, 12, { child => CHIRFormat_GetRTTIStatic(child) })
    }
    func GetExprsAsInstanceOf(i: UInt32): ?CHIRFormat_InstanceOf {
        table.arm(7, i, 13, { child => CHIRFormat_InstanceOf(child) })
    }
    func GetExprsAsIntrinsicBase(i: UInt32): ?CHIRFormat_IntrinsicBase {
        table.arm(7, i, 14, { child => CHIRFormat_IntrinsicBase(child) })
    }
    func GetExprsAsInvokeBase(i: UInt32): ?CHIRFormat_InvokeBase {
        table.arm(7, i, 15, { child => CHIRFormat_InvokeBase(child) })
    }
    func GetExprsAsLambda(i: UInt32): ?CHIRFormat_Lambda {
        table.arm(7, i, 16, { child => CHIRFormat_Lambda(child) })
    }
    func GetExprsAsMultiBranch(i: UInt32): ?CHIRFormat_MultiBranch {
        table.arm(7, i, 17, { child => CHIRFormat_MultiBranch(child) })
    }
    func GetExprsAsNumericCastBase(i: UInt32): ?CHIRFormat_NumericCastBase {
        table.arm(7, i, 18, { child => CHIRFormat_NumericCastBase(child) })
    }
    func GetExprsAsRawArrayAllocateBase(i: UInt32): ?CHIRFormat_RawArrayAllocateBase {
        table.arm(7, i, 19, { child => CHIRFormat_RawArrayAllocateBase(child) })
    }
    func GetExprsAsSpawnBase(i: UInt32): ?CHIRFormat_SpawnBase {
        table.arm(7, i, 20, { child => CHIRFormat_SpawnBase(child) })
    }
    func GetExprsAsStoreElementByName(i: UInt32): ?CHIRFormat_StoreElementByName {
        table.arm(7, i, 21, { child => CHIRFormat_StoreElementByName(child) })
    }
    func GetExprsAsStoreElementRef(i: UInt32): ?CHIRFormat_StoreElementRef {
        table.arm(7, i, 22, { child => CHIRFormat_StoreElementRef(child) })
    }
    func GetExprsAsUnaryExpressionBase(i: UInt32): ?CHIRFormat_UnaryExpressionBase {
        table.arm(7, i, 23, { child => CHIRFormat_UnaryExpressionBase(child) })
    }
    func GetDefsSize(): Int64 { defsSize }
    func GetDefsType(i: UInt32): CHIRFormat_CustomTypeDefElem {
        if (Int64(i) >= defsSize) { throw CHIRException("Invalid defs index: ${i}") }
        CHIRFormat_CustomTypeDefElem.decode(table.tag(9, i))
    }
    func GetDefsAsEnumDef(i: UInt32): ?CHIRFormat_EnumDef {
        table.arm(9, i, 1, { child => CHIRFormat_EnumDef(child) })
    }
    func GetDefsAsStructDef(i: UInt32): ?CHIRFormat_StructDef {
        table.arm(9, i, 2, { child => CHIRFormat_StructDef(child) })
    }
    func GetDefsAsClassDef(i: UInt32): ?CHIRFormat_ClassDef {
        table.arm(9, i, 3, { child => CHIRFormat_ClassDef(child) })
    }
    func GetDefsAsExtendDef(i: UInt32): ?CHIRFormat_ExtendDef {
        table.arm(9, i, 4, { child => CHIRFormat_ExtendDef(child) })
    }
    func GetPackageInitFunc(): UInt32 { UInt32(table.scalar(11, 4)) }
    func GetPackageLiteralInitFunc(): UInt32 { UInt32(table.scalar(13, 4)) }
    func GetModuleAsm(): Array<?String> { table.strings(14) }

    static func createCHIRPackage(
        builder: CHIRWireBuilder,
        name: UInt32,
        path: UInt32,
        pkgAccessLevel: CHIRFormat_PackageAccessLevel,
        typesType: UInt32,
        types: UInt32,
        valuesType: UInt32,
        values: UInt32,
        exprsType: UInt32,
        exprs: UInt32,
        defsType: UInt32,
        defs: UInt32,
        packageInitFunc: UInt32,
        phase: CHIRFormat_Phase,
        packageLiteralInitFunc: UInt32,
        moduleAsm: UInt32
    ): UInt32 {
        builder.beginTable(15)
        builder.offset(14, moduleAsm)
        builder.scalar(13, UInt64(packageLiteralInitFunc), 4)
        builder.scalar(12, phase.bits(), 1)
        builder.scalar(11, UInt64(packageInitFunc), 4)
        builder.offset(10, defs)
        builder.offset(9, defsType)
        builder.offset(8, exprs)
        builder.offset(7, exprsType)
        builder.offset(6, values)
        builder.offset(5, valuesType)
        builder.offset(4, types)
        builder.offset(3, typesType)
        builder.scalar(2, pkgAccessLevel.bits(), 1)
        builder.offset(1, path)
        builder.offset(0, name)
        return builder.endTable()
    }
}

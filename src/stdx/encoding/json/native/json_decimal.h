/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

#ifndef STDX_JSON_DECIMAL_H
#define STDX_JSON_DECIMAL_H

#if (defined(__unix__) || defined(__APPLE__)) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif

#include <locale.h>
#include <math.h>
#include <stdbool.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// Each archive exports only its own FFI. The conversion code has internal linkage.
#if defined(_WIN32)
typedef _locale_t NumericLocale;
#elif defined(__unix__) || defined(__APPLE__)
typedef locale_t NumericLocale;
#else
typedef void* NumericLocale;
#endif

#if defined(_WIN32) || defined(__unix__) || defined(__APPLE__)
static NumericLocale GetNumericLocale(void)
{
    static _Atomic(NumericLocale) cached = NULL;
    NumericLocale loc = atomic_load_explicit(&cached, memory_order_acquire);
    if (loc != NULL) {
        return loc;
    }
#if defined(_WIN32)
    NumericLocale created = _create_locale(LC_NUMERIC, "C");
#else
    NumericLocale created = newlocale(LC_NUMERIC_MASK, "C", NULL);
#endif
    if (created == NULL || atomic_compare_exchange_strong(&cached, &loc, created)) {
        return created;
    }
    // Another thread published its locale first.
#if defined(_WIN32)
    _free_locale(created);
#else
    freelocale(created);
#endif
    return loc;
}
#endif

// Never probe a mutable global locale: it can change before the conversion.
static bool BeginNumericLocale(NumericLocale* loc)
{
#if defined(_WIN32)
    *loc = GetNumericLocale();
    return *loc != NULL;
#elif defined(__unix__) || defined(__APPLE__)
    NumericLocale numeric = GetNumericLocale();
    // Save the previous thread locale for restoration, including LC_GLOBAL_LOCALE.
    return numeric != NULL && (*loc = uselocale(numeric)) != NULL;
#elif defined(__wasi__)
    // wasi-libc has a fixed decimal point and needs no thread locale.
    *loc = NULL;
    return true;
#else
    (void)loc;
    return false;
#endif
}

static void EndNumericLocale(NumericLocale loc)
{
#if defined(__unix__) || defined(__APPLE__)
    uselocale(loc);
#else
    (void)loc;
#endif
}

static double ParseDecimal(const char* text, char** end, NumericLocale loc)
{
#if defined(_WIN32)
    return _strtod_l(text, end, loc);
#else
    (void)loc;
    return strtod(text, end);
#endif
}

static int PrintDecimal(char* text, size_t size, int digits, double num, NumericLocale loc)
{
#if defined(_WIN32)
    return _snprintf_l(text, size, "%.*g", loc, digits, num);
#else
    (void)loc;
    return snprintf(text, size, "%.*g", digits, num);
#endif
}

static int64_t FormatFloat(uint8_t* buffer, int64_t capacity, double num)
{
    char tmp[32];
    NumericLocale loc;
    if (!BeginNumericLocale(&loc)) {
        return -1;
    }
    int len = PrintDecimal(tmp, sizeof(tmp), 15, num, loc);
    if (len > 0 && (size_t)len < sizeof(tmp)) {
        char* end = NULL;
        double parsed = ParseDecimal(tmp, &end, loc);
        if (end != tmp + len || memcmp(&parsed, &num, sizeof(double)) != 0) {
            len = PrintDecimal(tmp, sizeof(tmp), 17, num, loc);
        }
    }
    EndNumericLocale(loc);
    if (len <= 0 || (size_t)len >= sizeof(tmp)) {
        return -1;
    }
    if (len <= capacity) {
        memcpy(buffer, tmp, (size_t)len);
    }
    return len;
}

#endif

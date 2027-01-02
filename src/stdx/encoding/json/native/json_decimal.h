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

// POSIX needs the previous locale for restoration; Windows takes the C locale explicitly.
static NumericLocale BeginNumericLocale(void)
{
#if defined(_WIN32)
    return GetNumericLocale();
#elif defined(__unix__) || defined(__APPLE__)
    NumericLocale loc = GetNumericLocale();
    return loc == NULL ? NULL : uselocale(loc);
#else
    return NULL;
#endif
}

static void EndNumericLocale(NumericLocale loc)
{
#if defined(__unix__) || defined(__APPLE__)
    if (loc != NULL) {
        uselocale(loc);
    }
#else
    (void)loc;
#endif
}

static char DecimalPoint(NumericLocale loc)
{
#if defined(_WIN32) || defined(__unix__) || defined(__APPLE__)
    if (loc == NULL) {
        // Probe the thread's radix without localeconv's shared storage. Reject
        // separators that cannot be translated in place in the private buffer.
        char probe[4];
        return snprintf(probe, sizeof(probe), "%.1f", 1.0) == 3 ? probe[1] : '\0';
    }
#else
    (void)loc;
#endif
    return '.';
}

static double ParseDecimal(const char* text, char** end, NumericLocale loc)
{
#if defined(_WIN32)
    if (loc != NULL) {
        return _strtod_l(text, end, loc);
    }
#else
    (void)loc;
#endif
    return strtod(text, end);
}

static int PrintDecimal(char* text, size_t size, int digits, double num, NumericLocale loc)
{
#if defined(_WIN32)
    if (loc != NULL) {
        return _snprintf_l(text, size, "%.*g", loc, digits, num);
    }
#else
    (void)loc;
#endif
    return snprintf(text, size, "%.*g", digits, num);
}

static int64_t FormatFloat(uint8_t* buffer, int64_t capacity, double num)
{
    char tmp[32];
    NumericLocale loc = BeginNumericLocale();
    char point = DecimalPoint(loc);
    int len = PrintDecimal(tmp, sizeof(tmp), 15, num, loc);
    if (len > 0 && (size_t)len < sizeof(tmp)) {
        char* end = NULL;
        double parsed = ParseDecimal(tmp, &end, loc);
        if (end != tmp + len || memcmp(&parsed, &num, sizeof(double)) != 0) {
            len = PrintDecimal(tmp, sizeof(tmp), 17, num, loc);
        }
    }
    EndNumericLocale(loc);
    if (point == '\0' || len <= 0 || (size_t)len >= sizeof(tmp)) {
        return -1;
    }
    if (point != '.') {
        char* radix = strchr(tmp, point);
        if (radix != NULL) {
            *radix = '.';
        }
    }
    if (len <= capacity) {
        memcpy(buffer, tmp, (size_t)len);
    }
    return len;
}

#endif

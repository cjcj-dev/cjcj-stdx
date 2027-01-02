/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

#if (defined(__unix__) || defined(__APPLE__)) && !defined(_GNU_SOURCE)
#define _GNU_SOURCE
#endif

#include <locale.h>
#include <math.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "json_string_escape.h"

#if defined(_WIN32)
typedef _locale_t NumericLocale;
#elif defined(__unix__) || defined(__APPLE__)
typedef locale_t NumericLocale;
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

static double ParseDecimal(const char* text, char** end)
{
#if defined(_WIN32)
    NumericLocale loc = GetNumericLocale();
    if (loc != NULL) {
        return _strtod_l(text, end, loc);
    }
#endif
    return strtod(text, end);
}

static int PrintDecimal(char* text, size_t size, int digits, double num)
{
#if defined(_WIN32)
    NumericLocale loc = GetNumericLocale();
    if (loc != NULL) {
        return _snprintf_l(text, size, "%.*g", loc, digits, num);
    }
#endif
    return snprintf(text, size, "%.*g", digits, num);
}

static int64_t FormatFloat(uint8_t* buffer, int64_t capacity, double num)
{
    // %.15g spells these integers without an exponent. Compare bits to preserve -0.
    if (capacity >= 16 && num > -1e15 && num < 1e15) {
        int64_t integer = (int64_t)num;
        double roundTrip = (double)integer;
        if (memcmp(&roundTrip, &num, sizeof(double)) == 0) {
            return CJ_JSON_WriteBufferAppendInt(buffer, integer);
        }
    }
    char tmp[32];
#if defined(__unix__) || defined(__APPLE__)
    locale_t previous = uselocale(GetNumericLocale());
#endif
    int len = PrintDecimal(tmp, sizeof(tmp), 15, num);
    if (len > 0 && (size_t)len < sizeof(tmp)) {
        char* end = NULL;
        double parsed = ParseDecimal(tmp, &end);
        if (end != tmp + len || memcmp(&parsed, &num, sizeof(double)) != 0) {
            len = PrintDecimal(tmp, sizeof(tmp), 17, num);
        }
    }
#if defined(__unix__) || defined(__APPLE__)
    if (previous != NULL) {
        uselocale(previous);
    }
#endif
    if (len <= 0 || (size_t)len >= sizeof(tmp)) {
        return -1;
    }
    if (len <= capacity) {
        memcpy(buffer, tmp, (size_t)len);
    }
    return len;
}

int64_t CJ_JSON_WriteBufferAppendFloat(uint8_t* buffer, int64_t capacity, double num)
{
    // The DOM writer uses the required size to grow its buffer.
    return FormatFloat(buffer, capacity, num);
}

int64_t CJ_JSON_FloatPrint(double num, uint8_t* dest, int64_t destSize)
{
    if (dest == NULL || destSize <= 0 || destSize > INT32_MAX) {
        return -1;
    }
    int64_t len = FormatFloat(dest, destSize, num);
    return len > destSize ? -1 : len;
}

int64_t CJ_JSON_WriteBufferAppendInt(uint8_t* buffer, const int64_t num)
{
    if (num < 0) {
        uint64_t unum = (uint64_t)(-(num + 1)) + 1;
        buffer[0] = '-';
        buffer++;
        return CJ_JSON_WriteBufferAppendUint(buffer, unum) + 1;
    } else {
        return CJ_JSON_WriteBufferAppendUint(buffer, (uint64_t)num);
    }
}

int64_t CJ_JSON_WriteBufferAppendUint(uint8_t* buffer, const uint64_t num)
{
    static const char pairs[] =
        "0001020304050607080910111213141516171819"
        "2021222324252627282930313233343536373839"
        "4041424344454647484950515253545556575859"
        "6061626364656667686970717273747576777879"
        "8081828384858687888990919293949596979899";
    uint8_t digits[20];
    size_t pos = sizeof(digits);
    uint64_t rest = num;
    while (rest >= 100) {
        pos -= 2;
        memcpy(digits + pos, pairs + 2 * (rest % 100), 2);
        rest /= 100;
    }
    if (rest < 10) {
        digits[--pos] = (uint8_t)('0' + rest);
    } else {
        pos -= 2;
        memcpy(digits + pos, pairs + 2 * rest, 2);
    }
    size_t len = sizeof(digits) - pos;
    memcpy(buffer, digits + pos, len);
    return (int64_t)len;
}

double CJ_JSON_ParseFloat64(const uint8_t* data, int64_t start, int64_t end)
{
    if (start >= end) {
        return 0.0;
    }

    if (data == NULL || start < 0 || (uint64_t)end > SIZE_MAX || end - start >= INT32_MAX) {
        return HUGE_VAL;
    }

    // Create a null-terminated temporary buffer
    int64_t len = end - start;
    char stackTemp[512];
    char* temp = stackTemp;

    if (len >= (int64_t)sizeof(stackTemp)) {
        temp = (char*)malloc((size_t)len + 1);
        if (temp == NULL) {
            return HUGE_VAL;
        }
    }

    memcpy(temp, data + start, (size_t)len);
    temp[len] = '\0';
    char* endptr = NULL;
#if defined(__unix__) || defined(__APPLE__)
    locale_t previous = uselocale(GetNumericLocale());
#endif
    double result = ParseDecimal(temp, &endptr);
#if defined(__unix__) || defined(__APPLE__)
    if (previous != NULL) {
        uselocale(previous);
    }
#endif
    if (endptr != temp + len) {
        result = HUGE_VAL;
    }
    if (temp != stackTemp) {
        free(temp);
    }
    return result;
}

/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

#include "json_decimal.h"
#include "json_string_escape.h"

int64_t CJ_JSON_WriteBufferAppendFloat(uint8_t* buffer, int64_t capacity, double num)
{
    // %.15g spells these integers without an exponent. Compare bits to preserve -0.
    if (capacity >= 16 && num > -1e15 && num < 1e15) {
        int64_t integer = (int64_t)num;
        double roundTrip = (double)integer;
        if (memcmp(&roundTrip, &num, sizeof(double)) == 0) {
            return CJ_JSON_WriteBufferAppendInt(buffer, integer);
        }
    }
    // The DOM writer uses the required size to grow its buffer.
    return FormatFloat(buffer, capacity, num);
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
    NumericLocale loc = BeginNumericLocale();
    char point = DecimalPoint(loc);
    double result = HUGE_VAL;
    if (point != '\0' && (point == '.' || strchr(temp, point) == NULL)) {
        if (point != '.') {
            char* radix = strchr(temp, '.');
            if (radix != NULL) {
                *radix = point;
            }
        }
        result = ParseDecimal(temp, &endptr, loc);
    }
    EndNumericLocale(loc);
    if (endptr != temp + len) {
        result = HUGE_VAL;
    }
    if (temp != stackTemp) {
        free(temp);
    }
    return result;
}

/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

#if defined(__unix__) || defined(__APPLE__)
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <locale.h>
#elif defined(_WIN32)
#include <locale.h>
#endif

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "json_string_escape.h"

#if defined(__unix__) || defined(__APPLE__)
static locale_t g_c_numeric_locale = (locale_t)0;

static locale_t get_c_numeric_locale(void)
{
    locale_t loc = __atomic_load_n(&g_c_numeric_locale, __ATOMIC_ACQUIRE);
    if (loc != (locale_t)0) {
        return loc;
    }
    locale_t created = newlocale(LC_NUMERIC_MASK, "C", (locale_t)0);
    if (created == (locale_t)0) {
        return (locale_t)0;
    }
    locale_t expected = (locale_t)0;
    if (!__atomic_compare_exchange_n(&g_c_numeric_locale, &expected, created,
                                     0, __ATOMIC_RELEASE, __ATOMIC_ACQUIRE)) {
        freelocale(created);
        return expected;
    }
    return created;
}
#elif defined(_WIN32)
static _locale_t get_c_numeric_locale(void)
{
    static _locale_t c_loc = NULL;
    if (c_loc == NULL) {
        c_loc = _create_locale(LC_NUMERIC, "C");
    }
    return c_loc;
}
#endif

// Zero means a clean byte. The remaining codes are the bytes that
// follow a backslash. The DOM's HTML-safe mode additionally escapes '&'.
static const uint8_t ESCAPE_CODES[256] = {
    'u', 'u', 'u', 'u', 'u', 'u', 'u', 'u', 'b', 't', 'n', 'u', 'f', 'r', 'u', 'u',
    'u', 'u', 'u', 'u', 'u', 'u', 'u', 'u', 'u', 'u', 'u', 'u', 'u', 'u', 'u', 'u',
    ['"'] = '"', ['\\'] = '\\', [127] = 'u'
};

#if defined(__SSE2__)
static inline __m128i EscapeLanes(__m128i bytes, bool htmlSafe)
{
    __m128i extra = _mm_cmpeq_epi8(bytes, _mm_set1_epi8(127));
    if (htmlSafe) {
        extra = _mm_or_si128(extra, _mm_cmpeq_epi8(bytes, _mm_set1_epi8('&')));
    }
    return _mm_or_si128(JsonStringStops(bytes), extra);
}
#endif

int64_t CJ_JSON_ReplaceEscapeChar(const uint8_t* input, int64_t inputlen, uint8_t* buffer, bool htmlSafe)
{
    static const uint8_t hex[] = "0123456789abcdef";
    uint8_t* out = buffer;
#if !defined(__SSE2__)
    enum { INLINE_BYTES = 8 };
    int64_t start = 0;
#endif
    int64_t i = 0;
    while (i < inputlen) {
        int64_t end = inputlen;
#if defined(__SSE2__)
        // Copy clean blocks directly. Process a mixed block just once, even
        // when every byte needs escaping.
        if (inputlen - i >= 16) {
            __m128i bytes = _mm_loadu_si128((const __m128i*)(input + i));
            if (_mm_movemask_epi8(EscapeLanes(bytes, htmlSafe)) == 0) {
                _mm_storeu_si128((__m128i*)out, bytes);
                out += 16;
                i += 16;
                continue;
            }
            end = i + 16;
        }
#endif
        for (; i < end; ++i) {
            uint8_t b = input[i];
            uint8_t code = (htmlSafe && b == '&') ? 'u' : ESCAPE_CODES[b];
            if (code == 0) {
#if defined(__SSE2__)
                *out++ = b;
#else
                if (i - start < INLINE_BYTES) {
                    *out++ = b;
                }
#endif
                continue;
            }
#if !defined(__SSE2__)
            if (i - start > INLINE_BYTES) {
                memcpy(out, input + start + INLINE_BYTES, (size_t)(i - start - INLINE_BYTES));
                out += i - start - INLINE_BYTES;
            }
            start = i + 1;
#endif
            *out++ = '\\';
            *out++ = code;
            if (code == 'u') {
                *out++ = '0';
                *out++ = '0';
                *out++ = hex[b >> 4];
                *out++ = hex[b & 15];
            }
        }
    }
#if !defined(__SSE2__)
    if (inputlen - start > INLINE_BYTES) {
        memcpy(out, input + start + INLINE_BYTES, (size_t)(inputlen - start - INLINE_BYTES));
        out += inputlen - start - INLINE_BYTES;
    }
#endif
    return out - buffer;
}

// Format a finite double with full round-trip precision without rounding small
// values like 1e-7 to 0, independent of process LC_NUMERIC. Try %.15g first for
// clean decimal spelling, falling back to %.17g whenever round-trip parsing does
// not reproduce the exact IEEE-754 value.
int64_t CJ_JSON_WriteBufferAppendFloat(uint8_t* buffer, int64_t capacity, double num)
{
    // %.15g prints integers below 10^15 without an exponent. Keep -0 and
    // small caller buffers on the general path (which reports required size).
    if (capacity >= 16 && num > -1e15 && num < 1e15) {
        int64_t integer = (int64_t)num;
        double roundTrip = (double)integer;
        if (memcmp(&roundTrip, &num, sizeof(double)) == 0) {
            return CJ_JSON_WriteBufferAppendInt(buffer, integer);
        }
    }
    char tmp[32];
    int len;
#if defined(__unix__) || defined(__APPLE__)
    locale_t c_loc = get_c_numeric_locale();
    locale_t prev = (c_loc != (locale_t)0) ? uselocale(c_loc) : (locale_t)0;
    len = snprintf(tmp, sizeof(tmp), "%.15g", num);
    if (len > 0 && (size_t)len < sizeof(tmp)) {
        char* endptr = NULL;
        double parsed = strtod(tmp, &endptr);
        if (memcmp(&parsed, &num, sizeof(double)) != 0 || endptr != tmp + len) {
            len = snprintf(tmp, sizeof(tmp), "%.17g", num);
        }
    }
    if (prev != (locale_t)0) {
        uselocale(prev);
    }
#elif defined(_WIN32)
    _locale_t c_loc = get_c_numeric_locale();
    len = (c_loc != NULL) ? _snprintf_l(tmp, sizeof(tmp), "%.15g", c_loc, num)
                          : snprintf(tmp, sizeof(tmp), "%.15g", num);
    if (len > 0 && (size_t)len < sizeof(tmp)) {
        char* endptr = NULL;
        double parsed = (c_loc != NULL) ? _strtod_l(tmp, &endptr, c_loc) : strtod(tmp, &endptr);
        if (memcmp(&parsed, &num, sizeof(double)) != 0 || endptr != tmp + len) {
            len = (c_loc != NULL) ? _snprintf_l(tmp, sizeof(tmp), "%.17g", c_loc, num)
                                  : snprintf(tmp, sizeof(tmp), "%.17g", num);
        }
    }
#else
    len = snprintf(tmp, sizeof(tmp), "%.15g", num);
    if (len > 0 && (size_t)len < sizeof(tmp)) {
        char* endptr = NULL;
        double parsed = strtod(tmp, &endptr);
        if (memcmp(&parsed, &num, sizeof(double)) != 0 || endptr != tmp + len) {
            len = snprintf(tmp, sizeof(tmp), "%.17g", num);
        }
    }
#endif
    if (len <= 0 || (size_t)len >= sizeof(tmp)) {
        return -1;
    }
    if ((int64_t)len <= capacity) {
        memcpy(buffer, tmp, (size_t)len);
    }
    return (int64_t)len;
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

int64_t CJ_JSON_StringEscapeCharNumGet(const uint8_t* input, int64_t strlen, bool htmlSafe)
{
    if (input == NULL || strlen <= 0) {
        return 0;
    }

    int64_t escapeCharacters = 0;
    int64_t i = 0;
#if defined(__SSE2__)
    if (strlen <= INT64_MAX / 5) {
        __m128i sums = _mm_setzero_si128();
        for (; i <= strlen - 16; i += 16) {
            __m128i bytes = _mm_loadu_si128((const __m128i*)(input + i));
            __m128i lanes = EscapeLanes(bytes, htmlSafe);
            if (_mm_movemask_epi8(lanes) == 0) {
                continue;
            }
            // The five short control escapes occupy 8..13 except 11.
            __m128i delta = _mm_sub_epi8(bytes, _mm_set1_epi8(8));
            __m128i shortCodes = _mm_cmpeq_epi8(_mm_subs_epu8(delta, _mm_set1_epi8(5)), _mm_setzero_si128());
            shortCodes = _mm_andnot_si128(_mm_cmpeq_epi8(bytes, _mm_set1_epi8(11)), shortCodes);
            shortCodes = _mm_or_si128(shortCodes, _mm_cmpeq_epi8(bytes, _mm_set1_epi8('"')));
            shortCodes = _mm_or_si128(shortCodes, _mm_cmpeq_epi8(bytes, _mm_set1_epi8('\\')));
            __m128i lengths = _mm_and_si128(lanes, _mm_or_si128(_mm_set1_epi8(1),
                _mm_andnot_si128(shortCodes, _mm_set1_epi8(4))));
            sums = _mm_add_epi64(sums, _mm_sad_epu8(lengths, _mm_setzero_si128()));
        }
        int64_t halves[2];
        _mm_storeu_si128((__m128i*)halves, sums);
        escapeCharacters = halves[0] + halves[1];
    }
#endif
    for (; i < strlen; ++i) {
        uint8_t b = input[i];
        uint8_t code = (htmlSafe && b == '&') ? 'u' : ESCAPE_CODES[b];
        int64_t add = code == 'u' ? 5 : (code != 0);
        if (escapeCharacters > INT64_MAX - add) {
            return -1;
        }
        escapeCharacters += add;
    }
    return escapeCharacters;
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
    double result;
#if defined(__unix__) || defined(__APPLE__)
    locale_t c_loc = get_c_numeric_locale();
    locale_t prev = (c_loc != (locale_t)0) ? uselocale(c_loc) : (locale_t)0;
    result = strtod(temp, &endptr);
    if (prev != (locale_t)0) {
        uselocale(prev);
    }
#elif defined(_WIN32)
    _locale_t c_loc = get_c_numeric_locale();
    result = (c_loc != NULL) ? _strtod_l(temp, &endptr, c_loc) : strtod(temp, &endptr);
#else
    result = strtod(temp, &endptr);
#endif
    if (endptr != temp + len) {
        result = HUGE_VAL;
    }
    if (temp != stackTemp) {
        free(temp);
    }
    return result;
}

#if defined(__BYTE_ORDER__) && defined(__ORDER_LITTLE_ENDIAN__) && __BYTE_ORDER__ == __ORDER_LITTLE_ENDIAN__
static inline uint64_t swar_json_str_stop(uint64_t w)
{
    uint64_t q = w ^ 0x2222222222222222ULL;
    uint64_t b = w ^ 0x5C5C5C5C5C5C5C5CULL;
    uint64_t ctrl = (w - 0x2020202020202020ULL) & ~w;
    return (((q - 0x0101010101010101ULL) & ~q)
          | ((b - 0x0101010101010101ULL) & ~b)
          | ctrl) & 0x8080808080808080ULL;
}
#endif

int64_t CJ_JSON_ScanStringStop(const uint8_t* data, int64_t from, int64_t size)
{
    int64_t pos = from;
#if defined(__BYTE_ORDER__) && defined(__ORDER_LITTLE_ENDIAN__) && __BYTE_ORDER__ == __ORDER_LITTLE_ENDIAN__
    while (pos + 16 <= size) {
        uint64_t w0, w1;
        memcpy(&w0, data + pos, 8);
        memcpy(&w1, data + pos + 8, 8);
        uint64_t h0 = swar_json_str_stop(w0);
        uint64_t h1 = swar_json_str_stop(w1);
        if ((h0 | h1) != 0) {
            if (h0 != 0) {
                return pos + (int64_t)(__builtin_ctzll(h0) >> 3);
            }
            return pos + 8 + (int64_t)(__builtin_ctzll(h1) >> 3);
        }
        pos += 16;
    }
    while (pos + 8 <= size) {
        uint64_t w;
        memcpy(&w, data + pos, 8);
        uint64_t h = swar_json_str_stop(w);
        if (h != 0) {
            return pos + (int64_t)(__builtin_ctzll(h) >> 3);
        }
        pos += 8;
    }
#endif
    while (pos < size) {
        uint8_t c = data[pos];
        if (c == '"' || c == '\\' || c < 0x20) {
            return pos;
        }
        pos++;
    }
    return size;
}

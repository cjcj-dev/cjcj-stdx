/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */

#ifndef JSON_STRING_ESCAPE_H
#define JSON_STRING_ESCAPE_H

#include <stdint.h>
#include <stdbool.h>

#if defined(__SSE2__)
#include <emmintrin.h>

// Unsigned comparison keeps UTF-8 continuation bytes out of the control range.
static inline __m128i JsonStringStops(__m128i bytes)
{
    __m128i controls = _mm_cmpeq_epi8(_mm_subs_epu8(bytes, _mm_set1_epi8(31)), _mm_setzero_si128());
    __m128i quotes = _mm_cmpeq_epi8(bytes, _mm_set1_epi8('"'));
    __m128i slashes = _mm_cmpeq_epi8(bytes, _mm_set1_epi8('\\'));
    return _mm_or_si128(controls, _mm_or_si128(quotes, slashes));
}
#endif

int64_t CJ_JSON_ReplaceEscapeChar(const uint8_t* input, int64_t inputlen, uint8_t* buffer, bool htmlSafe);

int64_t CJ_JSON_WriteBufferAppendFloat(uint8_t* buffer, int64_t capacity, double num);

int64_t CJ_JSON_WriteBufferAppendInt(uint8_t* buffer, const int64_t num);

int64_t CJ_JSON_StringEscapeCharNumGet(const uint8_t* input, int64_t strlen, bool htmlSafe);

int64_t CJ_JSON_WriteBufferAppendUint(uint8_t* buffer, const uint64_t num);

// Optimized: Parse Float64 directly from byte array without creating temporary string
double CJ_JSON_ParseFloat64(const uint8_t* data, int64_t start, int64_t end);
int64_t CJ_JSON_ScanStringStop(const uint8_t* data, int64_t from, int64_t size);

#endif

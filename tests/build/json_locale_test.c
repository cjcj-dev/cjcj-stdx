#define _GNU_SOURCE
#include <assert.h>
#include <locale.h>
#include <math.h>
#include <pthread.h>
#include <stdarg.h>
#include <stdio.h>
#include <string.h>
#include "json_string_escape.h"

extern int64_t CJ_JSON_FloatPrint(double num, uint8_t* dest, int64_t destSize);

extern locale_t __real_newlocale(int mask, const char* name, locale_t base);
static int failLocale = 1;

locale_t __wrap_newlocale(int mask, const char* name, locale_t base)
{
    return failLocale ? NULL : __real_newlocale(mask, name, base);
}

static void* useComma(void* unused)
{
    (void)unused;
    assert(setlocale(LC_NUMERIC, "de_DE.UTF-8") != NULL);
    return NULL;
}

// Complete the global locale change after the radix probe, before its caller can convert.
int __wrap_snprintf(char* buf, size_t size, const char* format, ...)
{
    va_list args;
    va_start(args, format);
    int len = vsnprintf(buf, size, format, args);
    va_end(args);
    if (strcmp(format, "%.1f") == 0) {
        pthread_t worker;
        assert(pthread_create(&worker, NULL, useComma, NULL) == 0);
        assert(pthread_join(worker, NULL) == 0);
    }
    return len;
}

int main(void)
{
    // Verify the interleaving even when production code never probes the radix.
    char probe[4];
    assert(setlocale(LC_NUMERIC, "C") != NULL);
    assert(snprintf(probe, sizeof(probe), "%.1f", 1.0) == 3);
    assert(strcmp(probe, "1.0") == 0);
    assert(strcmp(localeconv()->decimal_point, ",") == 0);

    uint8_t dom[32] = "####";
    uint8_t stream[32] = "####";
    assert(setlocale(LC_NUMERIC, "C") != NULL);
    int64_t written = CJ_JSON_WriteBufferAppendFloat(dom, sizeof(dom), 1.25);
    assert(setlocale(LC_NUMERIC, "C") != NULL);
    int64_t printed = CJ_JSON_FloatPrint(1.25, stream, sizeof(stream));
    assert(setlocale(LC_NUMERIC, "C") != NULL);
    double comma = CJ_JSON_ParseFloat64((const uint8_t*)"1,25", 0, 4);
    fprintf(stderr, "newlocale failure: DOM=%.4s stream=%.4s comma=%s\n", dom, stream,
        isinf(comma) ? "rejected" : "accepted");
    assert(written == -1 && memcmp(dom, "####", 4) == 0);
    assert(printed == -1 && memcmp(stream, "####", 4) == 0);
    assert(isinf(comma));
    assert(setlocale(LC_NUMERIC, "de_DE.UTF-8") != NULL);
    assert(isinf(CJ_JSON_ParseFloat64((const uint8_t*)"1.25", 0, 4)));

    // A failed initialization must not prevent a later successful conversion.
    failLocale = 0;
    uint8_t buf[32];
    assert(CJ_JSON_WriteBufferAppendFloat(buf, sizeof(buf), 1.25) == 4);
    assert(memcmp(buf, "1.25", 4) == 0);
    assert(CJ_JSON_FloatPrint(1.0000000000000002, buf, sizeof(buf)) == 18);
    assert(memcmp(buf, "1.0000000000000002", 18) == 0);
    assert(CJ_JSON_ParseFloat64(buf, 0, 18) == 1.0000000000000002);
    assert(isinf(CJ_JSON_ParseFloat64((const uint8_t*)"1,25", 0, 4)));
    assert(strcmp(localeconv()->decimal_point, ",") == 0);
}

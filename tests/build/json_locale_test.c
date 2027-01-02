#define _GNU_SOURCE
#include <assert.h>
#include <locale.h>
#include <math.h>
#include <string.h>
#include "json_string_escape.h"

extern int64_t CJ_JSON_FloatPrint(double num, uint8_t* dest, int64_t destSize);

locale_t __wrap_newlocale(int mask, const char* name, locale_t base)
{
    (void)mask;
    (void)name;
    (void)base;
    return NULL;
}

int main(void)
{
    assert(setlocale(LC_NUMERIC, "de_DE.UTF-8") != NULL);
    assert(strcmp(localeconv()->decimal_point, ",") == 0);
    uint8_t buf[32];
    assert(CJ_JSON_WriteBufferAppendFloat(buf, sizeof(buf), 1.25) == 4);
    assert(memcmp(buf, "1.25", 4) == 0);
    assert(CJ_JSON_FloatPrint(1.0000000000000002, buf, sizeof(buf)) == 18);
    assert(memcmp(buf, "1.0000000000000002", 18) == 0);
    assert(CJ_JSON_ParseFloat64(buf, 0, 18) == 1.0000000000000002);
    assert(isinf(CJ_JSON_ParseFloat64((const uint8_t*)"1,25", 0, 4)));
    assert(strcmp(localeconv()->decimal_point, ",") == 0);
}

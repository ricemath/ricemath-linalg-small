/* Own declarations of the Excel C API that this XLL uses.
 * Source: interface facts of the public Excel C API reference (see PROVENANCE.md).
 * 64-bit Windows only: the layout below is the 64-bit layout. */
#ifndef RICEMATH_XLL_ABI_H
#define RICEMATH_XLL_ABI_H
#include <stddef.h>
#include <stdint.h>

#ifndef _WIN64
#error "xll_abi.h describes the 64-bit Windows layout only"
#endif

typedef wchar_t XCHAR;

typedef struct xloper12 XLOPER12;

/* The union holds the largest member (a 20-byte sheet reference after a 2-byte count,
 * aligned to 8 by the pointer members): 24 bytes. */
typedef struct {
    XLOPER12 *lparray;
    int32_t rows;
    int32_t columns;
} XLARRAY12;

struct xloper12 {
    union {
        double num;
        XCHAR *str;
        int32_t xbool;
        int32_t err;
        int32_t w;
        XLARRAY12 array;
        void *align[3]; /* pads the union to 24 bytes, 8-byte aligned */
    } val;
    uint32_t xltype;
};

/* Derivation: val is 24 bytes (3 pointers wide), so xltype is at offset 24.
 * The 4-byte xltype ends at 28; the 8-byte alignment of val pads the total to 32. */
_Static_assert(sizeof(XLOPER12) == 32, "XLOPER12 is 32 bytes on 64-bit Windows");
_Static_assert(offsetof(XLOPER12, xltype) == 24, "xltype is at offset 24");
_Static_assert(sizeof(((XLOPER12 *)0)->val) == 24, "the value union is 24 bytes");
_Static_assert(sizeof(XCHAR) == 2, "XCHAR is a 16-bit unit");

enum {
    xltypeNum = 0x0001,
    xltypeStr = 0x0002,
    xltypeBool = 0x0004,
    xltypeRef = 0x0008,
    xltypeErr = 0x0010,
    xltypeMulti = 0x0040,
    xltypeMissing = 0x0080,
    xltypeNil = 0x0100,
    xltypeSRef = 0x0400,
    xltypeInt = 0x0800,
    xlbitXLFree = 0x1000,
    xlbitDLLFree = 0x4000
};

enum {
    xlerrNull = 0,
    xlerrDiv0 = 7,
    xlerrValue = 15,
    xlerrRef = 23,
    xlerrName = 29,
    xlerrNum = 36,
    xlerrNA = 42
};

enum {
    xlretSuccess = 0,
    xlretAbort = 1,
    xlretInvXlfn = 2,
    xlretInvCount = 4,
    xlretInvXloper = 8,
    xlretStackOvfl = 16,
    xlretFailed = 32,
    xlretUncalced = 64
};

/* Function numbers. The special ones carry the bit xlSpecial (0x4000). */
enum {
    xlSpecial = 0x4000,
    xlfRegister = 149,
    xlFree = xlSpecial, /* function number 0 with the special bit */
    xlCoerce = 0x4000 | 2,
    xlGetName = 0x4000 | 9
};

/* Entry point that the Excel host exports (MdCallBack12): the Excel12v function. */
typedef int(__stdcall *Excel12vProc)(int xlfn, int count, XLOPER12 **opers, XLOPER12 *result);

#endif

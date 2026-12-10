// A quote-form `#include` path is taken verbatim, so a backslash in it is a path separator
// rather than the start of a string escape. Each separator in the path below would be a
// malformed escape in a string literal: `\u` and `\U` without their hex digits, and `\x`
// without any digit.

//TEST:INTERPRET(filecheck=CHECK):

#include "include-backslash-path\utility\Unicode\xyz.slang.h"

void main()
{
    // CHECK: 42
    printf("%d\n", includedThroughBackslashPath());
}

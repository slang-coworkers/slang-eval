//TEST:INTERPRET(filecheck=CHECK):

// A quoted module path is a file path taken verbatim, like a quote-form #include path,
// so each backslash below is a path separator. In a string literal, the `\u`, `\U` and `\x`
// they start would be malformed escapes.

module backslash_path;

import "utility\Unicode\xyz-imported";
import R"(utility\Unicode\xyz-raw)";
__include "utility\Unicode\xyz-included";

void main()
{
    // CHECK: 1 2 3
    printf("%d %d %d\n", fromImported(), fromRaw(), fromIncluded());
}

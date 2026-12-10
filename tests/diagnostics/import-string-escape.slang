// The module path of an `import` declaration is an ordinary string literal, so its
// escapes are decoded and checked, unlike the verbatim path of a quote-form #include.
// The backslash below starts a '\u' escape that lacks its 4 hex digits.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

import "modules\utility";
//CHECK: \u must be followed by 4 hex digits

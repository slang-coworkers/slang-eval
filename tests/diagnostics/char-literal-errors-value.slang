// Diagnostic test for character literals whose escape sequence is malformed or
// out of range.
//
// These cases are checked in their own file because they are diagnosed during
// parsing (by getCharLiteralValue), not during lexing. Those diagnostics are
// suppressed once the file already contains lexer-phase errors, so they must
// be the only errors present to be observed. The lexer-phase character
// literal errors live in char-literal-errors.slang.
//
// See docs/language-reference/expressions-literal.md for the literal format.
//
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

void main()
{
    // A '\x' escape value must fit in 32 bits; this one has nine hex digits
    // and overflows, so it is rejected as an invalid escape.
    uint a = '\x100000000';
    //CHECK: invalid string escape: '\x100000000'

    // A '\u' escape requires exactly 4 hex digits.
    uint b = '\u12';
    //CHECK: \u must be followed by 4 hex digits

    // A '\U' escape requires exactly 8 hex digits.
    uint c = '\U1234';
    //CHECK: \U must be followed by 8 hex digits

    // A '\x' escape requires at least one hex digit.
    uint d = '\x';
    //CHECK: invalid string escape: '\x'

    // The braced forms require at least one hex digit between the braces.
    uint e = '\x{}';
    //CHECK: invalid string escape: '\x{}'

    uint f = '\u{}';
    //CHECK: invalid string escape: '\u{}'

    // A braced escape must be terminated with a closing brace.
    uint g = '\u{12';
    //CHECK: invalid string escape: '\u{12'
}

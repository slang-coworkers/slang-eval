// Diagnostic test for string-literal escapes whose hex digits or braces are
// malformed.
//
// These escapes are diagnosed when the literal's value is decoded (by
// getStringLiteralTokenValue), not when it is lexed, so a quoted token whose
// value is never decoded, such as a quote-form #include path, does not report
// them. They mirror the escape cases in char-literal-errors-value.slang. An
// unknown escape or an out-of-range escape value is in
// string-literal-errors-value.slang.
//
// See docs/language-reference/expressions-literal.md for the literal format.
//
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

void main()
{
    // A '\u' escape requires exactly 4 hex digits.
    String a = "\u12";
    //CHECK: \u must be followed by 4 hex digits

    // A '\U' escape requires exactly 8 hex digits.
    String b = "\U1234";
    //CHECK: \U must be followed by 8 hex digits

    // A '\x' escape requires at least one hex digit.
    String c = "\x";
    //CHECK: invalid string escape: '\x'

    // The braced forms require at least one hex digit between the braces.
    String d = "\x{}";
    //CHECK: invalid string escape: '\x{}'

    String e = "\u{}";
    //CHECK: invalid string escape: '\u{}'

    // A braced escape must be terminated with a closing brace.
    String f = "\u{12";
    //CHECK: invalid string escape: '\u{12'
}

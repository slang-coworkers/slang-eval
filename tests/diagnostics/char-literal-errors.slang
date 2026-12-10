// Diagnostic test for character literals that are rejected during lexing.
//
// Each line below contains a single bad character literal and asserts the
// exact diagnostic the lexer produces for it. A malformed escape sequence is
// diagnosed later, when the literal's value is decoded; those cases live in
// char-literal-errors-value.slang. See
// docs/language-reference/expressions-literal.md for the literal format.
//
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

void main()
{
    // An empty character literal has no character value.
    uint a = '';
    //CHECK: illegal character literal

    // A character literal must hold exactly one character.
    uint b = 'ab';
    //CHECK: illegal character literal

    // '\q' is not a known escape, so '\' and 'q' are lexed as two separate
    // characters, which is too many for a character literal.
    uint c = '\q';
    //CHECK: illegal character literal

    // An unbraced '\u' escape reads exactly 4 hex digits and an octal escape at
    // most 3 digits, so the digit that follows is a second character.
    uint d = '\u12345';
    //CHECK: illegal character literal

    uint e = '\1234';
    //CHECK: illegal character literal
}

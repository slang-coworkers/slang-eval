//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):
// A `throw` statement requires a terminating semicolon, like every other
// simple statement. The parser used to accept `throw <expr>` without one.

enum MyError
{
    Negative = 0x10
};

// The missing `;` after the thrown expression must be diagnosed.
void f(int n) throws MyError
{
    if (n < 0) throw MyError.Negative
}
//CHECK: unexpected token
//CHECK: unexpected '}', expected ';'

// A well-formed `throw` statement still parses.
void g(int n) throws MyError
{
    if (n < 0) throw MyError.Negative;
}

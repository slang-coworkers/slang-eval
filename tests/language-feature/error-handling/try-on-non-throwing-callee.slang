//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

// A 'try' clause must apply to a call whose callee can actually throw.
// Constructors and subscript accessors cannot be declared 'throws', so a
// 'try' on their calls is never valid, and is diagnosed the same way as a
// 'try' on an ordinary non-throwing function.

enum MyError
{
    Failed
}

// The baseline case: a non-throwing free function.
int nonThrowingFunc()
{
    return 1;
}

int tryNonThrowingFunc() throws MyError
{
    return try nonThrowingFunc();
//CHECK:   ^^^ callee in 'try' does not throw
//CHECK:   ^^^ 'nonThrowingFunc' called from a 'try' clause does not throw an error, make sure the callee is marked as 'throws'
}

// A constructor cannot be declared 'throws'.
struct NonThrowingCtor
{
    int x;
    __init() { x = 1; }
}

int tryNonThrowingCtor() throws MyError
{
    NonThrowingCtor s = try NonThrowingCtor();
//CHECK:                ^^^ callee in 'try' does not throw
//CHECK:                ^^^ 'NonThrowingCtor.init' called from a 'try' clause does not throw an error, make sure the callee is marked as 'throws'
    return s.x;
}

// A subscript cannot be declared 'throws' either.
struct NonThrowingSubscript
{
    __subscript(int i) -> int
    {
        get { return i; }
    }
}

int tryNonThrowingSubscript() throws MyError
{
    NonThrowingSubscript s;
    return try s[0];
//CHECK:   ^^^ callee in 'try' does not throw
//CHECK:   ^^^ 'operator[]' called from a 'try' clause does not throw an error, make sure the callee is marked as 'throws'
}

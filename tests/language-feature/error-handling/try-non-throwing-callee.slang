//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

// A `try` clause requires a callee that throws. Constructors and subscript accessors cannot be
// declared `throws`, so `try` on a call to either of them is rejected with the same diagnostic as
// `try` on an ordinary function that does not throw. The same holds for a call through a value of
// a function type that does not throw.

enum MyError
{
    Failed
}

struct S
{
    int x;

    __init() { x = 1; }

    __init(int v) { x = v; }

    __subscript(int i)->int
    {
        get { return x + i; }
    }
}

int notThrowing() { return 1; }

int tryFunction() throws MyError
{
    return try notThrowing();
//CHECK:   ^^^ error E30091
//CHECK:   ^^^ 'notThrowing' called from a 'try' clause does not throw an error
}

int tryDefaultConstructor() throws MyError
{
    S s = try S();
//CHECK:  ^^^ error E30091
//CHECK:  ^^^ 'S.init' called from a 'try' clause does not throw an error
    return s.x;
}

int tryConstructorWithArgs() throws MyError
{
    S s = try S(2);
//CHECK:  ^^^ error E30091
//CHECK:  ^^^ 'S.init' called from a 'try' clause does not throw an error
    return s.x;
}

int trySubscript() throws MyError
{
    S s = S();
    return try s[0];
//CHECK:   ^^^ error E30091
//CHECK:   ^^^ 'operator[]' called from a 'try' clause does not throw an error
}

int tryFunctionValue(functype(int)->int f) throws MyError
{
    return try f(1);
//CHECK:   ^^^ error E30091
//CHECK:   ^^^ 'f' called from a 'try' clause does not throw an error
}

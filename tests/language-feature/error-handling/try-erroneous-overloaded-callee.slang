//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

// A call from a static method to an overloaded instance method is diagnosed once, at the callee
// that cannot be referenced there. The call itself is then erroneous, so neither a `try` applied to
// it nor a member access on its result reports a further error, even for a member such as `y` that
// the result type `R` does not have.

enum MyError
{
    Failed
}

struct R
{
    int x;
}

struct S
{
    int m(int x) throws MyError { return x; }
    int m(float x) throws MyError { return 0; }

    R r(int x)
    {
        R result;
        result.x = x;
        return result;
    }
    R r(float x)
    {
        R result;
        result.x = 0;
        return result;
    }

    R rg<T>(T x)
    {
        R result;
        result.x = 0;
        return result;
    }
    R rg(float x, int y)
    {
        R result;
        result.x = y;
        return result;
    }

    static int tryUnqualified() throws MyError
    {
        return try m(1);
//CHECK:           ^ error E30100
//CHECK:           ^ type 'S' cannot be used to refer to non-static member 'm'
    }

    static int tryThis() throws MyError
    {
        return try this.m(1);
//CHECK:                ^ error E30120
//CHECK:                ^ static function cannot refer to non-static member `m` via `this`
    }

    static int tryTypeQualified() throws MyError
    {
        return try S.m(1);
//CHECK:             ^ error E30100
//CHECK:             ^ type 'S' cannot be used to refer to non-static member 'm'
    }

    static int memberOfResult()
    {
        return r(1).y;
//CHECK:       ^ error E30100
//CHECK:       ^ type 'S' cannot be used to refer to non-static member 'r'
    }

    static int memberOfGenericResult()
    {
        return rg<int>(1).y;
//CHECK:       ^^ error E30100
//CHECK:       ^^ type 'S' cannot be used to refer to non-static member 'rg'
    }
}

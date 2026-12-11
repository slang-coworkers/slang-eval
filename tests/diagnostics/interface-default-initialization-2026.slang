// Slang 2026 treats interface types as non-C-style, so a struct with an interface-typed field is
// initialized through its member-wise constructor, which takes the field as a required argument.
// Each way of asking for a default interface value is an error in this language version too.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -std 2026

interface IFoo
{
    int get();
}

struct Impl : IFoo
{
    int v;
    int get() { return v; }
}

// The member-wise constructor reuses a field's initial-value expression as the default value of
// its parameter, so the error is reported once for the field and once for the parameter.
struct WithFieldInit
{
    IFoo foo = {};
//CHECK:       ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:       ^ an interface-typed value has no default value
//CHECK:       ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:       ^ an interface-typed value has no default value
}

struct Aggregate
/*CHECK:
       ^ candidate: Aggregate.init(int, IFoo)
*/
{
    int x;
    IFoo foo;
}

struct DefaultInitializable : IDefaultInitializable
{
    int x;
    IFoo foo;
//CHECK: ^^^ cannot default-initialize field 'foo' of interface type 'IFoo'
//CHECK: ^^^ an interface-typed value has no default value
}

int test()
{
    IFoo a = {};
//CHECK:     ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:     ^ an interface-typed value has no default value

    // The member-wise constructor takes the interface-typed field as a required argument, and
    // the initializer list then reports which field has no default value.
    Aggregate b = {};
//CHECK:          ^ not enough arguments to call (got 0, expected 2)
//CHECK:          ^ not enough arguments to call
//CHECK:          ^ cannot default-initialize field 'foo' of interface type 'IFoo'
//CHECK:          ^ an interface-typed value has no default value

    Aggregate ok = { 1, Impl(2) };
    return ok.foo.get();
}

// An interface-typed value has no default value: its concrete type is known only once the
// value is initialized from a value of a type that conforms to the interface. Every way of
// asking for a default interface value through an initializer list is an error, while
// leaving an interface-typed variable uninitialized, or initializing it from a conforming
// value, stays valid.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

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
{
    int x;
    IFoo foo;
}

struct Outer
{
    int y;
    Aggregate inner;
}

struct WithConcreteFieldInit
{
    int x;
    IFoo foo = Impl(1);
}

struct Box<T>
{
    T v;
}

// A COM interface type is a pointer, whose default value is null.
[COM("6d4b2f3a-1c5e-4a7b-9d8e-0f1a2b3c4d5e")]
interface IComObject
{
    void release();
}

struct WithComField
{
    int x;
    IComObject object;
}

// Conforming to `IDefaultInitializable` without a default constructor of its own asks for a
// default value of every field.
struct DefaultInitializable : IDefaultInitializable
{
    int x;
    IFoo foo;
//CHECK: ^^^ cannot default-initialize field 'foo' of interface type 'IFoo'
//CHECK: ^^^ an interface-typed value has no default value
}

// A static member is not part of the value that the default constructor builds.
struct WithStaticInterface : IDefaultInitializable
{
    static IFoo shared;
    int x;
}

// A default constructor written by the user satisfies the conformance instead.
struct DefaultInitializableWithCtor : IDefaultInitializable
{
    int x;
    IFoo foo;
    __init()
    {
        x = 1;
        foo = Impl(1);
    }
}

extern static const int kCount;

int takeFoo(IFoo foo)
{
    return foo.get();
}

int pick(IFoo foo)
{
    return 1;
}

int pick(int i)
{
    return 2;
}

int test()
{
    IFoo a = {};
//CHECK:     ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:     ^ an interface-typed value has no default value

    Aggregate b = {};
//CHECK:          ^ cannot default-initialize field 'foo' of interface type 'IFoo'
//CHECK:          ^ an interface-typed value has no default value

    Aggregate c = { 1 };
//CHECK:          ^ cannot default-initialize field 'foo' of interface type 'IFoo'
//CHECK:          ^ an interface-typed value has no default value

    Aggregate d = { 1, {} };
//CHECK:               ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:               ^ an interface-typed value has no default value

    Outer e = { 1 };
//CHECK:      ^ cannot default-initialize field 'foo' of interface type 'IFoo'
//CHECK:      ^ an interface-typed value has no default value

    IFoo f[2] = { Impl(1) };
//CHECK:        ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:        ^ an interface-typed value has no default value

    // An array whose size is only known at link time is filled with default values.
    IFoo h[kCount] = {};
//CHECK: ^ warning E31010
//CHECK:             ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:             ^ an interface-typed value has no default value

    int g = takeFoo({});
//CHECK:            ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:            ^ an interface-typed value has no default value

    IFoo i = IFoo();
//CHECK:         ^ cannot default-initialize a value of interface type 'IFoo'
//CHECK:         ^ an interface-typed value has no default value

    Outer j = Outer(1);
//CHECK:           ^ cannot default-initialize field 'foo' of interface type 'IFoo'
//CHECK:           ^ an interface-typed value has no default value

    // The member-wise constructor of `Box<T>` is built before `T` is known to be `IFoo`.
    Box<IFoo> l = {};
//CHECK:          ^ cannot default-initialize field 'v' of interface type 'IFoo'
//CHECK:          ^ an interface-typed value has no default value

    // The inner `Box<IFoo>` is a different type from the outer `Box<Box<IFoo>>`.
    Box<Box<IFoo>> k[2] = {};
//CHECK:                  ^ cannot default-initialize field 'v' of interface type 'IFoo'
//CHECK:                  ^ an interface-typed value has no default value

    // None of the following declarations default-initializes an interface-typed value.
    IFoo ok1;
    ok1 = Impl(2);
    IFoo ok2 = Impl(3);
    IFoo ok3 = { Impl(4) };
    Aggregate ok4 = { 1, Impl(5) };
    WithConcreteFieldInit ok5 = {};
    IFoo ok6[2] = { Impl(6), Impl(7) };
    IComObject ok8 = {};
    WithComField ok9 = {};
    DefaultInitializableWithCtor ok11 = {};

    // Whether `{ ... }` converts to `IFoo` depends on the arguments in the list, so the failed
    // `takeFoo({})` above does not make this call fail.
    int ok10 = takeFoo({ Impl(8) });

    // The `IFoo` overload cannot take a default value, so `{}` selects the `int` overload.
    int ok7 = pick({});

    return ok1.get() + ok2.get() + ok3.get() + ok4.foo.get() + ok5.foo.get() + ok6[1].get() + ok7 + ok10;
}

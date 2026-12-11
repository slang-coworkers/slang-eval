// An empty declaration (a stray `;`) inside an interface body is not an
// interface requirement, so a conforming type must not be asked to provide a
// member for it.

//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type

interface IFoo
{
    property int3 X { get; };
}

struct Foo : IFoo
{
    property int3 X { get { return int3(1, 2, 3); } }
}

interface IEmpty
{
    ;
}

struct Empty : IEmpty {}

interface IBar
{
    ;
    int first();
    ;;
    int second();
    ;
}

struct Bar : IBar
{
    int first() { return 10; }
    int second() { return 20; }
}

interface IBase
{
    int base();
    ;
}

interface IDerived : IBase
{
    ;
    int derived();
}

struct Derived : IDerived
{
    int base() { return 1000; }
    int derived() { return 2000; }
}

interface IGet<T>
{
    ;
    T get();
    ;
}

struct GetInt : IGet<int>
{
    int get() { return 40000; }
}

int sumX<T : IFoo>(T value)
{
    let x = value.X;
    return x.x + x.y + x.z;
}

int useEmpty<T : IEmpty>(T value)
{
    return 100;
}

int useBar<T : IBar>(T value)
{
    return value.first() + value.second();
}

int useDerived<T : IDerived>(T value)
{
    return value.base() + value.derived();
}

int useGet<T : IGet<int>>(T value)
{
    return value.get();
}

//TEST_INPUT:ubuffer(data=[0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    Foo foo;
    Empty empty;
    Bar bar;
    Derived derived;
    GetInt getInt;

    outputBuffer[0] = sumX(foo);
    outputBuffer[1] = useEmpty(empty);
    outputBuffer[2] = useBar(bar);
    outputBuffer[3] = useDerived(derived);
    outputBuffer[4] = useGet(getInt);
}

// CHECK:      type: int32_t
// CHECK-NEXT: {{^}}6{{$}}
// CHECK-NEXT: {{^}}100{{$}}
// CHECK-NEXT: {{^}}30{{$}}
// CHECK-NEXT: {{^}}3000{{$}}
// CHECK-NEXT: {{^}}40000{{$}}

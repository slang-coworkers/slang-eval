//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -output-using-type

// An empty declaration in an interface body introduces no conformance
// requirement, so conforming types compile as if it were not there.
interface IEmpty { ; }
struct Empty : IEmpty {}

// The stray `;` after a property must not hide the property requirement itself.
interface IProperty
{
    property float3 X { get; };
}

struct Property : IProperty
{
    float3 storage;
    property float3 X { get { return storage; } }
}

// Derived interfaces and generic interfaces behave the same way.
interface IDerived : IProperty { ;; }
struct Derived : IDerived
{
    float3 storage;
    property float3 X { get { return storage; } }
}

interface IGeneric<T>
{
    ;
    property T value { get; };
}

struct Generic : IGeneric<int>
{
    int storage;
    property int value { get { return storage; } }
}

float useEmpty<T : IEmpty>(T value)
{
    return 7;
}

float3 readProperty<T : IProperty>(T value)
{
    return value.X;
}

float readGeneric<T : IGeneric<int>>(T value)
{
    return value.value;
}

//TEST_INPUT: set outputBuffer = out ubuffer(data=[0 0 0 0], stride=4)
RWStructuredBuffer<float> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    Empty empty;
    Property p;
    p.storage = float3(11, 12, 13);
    Derived d;
    d.storage = float3(21, 22, 23);
    Generic g;
    g.storage = 31;

    outputBuffer[0] = useEmpty(empty);
    outputBuffer[1] = dot(readProperty(p), float3(1, 1, 1));
    outputBuffer[2] = dot(readProperty(d), float3(1, 1, 1));
    outputBuffer[3] = readGeneric(g);
}

// CHECK: 7.0
// CHECK: 36.0
// CHECK: 66.0
// CHECK: 31.0

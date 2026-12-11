// The supported ways to declare operators keep working next to the rejection of operators
// declared as members (member-operator-declaration.slang): a constrained generic global operator,
// which is the global-function spelling of an operator for `Box<T>` with `T : IAdd`; an operator in
// a namespace, which is not a type, so its operators are not members; and the call operator
// `operator()` declared in a type or an `extension`.

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-output-using-type -cpu

interface IAdd
{
    static This add(This left, This right);
}

extension float : IAdd
{
    static float add(float left, float right) { return left + right; }
}

struct Box<T>
{
    T value;
}

Box<T> operator+<T : IAdd>(Box<T> left, Box<T> right)
{
    return { T.add(left.value, right.value) };
}

namespace shapes
{
struct Size
{
    float width;
}

Size operator*(Size size, float factor)
{
    return { size.width * factor };
}
}

using namespace shapes;

struct Scale
{
    float factor;

    float operator()(float value) { return value * factor; }
}

extension Scale
{
    float operator()(float value, float offset) { return value * factor + offset; }
}

//TEST_INPUT:ubuffer(data=[0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<float> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    Box<float> left = { 1.0f };
    Box<float> right = { 2.0f };
    outputBuffer[0] = (left + right).value;
    // CHECK: 3.0

    shapes::Size size = { 2.0f };
    outputBuffer[1] = (size * 3.0f).width;
    // CHECK-NEXT: 6.0

    Scale scale = { 4.0f };
    outputBuffer[2] = scale(2.0f);
    // CHECK-NEXT: 8.0
    outputBuffer[3] = scale(2.0f, 1.0f);
    // CHECK-NEXT: 9.0
}

// An operator declared as a member of a type or `extension` is a candidate for operator
// expressions on that type. Operator resolution looks up the operator name as a member of the
// operand types, so an operator from a constrained generic extension is found once the operand
// type satisfies the extension's constraint. An instance member operator binds the first operand
// as `this` (`a + b` calls `a.operator+(b)`); a static member operator takes every operand.

//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-output-using-type -cpu
//TEST:COMPARE_COMPUTE(filecheck-buffer=CHECK):-output-using-type -vk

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

extension<T : IAdd> Box<T>
{
    Box<T> operator+(Box<T> other) { return { T.add(value, other.value) }; }

    // A prefix operator on an instance member takes no explicit parameter.
    Box<T> operator~() { return { T.add(value, value) }; }

    [mutating]
    void operator+=(Box<T> other) { value = T.add(value, other.value); }
}

// A static member operator in a constrained generic extension takes both operands, so it is
// found through the type of either operand.
extension<T : IAdd> Box<T>
{
    static Box<T> operator*(int count, Box<T> box)
    {
        Box<T> result = box;
        for (int i = 1; i < count; i++)
            result.value = T.add(result.value, box.value);
        return result;
    }
}

struct Counter
{
    int count;

    Counter operator-(Counter other) { return { count - other.count }; }
    Counter operator-() { return { -count }; }
    static bool operator<(Counter left, Counter right) { return left.count < right.count; }

    // Inside the type, lexical lookup also finds these members, with an implicit `this` or
    // `This` as the receiver; the operands still bind as they do outside the type.
    static Counter difference(Counter left, Counter right) { return left - right; }
    Counter smaller(Counter other) { return (this < other) ? this : other; }
}

// A static operator requirement of an interface is found through a generic operand type.
interface IJoin
{
    static This operator|(This left, This right);
}

struct Mask : IJoin
{
    uint bits;
    static Mask operator|(Mask left, Mask right) { return { left.bits | right.bits }; }
}

T joinAll<T : IJoin>(T a, T b, T c)
{
    return a | b | c;
}

// An instance operator requirement is found through an existential operand.
interface IScale
{
    This operator*(float factor);
    float get();
}

struct Scaled : IScale
{
    float value;
    Scaled operator*(float factor) { return { value * factor }; }
    float get() { return value; }
}

float scaleTwice(IScale x)
{
    return (x * 2.0f).get();
}

// When a free operator function and an operator from an extension, neither of them generic,
// accept the operands equally well, the free function is preferred, as for other overloaded
// functions.
struct Pair
{
    float value;
}

extension Pair
{
    Pair operator+(Pair other) { return { -1.0f }; }
}

Pair operator+(Pair left, Pair right)
{
    return { left.value + right.value };
}

//TEST_INPUT:ubuffer(data=[0 0 0 0 0 0 0 0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<float> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    Box<float> left = { 1.0f };
    Box<float> right = { 2.0f };

    Box<float> sum = left + right;
    outputBuffer[0] = sum.value;
    // CHECK: 3.0

    outputBuffer[1] = (~right).value;
    // CHECK-NEXT: 4.0

    Box<float> accumulated = left;
    accumulated += right;
    accumulated += right;
    outputBuffer[2] = accumulated.value;
    // CHECK-NEXT: 5.0

    outputBuffer[3] = (3 * right).value;
    // CHECK-NEXT: 6.0

    Counter seven = { 7 };
    Counter two = { 2 };
    outputBuffer[4] = (seven - two).count;
    // CHECK-NEXT: 5.0

    outputBuffer[5] = (two < seven) ? 1.0f : 0.0f;
    // CHECK-NEXT: 1.0

    Mask m1 = { 1 };
    Mask m2 = { 2 };
    Mask m4 = { 4 };
    outputBuffer[6] = joinAll(m1, m2, m4).bits;
    // CHECK-NEXT: 7.0

    outputBuffer[7] = Counter.difference(seven, two).count;
    // CHECK-NEXT: 5.0

    outputBuffer[8] = seven.smaller(two).count;
    // CHECK-NEXT: 2.0

    outputBuffer[9] = (-(seven - two)).count;
    // CHECK-NEXT: -5.0

    Scaled three = { 3.0f };
    outputBuffer[10] = scaleTwice(three);
    // CHECK-NEXT: 6.0

    Pair p1 = { 1.0f };
    Pair p2 = { 2.0f };
    outputBuffer[11] = (p1 + p2).value;
    // CHECK-NEXT: 3.0
}

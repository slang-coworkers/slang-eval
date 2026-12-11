// Diagnostics for operator expressions that resolve to member operators.
//
// A member operator from a constrained generic extension applies only to operand types that
// satisfy the extension's constraint. `Box<int>` does not, because `int` does not conform to
// `IAdd`, so `+` on it has no applicable overload. The `Box<float>` case that does resolve is in
// member-operator-lookup.slang.
//
// A `[mutating]` instance member operator binds its first operand as a mutable `this`, so that
// operand must be an l-value. A prefix or postfix member operator is checked for fixity.
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK,non-exhaustive):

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
}

Box<int> addInts(Box<int> a, Box<int> b)
{
    return a + b;
    //CHECK: ^ no overload for '+' applicable to arguments of type (Box<int>, Box<int>)
}

struct Accumulator
{
    int total;

    [mutating]
    void operator+=(int amount) { total += amount; }
}

Accumulator makeAccumulator()
{
    return { 0 };
}

void accumulateIntoTemporary()
{
    makeAccumulator() += 1;
    //CHECK:          ^^ mutating method cannot be called on immutable value
}

// Fixity is checked for instance member operators as for free operator functions: an operator
// declared `__prefix` cannot be used in postfix position, and the reverse.
struct Steps
{
    int count;

    [mutating]
    __prefix Steps operator++()
    {
        count++;
        return this;
    }

    [mutating]
    __postfix Steps operator--()
    {
        count--;
        return this;
    }
}

void useStepsWithWrongFixity()
{
    Steps s = { 0 };
    s++;
    //CHECK: function called as postfix operator was not declared `__postfix`
    --s;
    //CHECK: function called as prefix operator was not declared `__prefix`
}

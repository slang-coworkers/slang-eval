// An operator overload other than the call operator `operator()` is declared as a global
// function; operator expressions find it by lexical lookup of the operator name. An operator
// declared as a member of a type, an `extension` or an interface is rejected where it is declared,
// rather than accepted and then never found by `a + b`. The forms that remain legal are checked by
// member-operator-declaration-allowed.slang.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):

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
    //CHECK:       ^ operator '+' cannot be declared as a member
}

struct Counter
{
    int count;

    Counter operator-(Counter other) { return { count - other.count }; }
    //CHECK:        ^ operator '-' cannot be declared as a member
    static Counter operator*(Counter left, Counter right) { return { left.count * right.count }; }
    //CHECK:               ^ operator '*' cannot be declared as a member
    Counter operator~() { return { ~count }; }
    //CHECK:        ^ operator '~' cannot be declared as a member
    Counter operator/<U>(U divisor) { return this; }
    //CHECK:        ^ operator '/' cannot be declared as a member

    [mutating]
    void operator+=(Counter other) { count += other.count; }
    //CHECK:     ^^ operator '+=' cannot be declared as a member

    Counter operator,(Counter other) { return other; }
    //CHECK:        ^ operator ',' cannot be declared as a member
    Counter operator?:(Counter left, Counter right) { return left; }
    //CHECK:        ^ operator '?:' cannot be declared as a member
}

extension Counter
{
    bool operator==(Counter other) { return count == other.count; }
    //CHECK:     ^^ operator '==' cannot be declared as a member
}

interface IJoin
{
    static This operator|(This left, This right);
    //CHECK:            ^ operator '|' cannot be declared as a member
}

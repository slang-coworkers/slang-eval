// Bracketed attributes of a struct go before the `struct` keyword. Before Slang 2026,
// a list after the keyword is accepted with a deprecation warning.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target hlsl

[raypayload]
struct ModifierPayload
{
    float4 color : read(caller) : write(caller);
};

struct [raypayload] KeywordPayload
/*CHECK:
       ^ deprecated attribute list after 'struct' keyword
       ^ placing bracketed attributes after the 'struct' keyword is deprecated
*/
{
    float4 color : read(caller) : write(caller);
};

[__AttributeUsage(_AttributeTargets.Struct)]
struct MyStructAttribute
{
    int value;
};

[MyStruct(1)]
struct GenericModifierAttribute<T>
{
    T value;
};

struct [MyStruct(2)] GenericKeywordAttribute<T>
/*CHECK:
       ^ deprecated attribute list after 'struct' keyword
       ^ placing bracketed attributes after the 'struct' keyword is deprecated
*/
{
    T value;
};

int localStructs()
{
    [MyStruct(3)] struct ModifierLocal { int x; };

    struct [MyStruct(4)] KeywordLocal { int x; };
/*CHECK:
           ^ deprecated attribute list after 'struct' keyword
           ^ placing bracketed attributes after the 'struct' keyword is deprecated
*/

    ModifierLocal a;
    a.x = 1;
    KeywordLocal b;
    b.x = 2;
    return a.x + b.x;
}

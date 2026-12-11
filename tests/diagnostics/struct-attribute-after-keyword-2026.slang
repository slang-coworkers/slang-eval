// Bracketed attributes of a struct go before the `struct` keyword. In Slang 2026,
// a list after the keyword is an error.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK): -target hlsl -std 2026

[raypayload]
struct ModifierPayload
{
    float4 color : read(caller) : write(caller);
};

struct [raypayload] KeywordPayload
/*CHECK:
       ^ attribute list after 'struct' keyword
       ^ bracketed attributes of a struct must be placed before the 'struct' keyword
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
       ^ attribute list after 'struct' keyword
       ^ bracketed attributes of a struct must be placed before the 'struct' keyword
*/
{
    T value;
};

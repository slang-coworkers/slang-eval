// An enum cannot be both unscoped, through `[UnscopedEnum]`, and scoped,
// through `enum class`. The checker reports the attribute as conflicting with
// the `class` keyword instead of silently making the enum unscoped.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):-std 2025
//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):-std 2026

[UnscopedEnum]
/*CHECK:
 ^^^^^^^^^^^^ error E31202
 ^^^^^^^^^^^^ modifier 'UnscopedEnum' is redundant or conflicting with existing modifier 'class'
*/
enum class TestEnum
{
    Value1,
    Value2,
}

// A generic enum carries its modifiers on the inner declaration, so the
// conflict is reported there as well.
[UnscopedEnum]
/*CHECK:
 ^^^^^^^^^^^^ error E31202
 ^^^^^^^^^^^^ modifier 'UnscopedEnum' is redundant or conflicting with existing modifier 'class'
*/
enum class GenericEnum<T>
{
}

struct GenericContainer<T>
{
    [UnscopedEnum]
/*CHECK:
     ^^^^^^^^^^^^ error E31202
     ^^^^^^^^^^^^ modifier 'UnscopedEnum' is redundant or conflicting with existing modifier 'class'
*/
    enum class NestedEnum
    {
        Nested1,
    }
}

// Each form on its own is valid.
[UnscopedEnum]
enum UnscopedOnly
{
    Unscoped1,
}

enum class ScopedOnly
{
    Scoped1,
}

RWStructuredBuffer<int> output;

[numthreads(1, 1, 1)]
void main(uint3 threadId: SV_DispatchThreadID)
{
    output[0] = int(Value1);
    output[1] = int(Unscoped1);
    output[2] = int(ScopedOnly.Scoped1);
}

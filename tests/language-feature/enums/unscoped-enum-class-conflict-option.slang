// With `-unscoped-enum`, the compiler marks every plain `enum` unscoped on its
// own. An explicit `[UnscopedEnum]` on a plain `enum` stays valid under that
// option, an `enum class` stays scoped, and `[UnscopedEnum]` on an `enum class`
// is still reported as conflicting.

//DIAGNOSTIC_TEST:SIMPLE(diag=CHECK):-unscoped-enum

[UnscopedEnum]
/*CHECK:
 ^^^^^^^^^^^^ error E31202
 ^^^^^^^^^^^^ modifier 'UnscopedEnum' is redundant or conflicting with existing modifier 'class'
*/
enum class TestEnum
{
    Value1,
}

[UnscopedEnum]
enum ExplicitUnscoped
{
    Explicit1,
}

enum ImplicitUnscoped
{
    Implicit1,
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
    output[1] = int(Explicit1);
    output[2] = int(Implicit1);
    output[3] = int(ScopedOnly.Scoped1);
}

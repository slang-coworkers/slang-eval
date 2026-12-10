//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -compute -output-using-type -xslang -warnings-as-errors -xslang all
//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -compute -output-using-type -xslang -std -xslang legacy -xslang -DLEGACY_FORMS -xslang -Wno-31200 -xslang -warnings-as-errors -xslang all

// Initializing a four-component vector keeps its values. A complete set of
// components, given as scalars and vectors in any order, builds the vector
// without a diagnostic, and an incomplete list of scalars is zero-filled.
//
// The deprecated forms that combine one scalar with one two-component vector
// still produce their old values before Slang 2026, and `-Wno-31200` silences
// their deprecation warning. Without `LEGACY_FORMS` the same values are built
// from four explicit components, which is the replacement for those forms.

//TEST_INPUT:ubuffer(data=[0 0 0 0 0 0 0 0 0 0 0 0 0 0], stride=4):out,name=outputBuffer
RWStructuredBuffer<int> outputBuffer;

// Packs the components of `v`, each a single digit, into one decimal number.
int digits(int4 v)
{
    return v.x * 1000 + v.y * 100 + v.z * 10 + v.w;
}

[numthreads(1, 1, 1)]
void computeMain()
{
    outputBuffer[0] = digits({ 1 });
    outputBuffer[1] = digits({ 1, 2 });
    outputBuffer[2] = digits({ 1, 2, 3 });
    outputBuffer[3] = digits({ int2(1, 2), int2(3, 4) });
    outputBuffer[4] = digits({ int2(1, 2), 3, 4 });
    outputBuffer[5] = digits({ 1, int2(2, 3), 4 });
    outputBuffer[6] = digits({ 1, 2, int2(3, 4) });
    outputBuffer[7] = digits({ int3(1, 2, 3), 4 });
    outputBuffer[8] = digits({ 1, int3(2, 3, 4) });
    outputBuffer[9] = digits(int4(int2(1, 2), int2(3, 4)));

#ifdef LEGACY_FORMS
    outputBuffer[10] = digits({ 1, int2(2, 3) });
    outputBuffer[11] = digits({ int2(1, 2), 3 });
    outputBuffer[12] = digits(int4(1, int2(2, 3)));
    outputBuffer[13] = digits(int4(int2(1, 2), 3));
#else
    outputBuffer[10] = digits({ 1, 1, int2(2, 3) });
    outputBuffer[11] = digits({ int2(1, 2), 3, 3 });
    outputBuffer[12] = digits(int4(1, 1, int2(2, 3)));
    outputBuffer[13] = digits(int4(int2(1, 2), 3, 3));
#endif
}

// CHECK: 1111
// CHECK-NEXT: 1200
// CHECK-NEXT: 1230
// CHECK-NEXT: 1234
// CHECK-NEXT: 1234
// CHECK-NEXT: 1234
// CHECK-NEXT: 1234
// CHECK-NEXT: 1234
// CHECK-NEXT: 1234
// CHECK-NEXT: 1234
// CHECK-NEXT: 1123
// CHECK-NEXT: 1233
// CHECK-NEXT: 1123
// CHECK-NEXT: 1233

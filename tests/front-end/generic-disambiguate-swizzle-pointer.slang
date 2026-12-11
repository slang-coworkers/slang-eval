//TEST:SIMPLE(filecheck=CHECK): -target spirv -entry computeMain -stage compute

// A swizzle through `->` followed by `<` is a less-than comparison. The parser
// checks `pv->x` to decide whether the `<` opens generic arguments; the
// expression it keeps is the checked swizzle, so the dereference is not
// checked a second time against the already-dereferenced value.

// CHECK: OpEntryPoint

interface IPointerSource
{
    float2* getPointer();
}

struct PointerSource : IPointerSource
{
    float2* p;
    float2* getPointer() { return p; }
}

IPointerSource makeSource(float2* p)
{
    PointerSource source;
    source.p = p;
    return source;
}

uniform float2* pv;
RWStructuredBuffer<float> outputBuffer;

[numthreads(1, 1, 1)]
void computeMain()
{
    float a = outputBuffer[0];
    outputBuffer[1] = pv->x < a ? 1.0 : 0.0;
    outputBuffer[2] = (pv->y < a || pv->y > (a)) ? 1.0 : 0.0;

    // Checking copies the interface-typed call result into a temporary before
    // the dereference, so the checked base is wrapped in a binding.
    outputBuffer[3] = makeSource(pv).getPointer()->x < a ? 1.0 : 0.0;
    outputBuffer[4] =
        (makeSource(pv).getPointer()->y < a || makeSource(pv).getPointer()->y > (a)) ? 1.0 : 0.0;
}

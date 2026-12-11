// `precise` on an entry-point output must reach the arithmetic that computes it even
// when the qualifier is on the output declaration rather than on a local: an `out`
// parameter, a field of the returned struct, or an `out` parameter of struct type.
// Entry-point legalization replaces each of those with a global varying, so the
// global must carry the qualifier and the SPIR-V emitter must seed its `NoContraction`
// walk from it.

//TEST:SIMPLE(filecheck=OUTPARAM): -target spirv-asm -entry outParam -stage vertex
//TEST:SIMPLE(filecheck=POSONLY): -target spirv-asm -entry posOnlyField -stage vertex
//TEST:SIMPLE(filecheck=FIELD): -target spirv-asm -entry structField -stage vertex
//TEST:SIMPLE(filecheck=WHOLE): -target spirv-asm -entry wholeStruct -stage vertex
//TEST:SIMPLE(filecheck=GLSL): -target glsl -entry structField -stage vertex
//TEST:SIMPLE(filecheck=CLIP): -target spirv-asm -entry clipDistance -stage vertex
//TEST:SIMPLE(filecheck=GLOBAL): -target spirv-asm -entry staticGlobal -stage compute

struct VSIn
{
    float3 pos : POSITION;
    float3 scale : SCALE;
    float3 offset : OFFSET;
    float4 a : COLOR0;
    float4 b : COLOR1;
    float4 c : COLOR2;
};

// Only `outPos` is precise: its multiply and add are decorated, while the multiply
// and add that compute the separate `color` output (from disjoint inputs, so nothing
// is shared) keep fast math.
void outParam(VSIn input, out precise float4 outPos: SV_Position, out float4 color: COLOR)
{
    float3 p = input.pos * input.scale + input.offset;
    outPos = float4(p, 1.0);
    color = input.a * input.b + input.c;
}

// OUTPARAM-COUNT-2: OpDecorate %{{[A-Za-z0-9_]+}} NoContraction
// OUTPARAM-NOT: OpDecorate %{{.*}} NoContraction

struct PosOnlyOut
{
    precise float4 pos : SV_Position;
};

// The returned struct's only field is precise, so exactly its multiply and add are
// decorated.
PosOnlyOut posOnlyField(VSIn input)
{
    PosOnlyOut o;
    float3 p = input.pos * input.scale + input.offset;
    o.pos = float4(p, 1.0);
    return o;
}

// POSONLY-COUNT-2: OpDecorate %{{[A-Za-z0-9_]+}} NoContraction
// POSONLY-NOT: OpDecorate %{{.*}} NoContraction

struct VSOut
{
    precise float4 pos : SV_Position;
    float4 color : COLOR;
    precise float3 normal : NORMAL;
};

// Both precise fields, a built-in and a user-defined varying, have their multiply and
// add/sub decorated. The fields are written through a struct local, which the walk
// treats as a whole, so `color` may be decorated as well; that over-approximation only
// forgoes fast math and is not checked here.
VSOut structField(VSIn input)
{
    VSOut o;
    float3 p = input.pos * input.scale + input.offset;
    o.pos = float4(p, 1.0);
    o.color = input.a * input.b + input.c;
    o.normal = input.scale * input.offset - input.pos;
    return o;
}

// FIELD: OpFMul %v3float {{.*}}; NoContraction
// FIELD: OpFAdd %v3float {{.*}}; NoContraction
// FIELD: OpFMul %v3float {{.*}}; NoContraction
// FIELD: OpFSub %v3float {{.*}}; NoContraction

// The GLSL varying that the precise user-defined field becomes keeps the qualifier.
// GLSL: precise layout(location = {{[0-9]+}})
// GLSL-NEXT: out vec3

struct PlainOut
{
    float4 pos : SV_Position;
    float3 normal : NORMAL;
};

// `precise` on a struct-typed output applies to every field.
void wholeStruct(VSIn input, out precise PlainOut o)
{
    float3 p = input.pos * input.scale + input.offset;
    o.pos = float4(p, 1.0);
    o.normal = input.scale * input.offset - input.pos;
}

// WHOLE-COUNT-4: OpDecorate %{{[A-Za-z0-9_]+}} NoContraction
// WHOLE-NOT: OpDecorate %{{.*}} NoContraction

// `SV_ClipDistance0` and `SV_ClipDistance1` share one `ClipDistance` array global, which
// legalization creates for the first of them; the `precise` on the second must still
// reach the array. Only `clip1` is computed by arithmetic, and the position is not precise.
void clipDistance(
    VSIn input,
    out float4 pos: SV_Position,
    out float clip0: SV_ClipDistance0,
    out precise float clip1: SV_ClipDistance1)
{
    pos = input.a * input.b + input.c;
    clip0 = input.pos.x;
    clip1 = input.scale.y * input.offset.y + input.pos.y;
}

// CLIP-COUNT-2: OpDecorate %{{[A-Za-z0-9_]+}} NoContraction
// CLIP-NOT: OpDecorate %{{.*}} NoContraction

StructuredBuffer<float> inputBuffer;
RWStructuredBuffer<float> outputBuffer;

static precise float preciseGlobal;

// A `precise` static global that survives to emit (written and read in separate,
// non-inlined functions) also seeds the walk: the values stored into it are precise,
// while the multiply that computes `outputBuffer` from other inputs is not.
[noinline]
void writePreciseGlobal()
{
    preciseGlobal = inputBuffer[0] * inputBuffer[1] + inputBuffer[2];
}

[noinline]
float readPreciseGlobal()
{
    return preciseGlobal;
}

[numthreads(1, 1, 1)]
void staticGlobal(uint3 tid: SV_DispatchThreadID)
{
    writePreciseGlobal();
    outputBuffer[tid.x] = readPreciseGlobal() * inputBuffer[3];
}

// GLOBAL-COUNT-2: OpDecorate %{{[A-Za-z0-9_]+}} NoContraction
// GLOBAL-NOT: OpDecorate %{{.*}} NoContraction

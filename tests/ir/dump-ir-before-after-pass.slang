// The IR dump documentation (CLAUDE.md, extras/split-ir-dump.md) uses `lowerGenerics` as its
// example pass for -dump-ir-before and -dump-ir-after. Both options match the name written in a
// `SLANG_PASS(...)` call in slang-emit.cpp and ignore any other name without a diagnostic, so the
// test checks that the documented name still produces both dump sections.

//TEST:SIMPLE(filecheck=CHECK): -target spirv-asm -entry main -stage compute -dump-ir-before lowerGenerics -dump-ir-after lowerGenerics

RWStructuredBuffer<float> buffer;

T pickFirst<T>(T x, T y)
{
    return x;
}

[numthreads(1, 1, 1)]
void main(uint3 tid: SV_DispatchThreadID)
{
    buffer[0] = pickFirst(buffer[1], buffer[2]);
}

// Generic specialization happens inside the pass, so `pickFirst` takes its type parameter before
// the pass and has a concrete signature after it.

// CHECK-LABEL: ### BEFORE lowerGenerics:
// CHECK: func %pickFirst{{[^:]*}}: Func(%T{{[0-9]*}}, %T{{[0-9]*}}, %T{{[0-9]*}})
// CHECK-LABEL: ### AFTER lowerGenerics:
// CHECK: func %pickFirst{{[^:]*}}: Func(Float, Float, Float)

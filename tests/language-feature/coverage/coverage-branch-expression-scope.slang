// Verifies the expression-level branch coverage scope. A scalar `?:` and
// the short-circuiting `&&` and `||` are branch sites with a true and a
// false arm. Forms that do not branch get no counters: a vector `?:` and a
// vector `&&` evaluate every operand, and `-disable-short-circuit` turns
// `&&` and `||` into plain operators. A short-circuit in a global's
// initializer is lowered outside any function body, where no coverage mode
// places counters.

//TEST:SIMPLE(filecheck=CHECK):-target cpp -stage compute -entry computeMain -trace-branch-coverage
//TEST:SIMPLE(filecheck=NOSC):-target cpp -stage compute -entry computeMain -trace-branch-coverage -disable-short-circuit

RWStructuredBuffer<uint> outputBuffer;

static bool gFlag = (outputBuffer[1] != 0u) && (outputBuffer[2] != 0u);

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain(uint3 tid : SV_DispatchThreadID)
{
    uint value = tid.x;
    if ((tid.x != 0u) && (tid.y != 0u))
        value += 1u;
    else
        value += 2u;

    value += (tid.z != 0u) ? 3u : 4u;
    value += ((tid.x == 1u) || (tid.y == 1u)) ? 0u : 5u;

    bool3 lanes = tid != uint3(0u, 0u, 0u);
    uint3 picked = lanes ? uint3(1u, 2u, 3u) : uint3(4u, 5u, 6u);
    bool3 both = lanes && (tid != uint3(1u, 1u, 1u));
    value += picked.x + uint(both.y) + uint(gFlag);
    outputBuffer[0] = value;
}

// Five sites with two arms each: the `if`, the `&&` in its condition, the
// `?:` on the next line, and the `||` plus the `?:` that consumes it on the
// line after that. The count is exact: a counter for any form that does not
// branch, wherever it is emitted, fails the CHECK-NOT.
//CHECK-COUNT-10: _slang_atomic_add_u64{{.*}}_slang_coverage
//CHECK-NOT: _slang_atomic_add_u64{{.*}}_slang_coverage

// Without short-circuiting only the `if` and the two `?:` remain.
//NOSC-COUNT-6: _slang_atomic_add_u64{{.*}}_slang_coverage
//NOSC-NOT: _slang_atomic_add_u64{{.*}}_slang_coverage

//TEST:SIMPLE(filecheck=WGSL): -target wgsl -entry main -stage compute

// WGSL's template-list discovery treats an identifier followed by `<` as the
// start of a template list when a matching `>` or `>=` appears later at the
// same parenthesis depth, even across a `,`, so `f(a < b, a > b)` would parse
// as `f(a<b, a> b)` and the shader module would fail to create. Comparisons
// emitted as call arguments must therefore always be wrapped in parentheses.
// https://www.w3.org/TR/WGSL/#template-lists-sec

RWStructuredBuffer<float> buf;

[noinline] bool2 compare2(float a, float b)
{
    return bool2(a < b, a > b);
}

[noinline] bool3 compare3(float a, float b)
{
    // The `>=` in the last argument closes a pending `<` candidate at the
    // same depth, just like a `>` does.
    return bool3(a < b, b < a, a >= b);
}

[noinline] float pick(bool x, bool y)
{
    return x ? 1.0 : 0.0;
}

[noinline] float usePick(float a, float b)
{
    // Ordinary calls with comparison arguments whose operands are plain
    // identifiers ...
    float r = pick(a < b, a > b);
    // ... and whose left operand is not an identifier. Those cannot open a
    // template list themselves, but every relational comparison is
    // parenthesized alike.
    float s = pick(buf[0] < b, buf[1] > a);
    return r + s;
}

[shader("compute")]
[numthreads(1, 1, 1)]
void main()
{
    buf[2] = all(compare2(buf[0], buf[1])) ? usePick(buf[0], buf[1]) : 0.0;
    buf[3] = any(compare3(buf[0], buf[1])) ? 1.0 : 0.0;
}

// Every comparison emitted as a call argument must be wrapped in its own
// parentheses, in the order the emitter writes the definitions below.
// WGSL: return vec2<bool>((a_0 < b_0), (a_0 > b_0));
// WGSL-NOT: vec2<bool>(a_0 < b_0
// WGSL: pick_0((a_1 < b_1), (a_1 > b_1))
// WGSL-NOT: pick_0(a_1 < b_1
// WGSL: pick_0((buf_0[i32(0)] < b_1), (buf_0[i32(1)] > a_1))
// WGSL-NOT: pick_0(buf_0[i32(0)] < b_1
// WGSL: return vec3<bool>((a_2 < b_2), (b_2 < a_2), (a_2 >= b_2));
// WGSL-NOT: vec3<bool>(a_2 < b_2

// volatile-memory-qualifier-std-2026.slang

// Tests that GLSL input keeps the `volatile` memory qualifier in every Slang language
// version: it is a GLSL memory qualifier, so the Slang 2026 removal of `volatile` from
// Slang source does not apply to it.

//TEST:SIMPLE(filecheck=CHECK): -stage compute -entry computeMain -allow-glsl -std 2026 -target glsl

//CHECK-NOT: E31209
//CHECK-NOT: E31207
//CHECK: volatile
//CHECK-NOT: E31209
//CHECK-NOT: E31207

layout(std430, binding = 0) volatile buffer MyBlock
{
    int data;
};

layout(local_size_x = 1) in;
void computeMain()
{
    data = 1;
}

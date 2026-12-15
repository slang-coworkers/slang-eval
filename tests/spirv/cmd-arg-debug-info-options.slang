//TEST:SIMPLE(filecheck=CHECK):-target spirv-asm -lang slang -profile glsl_460 -g3 -gdwarf -O0 -minimum-slang-optimization -line-directive-mode glsl

[shader("compute")]
[numthreads(1, 1, 1)]
void main()
{}

//CHECK: OpString "-target spirv
//CHECK: -lang slang
//CHECK: -g3 -gdwarf
//CHECK: -O0
//CHECK: -minimum-slang-optimization
//CHECK: -line-directive-mode glsl
//CHECK: -profile glsl_460
//CHECK: -stage compute -entry main"
//CHECK-NOT: -g2

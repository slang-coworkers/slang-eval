//TEST:SIMPLE(filecheck=CHECK):-target spirv-asm -O0 -g2 -entry computeMain -stage compute
//
// A local alias of a combined texture-sampler type lowers to an OpTypeSampledImage
// value. SPIR-V does not permit a sampled image as a DebugValue operand, so the alias
// keeps its source-level DebugLocalVariable but must not receive a DebugValue binding
// it to the combined value.

[[vk::binding(0)]]
Sampler2D combinedSampler;

[[vk::binding(1)]]
RWStructuredBuffer<float4> results;

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain(uint3 threadId : SV_DispatchThreadID)
{
    Sampler2D combinedAlias = combinedSampler;
    int scalarMarker = 5;

    float4 sampledValue = combinedAlias.SampleLevel(float2(threadId.xy) * 0.01, 0.0);
    results[threadId.x] = sampledValue + float4(float(scalarMarker) * 0.001, 0, 0, 0);
}

// CHECK-DAG: [[COMBINED_ALIAS_STR:%[0-9]+]] = OpString "combinedAlias"
// CHECK-DAG: [[SCALAR_MARKER_STR:%[0-9]+]] = OpString "scalarMarker"

// The combined alias and the scalar control each get a DebugLocalVariable.
// CHECK-DAG: [[COMBINED_ALIAS_VAR:%[A-Za-z_0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugLocalVariable [[COMBINED_ALIAS_STR]] %{{[0-9]+}} %{{[0-9]+}} %uint_{{[0-9]+}} %uint_{{[0-9]+}} %{{[0-9]+}} %uint_0
// CHECK-DAG: [[SCALAR_MARKER_VAR:%[A-Za-z_0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugLocalVariable [[SCALAR_MARKER_STR]] %{{[0-9]+}} %{{[0-9]+}} %uint_{{[0-9]+}} %uint_{{[0-9]+}} %{{[0-9]+}} %uint_0

// The combined alias gets no DebugValue: its value is an OpTypeSampledImage, which
// SPIR-V does not permit as a DebugValue operand. The combined alias is declared before
// the scalar control, so guarding from here through the scalar's DebugValue covers the
// alias's own store position.
// CHECK-NOT: DebugValue [[COMBINED_ALIAS_VAR]]

// The scalar control is bound to its value by a DebugValue.
// CHECK: %{{[A-Za-z_0-9]+}} = OpExtInst %void %{{[0-9]+}} DebugValue [[SCALAR_MARKER_VAR]] %{{[A-Za-z_0-9]+}} %{{[A-Za-z_0-9]+}}

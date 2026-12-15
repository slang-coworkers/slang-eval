//TEST:SIMPLE(filecheck=CHECK):-target spirv-asm -O0 -g2 -entry debugResourceAliases -stage compute
//
// Function-local aliases of opaque resource types must receive source-level debug
// records: each alias gets a DebugLocalVariable bound to the loaded opaque SSA value
// by a DebugValue, without a backing function-scope OpVariable or DebugDeclare.

[[vk::binding(0)]]
Texture2D<float4> inputTexture;

[[vk::binding(1)]]
SamplerState inputSampler;

[[vk::binding(2)]]
RWStructuredBuffer<float4> results;

[shader("compute")]
[numthreads(1, 1, 1)]
void debugResourceAliases(uint3 threadId : SV_DispatchThreadID)
{
    int scalarMarker = 5;
    Texture2D<float4> textureAlias = inputTexture;
    SamplerState samplerAlias = inputSampler;

    float2 uv = (float2(threadId.xy) + 0.5) / 64.0;
    float4 sampledValue = textureAlias.SampleLevel(samplerAlias, uv, 0.0);
    results[threadId.x] =
        sampledValue + float4(float(scalarMarker) * 0.001, 0.0, 0.0, 0.0);
}

// CHECK-DAG: [[SCALAR_MARKER_STR:%[0-9]+]] = OpString "scalarMarker"
// CHECK-DAG: [[TEXTURE_ALIAS_STR:%[0-9]+]] = OpString "textureAlias"
// CHECK-DAG: [[SAMPLER_ALIAS_STR:%[0-9]+]] = OpString "samplerAlias"

// The scalar control keeps its DebugLocalVariable, backing variable and DebugDeclare.
// CHECK-DAG: [[SCALAR_MARKER_VAR:%[A-Za-z_0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugLocalVariable [[SCALAR_MARKER_STR]] %{{[0-9]+}} %{{[0-9]+}} %uint_{{[0-9]+}} %uint_{{[0-9]+}} %{{[0-9]+}} %uint_0

// Each opaque alias gets a DebugLocalVariable of its own resource type.
// CHECK-DAG: [[TEXTURE_ALIAS_VAR:%[A-Za-z_0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugLocalVariable [[TEXTURE_ALIAS_STR]] %{{[0-9]+}} %{{[0-9]+}} %uint_{{[0-9]+}} %uint_{{[0-9]+}} %{{[0-9]+}} %uint_0
// CHECK-DAG: [[SAMPLER_ALIAS_VAR:%[A-Za-z_0-9]+]] = OpExtInst %void %{{[0-9]+}} DebugLocalVariable [[SAMPLER_ALIAS_STR]] %{{[0-9]+}} %{{[0-9]+}} %uint_{{[0-9]+}} %uint_{{[0-9]+}} %{{[0-9]+}} %uint_0

// The scalar control is the only one of the three locals with a backing variable.
// CHECK: DebugDeclare [[SCALAR_MARKER_VAR]]
// An opaque handle has no backing function-scope OpVariable, so the aliases must not
// receive a DebugDeclare.
// CHECK-NOT: DebugDeclare [[TEXTURE_ALIAS_VAR]]
// CHECK-NOT: DebugDeclare [[SAMPLER_ALIAS_VAR]]

// The aliases are bound to the loaded opaque handle values by DebugValue records.
// CHECK: %{{[A-Za-z_0-9]+}} = OpExtInst %void %{{[0-9]+}} DebugValue [[TEXTURE_ALIAS_VAR]] %{{[A-Za-z_0-9]+}} %{{[A-Za-z_0-9]+}}
// CHECK: %{{[A-Za-z_0-9]+}} = OpExtInst %void %{{[0-9]+}} DebugValue [[SAMPLER_ALIAS_VAR]] %{{[A-Za-z_0-9]+}} %{{[A-Za-z_0-9]+}}

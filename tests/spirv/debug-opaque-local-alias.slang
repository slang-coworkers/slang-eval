//TEST:SIMPLE(filecheck=CHECK): -target spirv -O0 -g2
//TEST:SIMPLE(filecheck=NO_BACKING): -target spirv -O0 -g2
//TEST:SIMPLE(filecheck=OPT): -target spirv -O1 -g2

// Test that function-local aliases of opaque handle values (textures and
// samplers) get a DebugLocalVariable and a DebugValue on the loaded handle.
// SPIR-V cannot store these handles in a function-scope variable, so the
// aliases have no backing OpVariable and no DebugDeclare.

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
    let letTextureAlias = inputTexture;

    float2 uv = (float2(threadId.xy) + 0.5) / 64.0;
    float4 sampledValue = textureAlias.SampleLevel(samplerAlias, uv, 0.0);
    sampledValue += letTextureAlias.SampleLevel(samplerAlias, uv, 1.0);
    results[threadId.x] =
        sampledValue + float4(float(scalarMarker) * 0.001, 0.0, 0.0, 0.0);
}

// CHECK-DAG: [[TEX_NAME:%[0-9]+]] = OpString "textureAlias"
// CHECK-DAG: [[SAMPLER_NAME:%[0-9]+]] = OpString "samplerAlias"
// CHECK-DAG: [[LET_TEX_NAME:%[0-9]+]] = OpString "letTextureAlias"
// CHECK-DAG: [[TEX:%[A-Za-z_0-9]+]] = OpExtInst %void {{.*}} DebugLocalVariable [[TEX_NAME]]
// CHECK-DAG: [[SAMPLER:%[A-Za-z_0-9]+]] = OpExtInst %void {{.*}} DebugLocalVariable [[SAMPLER_NAME]]
// CHECK-DAG: [[LET_TEX:%[A-Za-z_0-9]+]] = OpExtInst %void {{.*}} DebugLocalVariable [[LET_TEX_NAME]]

// Each alias's DebugValue refers to the handle loaded from the global resource.
// CHECK: [[TEX_VALUE:%[0-9]+]] = OpLoad %{{[0-9]+}} %inputTexture
// CHECK-NEXT: DebugValue [[TEX]] [[TEX_VALUE]]
// CHECK: [[SAMPLER_VALUE:%[0-9]+]] = OpLoad %{{[0-9]+}} %inputSampler
// CHECK-NEXT: DebugValue [[SAMPLER]] [[SAMPLER_VALUE]]
// CHECK: [[LET_TEX_VALUE:%[0-9]+]] = OpLoad %{{[0-9]+}} %inputTexture
// CHECK-NEXT: DebugValue [[LET_TEX]] [[LET_TEX_VALUE]]

// NO_BACKING-NOT: _dbgvar_textureAlias
// NO_BACKING-NOT: _dbgvar_samplerAlias
// NO_BACKING-NOT: _dbgvar_letTextureAlias
// NO_BACKING-NOT: DebugDeclare %textureAlias
// NO_BACKING-NOT: DebugDeclare %samplerAlias
// NO_BACKING-NOT: DebugDeclare %letTextureAlias
// NO_BACKING: OpFunctionEnd

// The optimizer keeps the debug records for the aliases.
// OPT-DAG: [[OPT_TEX_NAME:%[0-9]+]] = OpString "textureAlias"
// OPT-DAG: [[OPT_SAMPLER_NAME:%[0-9]+]] = OpString "samplerAlias"
// OPT-DAG: [[OPT_TEX:%[A-Za-z_0-9]+]] = OpExtInst %void {{.*}} DebugLocalVariable [[OPT_TEX_NAME]]
// OPT-DAG: [[OPT_SAMPLER:%[A-Za-z_0-9]+]] = OpExtInst %void {{.*}} DebugLocalVariable [[OPT_SAMPLER_NAME]]
// OPT-DAG: DebugValue [[OPT_TEX]] %{{[A-Za-z_0-9]+}}
// OPT-DAG: DebugValue [[OPT_SAMPLER]] %{{[A-Za-z_0-9]+}}

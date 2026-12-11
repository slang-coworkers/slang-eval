//TEST:SIMPLE(filecheck=CHECK): -target spirv -O0 -g2
//TEST:SIMPLE(filecheck=CHECK): -target spirv -O1 -g2
//TEST:SIMPLE(filecheck=CHECK): -target spirv -O0 -g2 -capability spvDescriptorHeapEXT
//TEST:SIMPLE(filecheck=CHECK): -target spirv -O1 -g2 -capability spvDescriptorHeapEXT

// Test debug values for opaque handle aliases loaded from descriptor handles.
// The combined texture-sampler is an OpTypeSampledImage value, which may be
// (descriptor heap) or may become (combined-sampler splitting) an
// OpSampledImage result that SPIR-V lets only image instructions use, so its
// alias gets a DebugLocalVariable but no DebugValue. The texture and sampler
// aliases still get both.

struct Params
{
    DescriptorHandle<Sampler2D> combinedHandle;
    DescriptorHandle<Texture2D<float4>> textureHandle;
    DescriptorHandle<SamplerState> samplerHandle;
};

ConstantBuffer<Params> params;
RWStructuredBuffer<float4> results;

[shader("compute")]
[numthreads(1, 1, 1)]
void main(uint3 threadId : SV_DispatchThreadID)
{
    float2 uv = (float2(threadId.xy) + 0.5) / 64.0;
    Sampler2D combinedAlias = params.combinedHandle;
    Texture2D<float4> textureAlias = params.textureHandle;
    SamplerState samplerAlias = params.samplerHandle;
    results[0] = combinedAlias.SampleLevel(uv, 0.0) + textureAlias.SampleLevel(samplerAlias, uv, 0.0);
}

// CHECK-DAG: [[COMBINED_NAME:%[0-9]+]] = OpString "combinedAlias"
// CHECK-DAG: [[TEX_NAME:%[0-9]+]] = OpString "textureAlias"
// CHECK-DAG: [[SAMPLER_NAME:%[0-9]+]] = OpString "samplerAlias"
// CHECK-DAG: [[COMBINED:%[A-Za-z_0-9]+]] = OpExtInst %void {{.*}} DebugLocalVariable [[COMBINED_NAME]]
// CHECK-DAG: [[TEX:%[A-Za-z_0-9]+]] = OpExtInst %void {{.*}} DebugLocalVariable [[TEX_NAME]]
// CHECK-DAG: [[SAMPLER:%[A-Za-z_0-9]+]] = OpExtInst %void {{.*}} DebugLocalVariable [[SAMPLER_NAME]]

// CHECK-NOT: DebugValue [[COMBINED]]
// CHECK: DebugValue [[TEX]]
// CHECK-NOT: DebugValue [[COMBINED]]
// CHECK: DebugValue [[SAMPLER]]
// CHECK-NOT: DebugValue [[COMBINED]]
// CHECK: OpFunctionEnd

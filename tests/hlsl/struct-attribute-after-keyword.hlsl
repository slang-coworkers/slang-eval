// HLSL places struct attributes after the `struct` keyword, as in the DXR payload
// access qualifier syntax, so HLSL source accepts that placement without a diagnostic.

//DIAGNOSTIC_TEST:SIMPLE(diag=DIAG): -target hlsl -profile lib_6_7 -stage raygeneration -entry rayGenShader
//TEST:SIMPLE(filecheck=CHECK): -target hlsl -profile lib_6_7 -stage raygeneration -entry rayGenShader

// CHECK: struct [raypayload]
// CHECK: float4 color_0 : read(caller) : write(caller);

struct [raypayload] RayPayload
{
    float4 color : read(caller) : write(caller);
};

RWTexture2D<float4> resultTexture;
RaytracingAccelerationStructure sceneBVH;

[shader("raygeneration")]
void rayGenShader()
{
    RayDesc ray;
    ray.Origin = float3(0, 0, 0);
    ray.Direction = float3(0, 0, 1);
    ray.TMin = 0.001;
    ray.TMax = 10000.0;
    RayPayload payload = { float4(0, 0, 0, 0) };
    TraceRay(sceneBVH, RAY_FLAG_NONE, ~0, 0, 0, 0, ray, payload);

    resultTexture[DispatchRaysIndex().xy] = payload.color;
}

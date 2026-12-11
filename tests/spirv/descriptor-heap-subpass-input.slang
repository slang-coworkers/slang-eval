// `ResourceDescriptorHeap[i]` converts to `SubpassInput<T>` / `SubpassInputMS<T>`, and to their
// `.Handle` spelling, the same way it converts to textures and buffers. On SPIR-V with
// `spvDescriptorHeapEXT`, the input attachment is then loaded as an image descriptor from the
// resource heap, with no descriptor set or binding.

//TEST:SIMPLE(filecheck=CHECK): -target spirv -profile spirv_1_6 -stage fragment -entry main -capability spvDescriptorHeapEXT -emit-spirv-directly
//TEST:SIMPLE(filecheck=NOBIND): -target spirv -profile spirv_1_6 -stage fragment -entry main -capability spvDescriptorHeapEXT -emit-spirv-directly
//TEST:SIMPLE(filecheck=MS): -target spirv -profile spirv_1_6 -stage fragment -entry mainMS -capability spvDescriptorHeapEXT -emit-spirv-directly

struct Push
{
    uint inputIndex;
    uint handleIndex;
    uint msInputIndex;
    uint msHandleIndex;
};

[[vk::push_constant]]
ConstantBuffer<Push> push;

[shader("fragment")]
float4 main() : SV_Target0
{
    SubpassInput<float4> input = ResourceDescriptorHeap[push.inputIndex];
    SubpassInput<float4>.Handle handle = ResourceDescriptorHeap[push.handleIndex];
    return input.SubpassLoad() + (*handle).SubpassLoad();
}

[shader("fragment")]
float4 mainMS(uint sampleIndex: SV_SampleIndex) : SV_Target0
{
    SubpassInputMS<float4> input = ResourceDescriptorHeap[push.msInputIndex];
    SubpassInputMS<float4>.Handle handle = ResourceDescriptorHeap[push.msHandleIndex];
    return input.SubpassLoad(sampleIndex) + (*handle).SubpassLoad(sampleIndex);
}

// CHECK-DAG: OpCapability InputAttachment
// CHECK-DAG: OpCapability DescriptorHeapEXT
// CHECK-DAG: OpExtension "SPV_KHR_untyped_pointers"
// CHECK-DAG: OpExtension "SPV_EXT_descriptor_heap"
// CHECK-DAG: OpDecorate %[[HEAP:[A-Za-z0-9_]+]] BuiltIn ResourceHeapEXT
// CHECK-DAG: %[[IMAGE:[A-Za-z0-9_]+]] = OpTypeImage %float SubpassData 2 0 0 2 Unknown
// CHECK-DAG: %[[ARRAY:[A-Za-z0-9_]+]] = OpTypeRuntimeArray %[[IMAGE]]
// CHECK: OpUntypedAccessChainKHR %{{[A-Za-z0-9_]+}} %[[ARRAY]] %[[HEAP]]
// CHECK: OpLoad %[[IMAGE]]
// CHECK: OpImageRead
// CHECK: OpUntypedAccessChainKHR %{{[A-Za-z0-9_]+}} %[[ARRAY]] %[[HEAP]]
// CHECK: OpLoad %[[IMAGE]]
// CHECK: OpImageRead

// NOBIND: OpEntryPoint
// NOBIND-NOT: OpDecorate {{.*}} DescriptorSet
// NOBIND-NOT: OpDecorate {{.*}} Binding

// MS-DAG: OpCapability InputAttachment
// MS-DAG: OpDecorate %[[HEAP:[A-Za-z0-9_]+]] BuiltIn ResourceHeapEXT
// MS-DAG: %[[IMAGE:[A-Za-z0-9_]+]] = OpTypeImage %float SubpassData 2 0 1 2 Unknown
// MS-DAG: %[[ARRAY:[A-Za-z0-9_]+]] = OpTypeRuntimeArray %[[IMAGE]]
// MS: OpUntypedAccessChainKHR %{{[A-Za-z0-9_]+}} %[[ARRAY]] %[[HEAP]]
// MS: OpLoad %[[IMAGE]]
// MS: OpImageRead {{.*}} Sample
// MS: OpUntypedAccessChainKHR %{{[A-Za-z0-9_]+}} %[[ARRAY]] %[[HEAP]]
// MS: OpLoad %[[IMAGE]]
// MS: OpImageRead {{.*}} Sample

// Regression test for shader-slang/slang#12680: a `SubpassInput` / `SubpassInputMS`
// can be recovered from a `ResourceDescriptorHeap` index under `spvDescriptorHeapEXT`,
// like textures and buffers, instead of only through an input-attachment binding.

//TEST:SIMPLE(filecheck=CHECK): -target spirv-asm -entry main -stage fragment -capability spvDescriptorHeapEXT -emit-spirv-directly
//TEST:SIMPLE(filecheck=MS): -target spirv-asm -entry msMain -stage fragment -capability spvDescriptorHeapEXT -emit-spirv-directly
//TEST:SIMPLE(filecheck=HANDLE): -target spirv-asm -entry handleMain -stage fragment -capability spvDescriptorHeapEXT -emit-spirv-directly

//CHECK: OpCapability InputAttachment
//CHECK: OpCapability DescriptorHeapEXT
//CHECK: OpExtension "SPV_KHR_untyped_pointers"
//CHECK: OpExtension "SPV_EXT_descriptor_heap"
//CHECK-NOT: OpDecorate {{.*[Dd]escriptorSet}}
//CHECK-NOT: OpDecorate {{.*}} Binding
//CHECK: OpDecorate %[[HEAP:[0-9a-zA-Z_]+]] BuiltIn ResourceHeapEXT
//CHECK-NOT: OpDecorate {{.*[Dd]escriptorSet}}
//CHECK-NOT: OpDecorate {{.*}} Binding
//CHECK: %[[SUBPASS_IMAGE:[0-9]+]] = OpTypeImage %float SubpassData 2 0 0 2 Unknown
//CHECK: OpUntypedAccessChainKHR {{.*}} %[[HEAP]]
//CHECK: OpLoad %[[SUBPASS_IMAGE]]
//CHECK: OpImageRead %v4float

//MS: OpCapability InputAttachment
//MS: OpCapability DescriptorHeapEXT
//MS-NOT: OpDecorate {{.*[Dd]escriptorSet}}
//MS-NOT: OpDecorate {{.*}} Binding
//MS: %[[SUBPASS_IMAGE:[0-9]+]] = OpTypeImage %float SubpassData 2 0 1 2 Unknown
//MS: OpUntypedAccessChainKHR
//MS: OpLoad %[[SUBPASS_IMAGE]]
//MS: OpImageRead %v4float {{.*}} Sample %int_1

//HANDLE: OpCapability InputAttachment
//HANDLE: OpCapability DescriptorHeapEXT
//HANDLE-NOT: OpDecorate {{.*[Dd]escriptorSet}}
//HANDLE-NOT: OpDecorate {{.*}} Binding
//HANDLE: %[[SUBPASS_IMAGE:[0-9]+]] = OpTypeImage %float SubpassData 2 0 0 2 Unknown
//HANDLE: OpUntypedAccessChainKHR
//HANDLE: OpLoad %[[SUBPASS_IMAGE]]
//HANDLE: OpImageRead %v4float

struct Push
{
    uint inputIndex;
};

[[vk::push_constant]]
ConstantBuffer<Push> push;

[shader("fragment")]
float4 main() : SV_Target0
{
    SubpassInput<float4> input = ResourceDescriptorHeap[push.inputIndex];
    return input.SubpassLoad();
}

[shader("fragment")]
float4 msMain() : SV_Target0
{
    SubpassInputMS<float4> input = ResourceDescriptorHeap[push.inputIndex];
    return input.SubpassLoad(1);
}

[shader("fragment")]
float4 handleMain() : SV_Target0
{
    DescriptorHandle<SubpassInput<float4>> handle =
        DescriptorHandle<SubpassInput<float4>>(uint2(push.inputIndex, 0));
    SubpassInput<float4> input = handle;
    return input.SubpassLoad();
}

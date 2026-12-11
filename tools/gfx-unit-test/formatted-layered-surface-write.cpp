#include "core/slang-basic.h"
#include "gfx-test-util.h"
#include "slang-rhi.h"
#include "slang-rhi/shader-cursor.h"
#include "unit-test/slang-unit-test.h"

#include <string.h>

using namespace rhi;

namespace gfx_test
{
static const uint32_t kWidth = 4;
static const uint32_t kHeight = 2;
static const uint32_t kLayerCount = 3;

// Returns a `kLayerCount`-layer array texture whose texels all start at zero.
static ComPtr<ITexture> createZeroedArrayTexture(
    IDevice* device,
    TextureType type,
    Format format,
    uint32_t texelSize)
{
    TextureDesc desc = {};
    desc.type = type;
    desc.format = format;
    desc.size.width = kWidth;
    desc.size.height = type == TextureType::Texture1DArray ? 1 : kHeight;
    desc.size.depth = 1;
    desc.arrayLength = kLayerCount;
    desc.mipCount = 1;
    desc.memoryType = MemoryType::DeviceLocal;
    desc.usage =
        TextureUsage::UnorderedAccess | TextureUsage::CopySource | TextureUsage::CopyDestination;
    desc.defaultState = ResourceState::UnorderedAccess;

    const Size rowPitch = kWidth * texelSize;
    const Size slicePitch = rowPitch * desc.size.height;
    Slang::List<uint8_t> zeros;
    zeros.setCount(slicePitch);
    memset(zeros.getBuffer(), 0, slicePitch);
    SubresourceData initData[kLayerCount];
    for (auto& data : initData)
        data = {zeros.getBuffer(), rowPitch, slicePitch};

    ComPtr<ITexture> texture;
    GFX_CHECK_CALL_ABORT(device->createTexture(desc, initData, texture.writeRef()));
    return texture;
}

// Reads every layer of `texture` back and checks that texel (`x`, `y`) of layer `layer` holds
// `expected` while every other texel is still zero, so a store that is dropped, lands on the
// wrong layer, or swaps the layer and x coordinates all fail.
static void checkOnlyTexelWritten(
    IDevice* device,
    ITexture* texture,
    uint32_t texelSize,
    uint32_t x,
    uint32_t y,
    uint32_t layer,
    const uint8_t* expected)
{
    for (uint32_t l = 0; l < kLayerCount; l++)
    {
        ComPtr<ISlangBlob> blob;
        SubresourceLayout layout;
        GFX_CHECK_CALL_ABORT(device->readTexture(texture, l, 0, blob.writeRef(), &layout));
        const uint8_t* data = (const uint8_t*)blob->getBufferPointer();
        for (uint32_t row = 0; row < layout.size.height; row++)
        {
            for (uint32_t col = 0; col < layout.size.width; col++)
            {
                const uint8_t* texel = data + row * layout.rowPitch + col * texelSize;
                const bool isTarget = l == layer && row == y && col == x;
                for (uint32_t c = 0; c < texelSize; c++)
                    SLANG_CHECK(texel[c] == (isTarget ? expected[c] : 0));
            }
        }
    }
}

void formattedLayeredSurfaceWriteTestImpl(IDevice* device, UnitTestContext* context)
{
    ComPtr<IShaderProgram> shaderProgram;
    slang::ProgramLayout* slangReflection;
    GFX_CHECK_CALL_ABORT(loadComputeProgram(
        device,
        shaderProgram,
        "formatted-layered-surface-write",
        "computeMain",
        slangReflection));

    ComputePipelineDesc pipelineDesc = {};
    pipelineDesc.program = shaderProgram.get();
    ComPtr<IComputePipeline> pipeline;
    GFX_CHECK_CALL_ABORT(device->createComputePipeline(pipelineDesc, pipeline.writeRef()));

    auto tex1DArray =
        createZeroedArrayTexture(device, TextureType::Texture1DArray, Format::RGBA8Unorm, 4);
    auto tex2DArray =
        createZeroedArrayTexture(device, TextureType::Texture2DArray, Format::RGBA8Unorm, 4);
    auto tex2DArrayRG =
        createZeroedArrayTexture(device, TextureType::Texture2DArray, Format::RG8Unorm, 2);
    auto tex2DArrayR =
        createZeroedArrayTexture(device, TextureType::Texture2DArray, Format::R8Unorm, 1);
    auto tex2DArrayInt =
        createZeroedArrayTexture(device, TextureType::Texture2DArray, Format::RGBA8Sint, 4);

    {
        auto queue = device->getQueue(QueueType::Graphics);
        auto commandEncoder = queue->createCommandEncoder();
        auto passEncoder = commandEncoder->beginComputePass();
        auto rootObject = passEncoder->bindPipeline(pipeline);
        auto cursor = ShaderCursor(rootObject);
        cursor["tex1DArray"].setBinding(Binding(tex1DArray));
        cursor["tex2DArray"].setBinding(Binding(tex2DArray));
        cursor["tex2DArrayRG"].setBinding(Binding(tex2DArrayRG));
        cursor["tex2DArrayR"].setBinding(Binding(tex2DArrayR));
        cursor["tex2DArrayInt"].setBinding(Binding(tex2DArrayInt));
        passEncoder->dispatchCompute(1, 1, 1);
        passEncoder->end();

        queue->submit(commandEncoder->finish());
        queue->waitOnHost();
    }

    // The shader stores multiples of 0.2, which convert to UNORM8 exactly (0.2 * 255 = 51).
    const uint8_t rgba[] = {51, 102, 153, 255};
    const uint8_t rg[] = {102, 153};
    const uint8_t r[] = {51};
    const uint8_t rgbaInt[] = {1, uint8_t(-2), 3, uint8_t(-4)};
    checkOnlyTexelWritten(device, tex1DArray, 4, 3, 0, 1, rgba);
    checkOnlyTexelWritten(device, tex2DArray, 4, 2, 1, 2, rgba);
    checkOnlyTexelWritten(device, tex2DArrayRG, 2, 1, 0, 1, rg);
    checkOnlyTexelWritten(device, tex2DArrayR, 1, 3, 1, 1, r);
    checkOnlyTexelWritten(device, tex2DArrayInt, 4, 0, 1, 2, rgbaInt);
}

SLANG_UNIT_TEST(formattedLayeredSurfaceWriteCUDA)
{
    runTestImpl(formattedLayeredSurfaceWriteTestImpl, unitTestContext, DeviceType::CUDA);
}

SLANG_UNIT_TEST(formattedLayeredSurfaceWriteVulkan)
{
    runTestImpl(formattedLayeredSurfaceWriteTestImpl, unitTestContext, DeviceType::Vulkan);
}
} // namespace gfx_test

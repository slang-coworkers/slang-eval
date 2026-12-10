// unit-test-load-module-lowering-error.cpp

#include "core/slang-memory-file-system.h"
#include "slang-com-ptr.h"
#include "slang.h"
#include "unit-test/slang-unit-test.h"

#include <string.h>

using namespace Slang;

// A module whose IR lowering reports an error fails every time it is loaded. The session caches
// loaded modules by name, so a cached copy of the failed module would let a second load return it
// without the error.
SLANG_UNIT_TEST(loadModuleWithLoweringErrorTwice)
{
    // Only IR lowering detects this missing return, and Slang 202c makes it an error.
    const char* source = R"(
        #language slang 202c

        public int returnsOnSomePaths(int x)
        {
            if (x > 0)
                return 1;
        }
    )";

    ComPtr<ISlangFileSystemExt> fileSystem = ComPtr<ISlangFileSystemExt>(new MemoryFileSystem());
    auto& memoryFileSystem = *static_cast<MemoryFileSystem*>(fileSystem.get());
    SLANG_CHECK_ABORT(
        memoryFileSystem.saveFile("loweringError.slang", source, strlen(source)) == SLANG_OK);

    ComPtr<slang::IGlobalSession> globalSession;
    SLANG_CHECK_ABORT(
        slang_createGlobalSession(SLANG_API_VERSION, globalSession.writeRef()) == SLANG_OK);

    slang::TargetDesc targetDesc = {};
    targetDesc.format = SLANG_HLSL;
    slang::SessionDesc sessionDesc = {};
    sessionDesc.targetCount = 1;
    sessionDesc.targets = &targetDesc;
    sessionDesc.fileSystem = fileSystem;

    ComPtr<slang::ISession> session;
    SLANG_CHECK_ABORT(globalSession->createSession(sessionDesc, session.writeRef()) == SLANG_OK);

    for (int attempt = 0; attempt < 2; ++attempt)
    {
        ComPtr<slang::IBlob> diagnostics;
        ComPtr<slang::IModule> module(session->loadModule("loweringError", diagnostics.writeRef()));
        SLANG_CHECK(module == nullptr);
        SLANG_CHECK(diagnostics != nullptr);
        const char* diagnosticText =
            diagnostics ? (const char*)diagnostics->getBufferPointer() : "";
        SLANG_CHECK(strstr(diagnosticText, "E41009") != nullptr);
    }
}

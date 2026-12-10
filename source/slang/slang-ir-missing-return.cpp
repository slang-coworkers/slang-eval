// ir-missing-return.cpp
#include "slang-ir-missing-return.h"

#include "core/slang-type-text-util.h"
#include "slang-compiler.h"
#include "slang-ir-insts.h"
#include "slang-ir.h"
#include "slang-rich-diagnostics.h"

namespace Slang
{

class DiagnosticSink;
struct IRModule;

// Returns false if compilation target does not allow and errors out(i.e. during downstream
// compilation) on missing returns.
static bool doesTargetAllowMissingReturns(CodeGenTarget target)
{
    if (isKhronosTarget(target) || isWGPUTarget(target))
    {
        return false;
    }

    return true;
}

// Returns true if code written in `languageVersion` must return a value on every reachable path
// of a non-void function, whatever the target.
static bool doesLanguageVersionRequireReturns(SlangLanguageVersion languageVersion)
{
    return languageVersion >= SLANG_LANGUAGE_VERSION_202C;
}

// Calls `diagnose` on every `IRMissingReturn` terminator in `inst` and its descendants.
template<typename F>
static void forEachMissingReturn(IRInst* inst, const F& diagnose)
{
    if (auto code = as<IRGlobalValueWithCode>(inst))
    {
        for (auto block : code->getBlocks())
        {
            if (auto missingReturn = as<IRMissingReturn>(block->getTerminator()))
            {
                diagnose(missingReturn);
            }
        }
    }

    for (auto childInst : inst->getDecorationsAndChildren())
    {
        forEachMissingReturn(childInst, diagnose);
    }
}

void checkForMissingReturnsInModule(
    IRModule* module,
    DiagnosticSink* sink,
    SlangLanguageVersion languageVersion,
    bool shouldDiagnoseWarnings)
{
    if (doesLanguageVersionRequireReturns(languageVersion))
    {
        forEachMissingReturn(
            module->getModuleInst(),
            [&](IRMissingReturn* missingReturn)
            {
                sink->diagnose(Diagnostics::MissingReturnError{
                    .reason = "in Slang 202c or later",
                    .location = missingReturn->sourceLoc,
                });
            });
    }
    else if (shouldDiagnoseWarnings)
    {
        forEachMissingReturn(
            module->getModuleInst(),
            [&](IRMissingReturn* missingReturn)
            { sink->diagnose(Diagnostics::MissingReturn{.location = missingReturn->sourceLoc}); });
    }
}

void checkForMissingReturns(IRModule* module, DiagnosticSink* sink, CodeGenTarget target)
{
    if (doesTargetAllowMissingReturns(target))
        return;

    String reason = "for target '";
    reason.append(TypeTextUtil::getCompileTargetName(SlangCompileTarget(target)));
    reason.append("'");
    forEachMissingReturn(
        module->getModuleInst(),
        [&](IRMissingReturn* missingReturn)
        {
            sink->diagnose(Diagnostics::MissingReturnError{
                .reason = reason,
                .location = missingReturn->sourceLoc,
            });
        });
}

} // namespace Slang

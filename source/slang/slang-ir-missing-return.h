// slang-ir-missing-return.h
#pragma once

#include "slang.h"

namespace Slang
{
class DiagnosticSink;
struct IRModule;
enum class CodeGenTarget;

/// Missing returns are checked twice: once per module at the end of IR lowering, when no code gen
/// target is known yet, and once per target during linking.
///
/// The lowering-time check applies the rule of the language version the module was written in.
/// Slang 202c and later require a non-void function to return on every reachable path, so this
/// check reports each missing return as an error on every target. For earlier language versions it
/// reports a warning, and only when `shouldDiagnoseWarnings` is true; whether the missing return is
/// an error then depends on the target and is left to the link-time check. Like the other
/// validations at the end of lowering, this check also sees `[__unsafeForceInlineEarly]` code that
/// lowering has already copied in from imported modules, and holds it to this module's rule.
void checkForMissingReturnsInModule(
    IRModule* module,
    DiagnosticSink* sink,
    SlangLanguageVersion languageVersion,
    bool shouldDiagnoseWarnings);

/// The link-time check reports an error for each missing return when `target` does not allow
/// them, and nothing otherwise. The lowering-time check has already rejected every missing return
/// written in a Slang 202c or later module, so this check sees those of earlier language versions
/// and those that target specialization creates, such as a `__target_switch` with no case for
/// `target`.
void checkForMissingReturns(IRModule* module, DiagnosticSink* sink, CodeGenTarget target);

} // namespace Slang

// slang-ir-missing-return.h
#pragma once

namespace Slang
{
class DiagnosticSink;
struct IRModule;
enum class CodeGenTarget;

/// Missing returns are checked twice: once per module at the end of IR lowering, when no code gen
/// target is known yet, and once per target during linking.
///
/// The lowering-time check reports a warning for each missing return. Whether the missing return
/// is an error depends on the target and is left to the link-time check.
void checkForMissingReturnsInModule(IRModule* module, DiagnosticSink* sink);

/// The link-time check reports an error for each missing return when `target` does not allow
/// them, and nothing otherwise.
void checkForMissingReturns(IRModule* module, DiagnosticSink* sink, CodeGenTarget target);

} // namespace Slang

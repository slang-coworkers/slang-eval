#ifndef SLANG_IR_INSERT_DEBUG_VALUE_STORE_H
#define SLANG_IR_INSERT_DEBUG_VALUE_STORE_H

#include "core/slang-basic.h"

namespace Slang
{
struct IRModule;
struct IRType;
struct IRFunc;
struct IRInst;

struct DebugValueStoreContext
{
    Dictionary<IRType*, bool> m_mapTypeToDebugability;

    /// Returns true if a value of `type` gets a debug variable: either a leaf opaque
    /// handle (see `isLeafUnstorableOpaqueHandleType`) or a debuggable data type.
    bool isDebuggableType(IRType* type);

    /// Returns true if `type` is plain data (scalars, vectors, matrices, pointers, and
    /// structs/arrays of those) whose value a debug variable can hold.
    bool isDebuggableDataType(IRType* type);
    void insertDebugValueStore(IRFunc* func);
    bool isTypeKind(IRInst* inst);
};
void insertDebugValueStore(DebugValueStoreContext& context, IRModule* module);

} // namespace Slang

#endif // SLANG_IR_INSERT_DEBUG_VALUE_STORE_H

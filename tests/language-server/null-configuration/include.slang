//TEST:LANG_SERVER(null-configuration, filecheck=CHECK):

#include "lspNullConfigurationInclude.slang"

void useDependency()
{
//COMPLETE:8,12
    getNull
}

// CHECK: getNullConfigurationIncludedValue

// The included file is reachable only through the workspace search paths, so it is found only if a
// client that answers every configuration item with null leaves workspace search enabled.

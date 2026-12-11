//TEST:LANG_SERVER(workspace-search-toggle, filecheck=CHECK):

#include "lspNullConfigurationInclude.slang"

void useDependency()
{
//DISABLE_WORKSPACE_SEARCH
//NULL_WORKSPACE_SEARCH
//COMPLETE:10,12
    getNull
}

// CHECK: searchInAllWorkspaceDirectories: false
// CHECK: searchInAllWorkspaceDirectories: null
// CHECK: getNullConfigurationIncludedValue

// A null setting means the client has no value for it, so it restores the default and turns
// workspace search back on after the explicit `false`.

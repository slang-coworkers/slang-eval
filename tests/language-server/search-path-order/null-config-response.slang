//TEST:LANG_SERVER(null-config-response, filecheck=CHECK):

import lspAdditionalSearchPathModule;

void useDependency()
{
//COMPLETE:8,8
    get
}

// CHECK: getConfiguredWorkspacePathValue

#pragma once
#include <string>

extern "C" {

    // Register a mod manifest with the ModManager
    void ll_register_mod(const struct { const char* name; const char* version; const char* author; const char* description; const char** dependencies; int num_deps; int loadOrder; bool enabled; }* info);

    // Load a compiled .dylib mod and register its entry points
    bool ll_load_dylib_mod(const char* path);

    // Load a JavaScript mod from directory path
    bool ll_load_js_mod(const char* path);

} // extern "C"
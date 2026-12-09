#import <Foundation/Foundation.h>
#include <stdint.h>
#include <stddef.h>
typedef struct _JavaVM JavaVM;
typedef const struct JNINativeInterface_* JNIEnv;
#define JNI_VERSION_1_6 0x00010006
#include <iostream>

// ABI compatibility shim: exposes expected native symbols for TaCZ mod loader
// Maps internal LeviLauncher mod loading/caching to expected TaCZ mod native interface.

extern "C" {
    // Expected TaCZ mod native loader signatures
    void mod_init(void);
    void onLoad(void);
    void LeviMod_Init(void);
}

// Global registry for mod native state
struct ModState {
    bool initialized = false;
    char* modPath = nullptr;
};

static ModState g_modState;

extern "C" {
    void mod_init(void) {
        if (g_modState.initialized) return;
        NSLog(@"[LeviLaminaShim] mod_init called.");
        g_modState.initialized = true;
    }

    void onLoad(void) {
        NSLog(@"[LeviLaminaShim] onLoad called.");
        // Forward to native mod engine hook
    }

    void LeviMod_Init(void) {
        NSLog(@"[LeviLaminaShim] LeviMod_Init called.");
        // Core symbol for mod native initialization
    }
}

__attribute__((constructor)) static void shim_init(void) {
    NSLog(@"[LeviLaminaShim] Loaded.");
}

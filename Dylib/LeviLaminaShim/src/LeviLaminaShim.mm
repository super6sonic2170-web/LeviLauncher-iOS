#include <stdint.h>
#include <stddef.h>

typedef int32_t jint;
typedef struct _JavaVM JavaVM;
typedef const struct JNINativeInterface_* JNIEnv;

#define JNI_VERSION_1_6 0x00010006
#define JNI_OK          0
#define JNI_ERR         (-1)
#define JNI_EXPORT      __attribute__((visibility("default")))
#define JNIEXPORT       __attribute__((visibility("default")))
#define JNICALL
#include <dlfcn.h>
#include <stdio.h>
#include <objc/runtime.h>
#include <objc/message.h>

extern "C" {
    __attribute__((constructor)) void levi_lamina_shim_init() {
        printf("[LeviLaminaShim] Initializing iOS Lamina compatibility shim...\n");
    }

    void mod_init() {
        printf("[LeviLaminaShim] mod_init() invoked by loader.\n");
    }

    void onLoad() {
        printf("[LeviLaminaShim] onLoad() invoked by mod loader.\n");
    }

    void LeviMod_Init() {
        printf("[LeviMod_Init] LeviMod_Init() entry point resolved successfully.\n");
    }

    JNI_EXPORT jint JNICALL JNI_OnLoad(JavaVM* vm, void* reserved) {
        printf("[LeviLaminaShim] JNI_OnLoad proxy triggered.\n");
        return JNI_VERSION_1_6;
    }
}

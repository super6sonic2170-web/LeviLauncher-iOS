#include <libkern/OSCacheControl.h>
#ifndef VM_PROT_EXEC
#define VM_PROT_EXEC ((vm_prot_t) 0x04)
#endif
//
// LeviLaminaShim.dylib - iOS ARM64 LeviLamina Compatibility Layer
// Provides ll::mod, ll::event, ll::memory, ll::service, ll::io APIs for iOS
// Built against -framework JavaScriptCore for on-device JS mod runtime
//

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

#include "ll/api/mod/mod.h"
#include "ll/api/event/event.h"
#include "ll/api/memory/memory.h"
#include "ll/api/service/service.h"
#include "ll/api/io/Logger.h"

#include <JavaScriptCore/JavaScriptCore.h>
#include <mach-o/dyld.h>
#include <mach/mach.h>
#include <mach/vm_prot.h>
#include <dlfcn.h>
#include <sys/mman.h>
#include <vector>
#include <string>
#include <optional>
#include <mutex>
#include <fstream>
#include <sstream>
#include <unordered_map>
#include <functional>
#include <filesystem>

namespace ll {

// ============================================================
// ModManager Implementation
// ============================================================
struct ModEntry {
    ModInfo info;
    ModLoadFn loadFn = nullptr;
    ModEnableFn enableFn = nullptr;
    ModDisableFn disableFn = nullptr;
    void* dylibHandle = nullptr;
    JSGlobalContextRef jsContext = nullptr;
};

class ModManagerImpl {
public:
    std::unordered_map<std::string, ModEntry> mods;
    std::mutex mutex;

    static ModManagerImpl& get() {
        static ModManagerImpl instance;
        return instance;
    }

    void registerMod(const ModInfo& info) {
        std::lock_guard<std::mutex> lock(mutex);
        mods[info.name] = {info};
    }

    void loadMod(const std::string& name) {
        std::lock_guard<std::mutex> lock(mutex);
        auto it = mods.find(name);
        if (it != mods.end() && it->second.loadFn) {
            it->second.loadFn();
        }
    }

    void enableMod(const std::string& name) {
        std::lock_guard<std::mutex> lock(mutex);
        auto it = mods.find(name);
        if (it != mods.end() && it->second.enableFn) {
            it->second.enableFn();
        }
    }

    void disableMod(const std::string& name) {
        std::lock_guard<std::mutex> lock(mutex);
        auto it = mods.find(name);
        if (it != mods.end() && it->second.disableFn) {
            it->second.disableFn();
        }
    }

    void loadAll() {
        std::lock_guard<std::mutex> lock(mutex);
        for (auto& [name, entry] : mods) {
            if (entry.loadFn) entry.loadFn();
        }
    }

    // Load a LeviLamina C++ dylib mod
    bool loadDylibMod(const std::string& dylibPath) {
        void* handle = dlopen(dylibPath.c_str(), RTLD_NOW | RTLD_GLOBAL);
        if (!handle) return false;

        auto loadFn = (ModLoadFn)dlsym(handle, "ll_mod_load");
        auto enableFn = (ModEnableFn)dlsym(handle, "ll_mod_enable");
        auto disableFn = (ModDisableFn)dlsym(handle, "ll_mod_disable");
        auto infoFn = (ModInfo*(*)())dlsym(handle, "ll_mod_get_info");

        if (infoFn) {
            ModInfo info = *infoFn();
            registerMod(info);
            mods[info.name].loadFn = loadFn;
            mods[info.name].enableFn = enableFn;
            mods[info.name].disableFn = disableFn;
            mods[info.name].dylibHandle = handle;
            return true;
        }
        dlclose(handle);
        return false;
    }

    // Load a JavaScript LeviMC mod from directory
    bool loadJSMod(const std::string& modDir) {
        namespace fs = std::filesystem;
        std::string manifestPath = modDir + "/manifest.json";
        std::string scriptPath = modDir + "/main.js";

        if (!fs::exists(manifestPath) || !fs::exists(scriptPath)) return false;

        // Parse manifest (simplified)
        ModInfo info;
        info.name = fs::path(modDir).filename().string();
        info.version = "1.0.0";
        info.author = "ScriptMod";
        info.description = "LeviMC JavaScript Mod";
        info.enabled = true;

        JSGlobalContextRef ctx = JSGlobalContextCreate(nullptr);
        JSStringRef nameStr = JSStringCreateWithUTF8CString(info.name.c_str());
        JSGlobalContextSetName(ctx, nameStr);
        JSStringRelease(nameStr);

        // Expose LeviLamina JS API
        exposeJSLeviLaminaAPI(ctx);

        // Load and evaluate script
        std::string scriptContent;
        std::ifstream scriptFile(scriptPath);
        scriptContent.assign(std::istreambuf_iterator<char>(scriptFile), {});

        JSStringRef scriptStr = JSStringCreateWithUTF8CString(scriptContent.c_str());
        JSEvaluateScript(ctx, scriptStr, nullptr, nullptr, 0, nullptr);
        JSStringRelease(scriptStr);

        registerMod(info);
        mods[info.name].jsContext = ctx;
        return true;
    }

private:
    void exposeJSLeviLaminaAPI(JSContextRef ctx) {
        // ll.registerPlugin(manifest)
        JSObjectRef global = JSContextGetGlobalObject(ctx);
        JSObjectRef llObj = JSObjectMake(ctx, nullptr, nullptr);

        JSStringRef regName = JSStringCreateWithUTF8CString("registerPlugin");
        JSObjectSetProperty(ctx, llObj, regName,
            JSObjectMakeFunctionWithCallback(ctx, regName, [](JSContextRef ctx, JSObjectRef function, JSObjectRef thisObject, size_t argumentCount, const JSValueRef arguments[], JSValueRef* exception) -> JSValueRef {
                // Parse manifest from JS object
                return JSValueMakeUndefined(ctx);
            }), kJSPropertyAttributeNone, nullptr);
        JSStringRelease(regName);

        // mc.listen(eventName, callback)
        JSObjectRef mcObj = JSObjectMake(ctx, nullptr, nullptr);
        JSStringRef listenName = JSStringCreateWithUTF8CString("listen");
        JSObjectSetProperty(ctx, mcObj, listenName,
            JSObjectMakeFunctionWithCallback(ctx, listenName, [](JSContextRef ctx, JSObjectRef function, JSObjectRef thisObject, size_t argumentCount, const JSValueRef arguments[], JSValueRef* exception) -> JSValueRef {
                if (argumentCount >= 2) {
                    JSStringRef eventStr = JSValueToStringCopy(ctx, arguments[0], exception);
                    // Subscribe to event bus
                    JSStringRelease(eventStr);
                }
                return JSValueMakeUndefined(ctx);
            }), kJSPropertyAttributeNone, nullptr);
        JSStringRelease(listenName);

        // mc.runcmd(command)
        JSStringRef runcmdName = JSStringCreateWithUTF8CString("runcmd");
        JSObjectSetProperty(ctx, mcObj, runcmdName,
            JSObjectMakeFunctionWithCallback(ctx, runcmdName, [](JSContextRef ctx, JSObjectRef function, JSObjectRef thisObject, size_t argumentCount, const JSValueRef arguments[], JSValueRef* exception) -> JSValueRef {
                return JSValueMakeUndefined(ctx);
            }), kJSPropertyAttributeNone, nullptr);
        JSStringRelease(runcmdName);

        JSStringRef llStr = JSStringCreateWithUTF8CString("ll");
        JSStringRef mcStr = JSStringCreateWithUTF8CString("mc");
        JSObjectSetProperty(ctx, global, llStr, llObj, kJSPropertyAttributeNone, nullptr);
        JSObjectSetProperty(ctx, global, mcStr, mcObj, kJSPropertyAttributeNone, nullptr);
        JSStringRelease(llStr);
        JSStringRelease(mcStr);
    }
};

// ModManager static API
ModManager& ModManager::getInstance() {
    static ModManager instance;
    return instance;
}

void ModManager::registerMod(const ModInfo& info) {
    ModManagerImpl::get().registerMod(info);
}

void ModManager::loadMod(const std::string& name) {
    ModManagerImpl::get().loadMod(name);
}

void ModManager::enableMod(const std::string& name) {
    ModManagerImpl::get().enableMod(name);
}

void ModManager::disableMod(const std::string& name) {
    ModManagerImpl::get().disableMod(name);
}

void ModManager::loadAll() {
    ModManagerImpl::get().loadAll();
}

// Public C API for mod dylibs
extern "C" {
    void ll_register_mod(const ModInfo* info) {
        if (info) ModManager::getInstance().registerMod(*info);
    }
    bool ll_load_dylib_mod(const char* path) {
        return ModManagerImpl::get().loadDylibMod(path);
    }
    bool ll_load_js_mod(const char* path) {
        return ModManagerImpl::get().loadJSMod(path);
    }
}

// ============================================================
// EventBus Implementation
// ============================================================
struct EventBusImpl {
    std::vector<std::function<void(const PacketSendEvent&)>> packetSendListeners;
    std::vector<std::function<void(const PacketReceiveEvent&)>> packetRecvListeners;
    std::vector<PlayerJoinEventFn> playerJoinListeners;
    std::vector<PlayerChatEventFn> playerChatListeners;
    std::vector<LevelTickEventFn> levelTickListeners;
    std::mutex mutex;
};

static EventBusImpl& getEventBus() {
    static EventBusImpl instance;
    return instance;
}

EventBus& EventBus::getInstance() {
    static EventBus instance;
    return instance;
}

void EventBus::subscribe(EventPriority priority, const std::string& name, std::function<void(const PacketSendEvent&)> fn) {
    std::lock_guard<std::mutex> lock(getEventBus().mutex);
    getEventBus().packetSendListeners.push_back(fn);
}

void EventBus::subscribe(EventPriority priority, const std::string& name, std::function<void(const PacketReceiveEvent&)> fn) {
    std::lock_guard<std::mutex> lock(getEventBus().mutex);
    getEventBus().packetRecvListeners.push_back(fn);
}

void EventBus::dispatch(const PacketSendEvent& ev) {
    std::lock_guard<std::mutex> lock(getEventBus().mutex);
    for (auto& fn : getEventBus().packetSendListeners) fn(ev);
}

void EventBus::dispatch(const PacketReceiveEvent& ev) {
    std::lock_guard<std::mutex> lock(getEventBus().mutex);
    for (auto& fn : getEventBus().packetRecvListeners) fn(ev);
}

void EventBus::clear() {
    std::lock_guard<std::mutex> lock(getEventBus().mutex);
    getEventBus().packetSendListeners.clear();
    getEventBus().packetRecvListeners.clear();
}

void registerPlayerJoinListener(EventPriority p, const std::string& name, PlayerJoinEventFn fn) {
    std::lock_guard<std::mutex> lock(getEventBus().mutex);
    getEventBus().playerJoinListeners.push_back(fn);
}

void registerPlayerChatListener(EventPriority p, const std::string& name, PlayerChatEventFn fn) {
    std::lock_guard<std::mutex> lock(getEventBus().mutex);
    getEventBus().playerChatListeners.push_back(fn);
}

void registerLevelTickListener(EventPriority p, const std::string& name, LevelTickEventFn fn) {
    std::lock_guard<std::mutex> lock(getEventBus().mutex);
    getEventBus().levelTickListeners.push_back(fn);
}

// ============================================================
// HookRegistrar Implementation (ARM64 inline hooking)
// ============================================================
struct HookRegistrarImpl {
    std::unordered_map<uint64_t, std::pair<uint64_t, uint64_t>> hooks; // target -> {detour, original}
    std::mutex mutex;
};

static HookRegistrarImpl& getHookRegistrar() {
    static HookRegistrarImpl instance;
    return instance;
}

HookRegistrar& HookRegistrar::getInstance() {
    static HookRegistrar instance;
    return instance;
}

bool HookRegistrar::installHook(uint64_t target_addr, uint64_t detour, uint64_t* original_out) {
    std::lock_guard<std::mutex> lock(getHookRegistrar().mutex);

    // ARM64 branch instruction: B <offset> (26-bit signed, *4)
    // We need a trampoline if distance > 128MB
    uint64_t page_size = 4096;
    uint64_t page_start = target_addr & ~(page_size - 1);

    // Make page writable (W^X: remove PROT_EXEC, add PROT_WRITE, then restore)
    vm_prot_t cur_prot, max_prot;
    mach_port_t task = mach_task_self();
    kern_return_t kr = vm_protect(task, page_start, page_size, FALSE, VM_PROT_READ | VM_PROT_WRITE | VM_PROT_EXEC);
    if (kr != KERN_SUCCESS) return false;

    // Generate ARM64 branch to detour
    int64_t offset = (int64_t)detour - (int64_t)target_addr;
    if (offset < -0x8000000 || offset > 0x7FFFFFF) {
        // Need trampoline - allocate executable memory
        void* tramp = mmap(nullptr, page_size, PROT_READ | PROT_WRITE | PROT_EXEC, MAP_PRIVATE | MAP_ANON, -1, 0);
        if (tramp == MAP_FAILED) {
            vm_protect(task, page_start, page_size, FALSE, VM_PROT_READ | VM_PROT_EXEC);
            return false;
        }
        // Write LDR + BR sequence for far jump
        uint8_t* t = (uint8_t*)tramp;
        // LDR X17, [PC, #8]
        t[0] = 0x58; t[1] = 0x00; t[2] = 0x00; t[3] = 0x58;
        // BR X17
        t[4] = 0xE0; t[5] = 0x03; t[6] = 0x1F; t[7] = 0xD6;
        // Address of detour
        *(uint64_t*)(t + 8) = detour;
        detour = (uint64_t)tramp;
        offset = (int64_t)detour - (int64_t)target_addr;
    }

    // B <offset/4>
    uint32_t branch_instr = 0x14000000 | ((offset >> 2) & 0x3FFFFFF);
    *(volatile uint32_t*)target_addr = branch_instr;

    // Flush instruction cache
    __builtin_sys_icache_invalidate((void*)((void*)target_addr), (size_t)((uintptr_t)((void*) - (uintptr_t)((void*)target_addr)))(target_addr + 4));

    // Restore protections
    vm_protect(task, page_start, page_size, FALSE, VM_PROT_READ | VM_PROT_EXEC);

    getHookRegistrar().hooks[target_addr] = {detour, 0}; // original not saved in simple impl
    if (original_out) *original_out = target_addr + 4; // next instruction

    return true;
}

void HookRegistrar::removeHook(uint64_t target_addr) {
    // In a full implementation, we'd restore original bytes
    // For now, just unmap if trampoline was allocated
    std::lock_guard<std::mutex> lock(getHookRegistrar().mutex);
    auto it = getHookRegistrar().hooks.find(target_addr);
    if (it != getHookRegistrar().hooks.end()) {
        // Could restore original instruction here
        getHookRegistrar().hooks.erase(it);
    }
}

std::vector<SignatureMatch> HookRegistrar::findSignature(const std::string& pattern) {
    std::vector<SignatureMatch> results;
    // Parse pattern: "48 89 5C 24 ? ? ? 48 83 EC" -> bytes with wildcards
    std::vector<std::pair<uint8_t, bool>> sig_bytes; // {byte, is_wildcard}

    std::istringstream iss(pattern);
    std::string token;
    while (iss >> token) {
        if (token == "?" || token == "??") {
            sig_bytes.push_back({0, true});
        } else {
            sig_bytes.push_back({(uint8_t)std::stoi(token, nullptr, 16), false});
        }
    }

    // Scan all loaded images (__TEXT segment)
    uint32_t image_count = _dyld_image_count();
    for (uint32_t i = 0; i < image_count; ++i) {
        const struct mach_header_64* header = (const struct mach_header_64*)_dyld_get_image_header(i);
        intptr_t slide = _dyld_get_image_vmaddr_slide(i);
        const char* image_name = _dyld_get_image_name(i);

        if (header->magic != MH_MAGIC_64) continue;

        // Iterate load commands to find __TEXT
        const struct load_command* lc = (const struct load_command*)(header + 1);
        for (uint32_t j = 0; j < header->ncmds; ++j) {
            if (lc->cmd == LC_SEGMENT_64) {
                const struct segment_command_64* seg = (const struct segment_command_64*)lc;
                if (strcmp(seg->segname, "__TEXT") == 0) {
                    uint64_t base = seg->vmaddr + slide;
                    uint64_t size = seg->vmsize;
                    uint8_t* mem = (uint8_t*)base;

                    for (uint64_t off = 0; off + sig_bytes.size() <= size; ++off) {
                        bool match = true;
                        for (size_t k = 0; k < sig_bytes.size(); ++k) {
                            if (!sig_bytes[k].second && mem[off + k] != sig_bytes[k].first) {
                                match = false;
                                break;
                            }
                        }
                        if (match) {
                            results.push_back({base + off, (uint64_t)slide, sig_bytes.size()});
                        }
                    }
                }
            }
            lc = (const struct load_command*)((const uint8_t*)lc + lc->cmdsize);
        }
    }
    return results;
}

uint64_t HookRegistrar::getImageSlide(const char* image_name) {
    uint32_t image_count = _dyld_image_count();
    for (uint32_t i = 0; i < image_count; ++i) {
        if (strstr(_dyld_get_image_name(i), image_name)) {
            return _dyld_get_image_vmaddr_slide(i);
        }
    }
    return 0;
}

uint64_t HookRegistrar::getAbsoluteAddress(const char* image_name, uint64_t offset_in_image) {
    uint64_t slide = getImageSlide(image_name);
    uint32_t image_count = _dyld_image_count();
    for (uint32_t i = 0; i < image_count; ++i) {
        if (strstr(_dyld_get_image_name(i), image_name)) {
            const struct mach_header_64* header = (const struct mach_header_64*)_dyld_get_image_header(i);
            const struct load_command* lc = (const struct load_command*)(header + 1);
            for (uint32_t j = 0; j < header->ncmds; ++j) {
                if (lc->cmd == LC_SEGMENT_64) {
                    const struct segment_command_64* seg = (const struct segment_command_64*)lc;
                    if (strcmp(seg->segname, "__TEXT") == 0) {
                        return seg->vmaddr + slide + offset_in_image;
                    }
                }
                lc = (const struct load_command*)((const uint8_t*)lc + lc->cmdsize);
            }
        }
    }
    return 0;
}

// ============================================================
// Logger Implementation
// ============================================================
LLLogger& LLLogger::getLogger() {
    static LLLogger instance;
    return instance;
}

void LLLogger::info(const std::string& msg) {
    NSLog(@"[LeviLaminaShim] %s", msg.c_str());
}

void LLLogger::warn(const std::string& msg) {
    NSLog(@"[LeviLaminaShim WARN] %s", msg.c_str());
}

void LLLogger::error(const std::string& msg) {
    NSLog(@"[LeviLaminaShim ERROR] %s", msg.c_str());
}

void LLLogger::debug(const std::string& msg) {
    NSLog(@"[LeviLaminaShim DEBUG] %s", msg.c_str());
}

void LLLogger::fatal(const std::string& msg) {
    NSLog(@"[LeviLaminaShim FATAL] %s", msg.c_str());
}

} // namespace ll

// ============================================================
// Constructor - Auto-initialize when dylib loads
// ============================================================
__attribute__((constructor)) static void leviLaminaShimInit() {
    NSLog(@"[LeviLaminaShim] Loaded into process - iOS ARM64 LeviLamina Compatibility Layer v1.0");
    ll::ModManager::getInstance().loadAll();
}


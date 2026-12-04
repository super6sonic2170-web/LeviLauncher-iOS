#pragma once
#include <cstdint>
#include <vector>
#include <string>
#include <optional>

namespace ll {

// ARM64 inline hooking and pattern scanning for iOS Mach-O

struct SignatureMatch {
    uint64_t address;
    uint64_t slide;
    size_t length;
};

class HookRegistrar {
public:
    static HookRegistrar& getInstance();

    // Install an ARM64 branch-trampoline hook at target_addr, redirecting to detour.
    // Uses mach_vm_protect / vm_protect to safely change W^X page permissions.
    bool installHook(uint64_t target_addr, uint64_t detour, uint64_t* original_out);

    // Remove a previously installed hook
    void removeHook(uint64_t target_addr);

    // Pattern scanning: find byte signature in __TEXT segment of loaded images
    // Signature format: "48 89 5C 24 ? ? ? 48 83 EC" (space-separated hex, ? = wildcard)
    std::vector<SignatureMatch> findSignature(const std::string& pattern);

    // Resolve ASLR slide for a loaded dylib by name (e.g., "libminecraftpe.dylib")
    uint64_t getImageSlide(const char* image_name);

    // Calculate absolute address from image-relative offset
    uint64_t getAbsoluteAddress(const char* image_name, uint64_t offset_in_image);

private:
    HookRegistrar() = default;
};

} // namespace ll
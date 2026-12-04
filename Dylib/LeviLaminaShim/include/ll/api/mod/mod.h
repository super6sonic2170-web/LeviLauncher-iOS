#pragma once
#include <string>
#include <vector>
#include <functional>

namespace ll {

// Mod entry point interface expected by LeviLaminaModLoader
struct ModInfo {
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    std::vector<std::string> dependencies;
    int loadOrder = 0;
    bool enabled = true;
};

// Manifest parsed from Documents/LeviMods/<ModName>/manifest.json
struct ModManifest : public ModInfo {};

// Loader entry points
using ModLoadFn = void(*)();
using ModEnableFn = void(*)();
using ModDisableFn = void(*)();

// ModRegistry / ModManager API
class ModManager {
public:
    static ModManager& getInstance();
    void registerMod(const ModInfo& info);
    void loadMod(const std::string& name);
    void enableMod(const std::string& name);
    void disableMod(const std::string& name);
    void loadAll();
};

// LeviLamina-style memory hooks
using Hook = void(*)();
using HookRegEntry = void(*)();

} // namespace ll

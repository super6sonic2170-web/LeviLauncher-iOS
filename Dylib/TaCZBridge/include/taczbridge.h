#pragma once
#include <string>
#include <vector>
#include <functional>
#include <cstdint>

namespace tacz {

// Gun pack definition from TaCZ-Bedrock
struct GunDefinition {
    std::string name;       // e.g., "AK-47", "M4A1"
    std::string category;   // e.g., "Assault Rifle", "Sniper Rifle"
    int damage;             // Base damage
    int range;              // Effective range
    float fireRate;         // Rounds per second
    bool autoMode;          // true = AUTO, false = SEMI/BURST
    int magazineSize;       // Rounds per magazine
    int recoil;             // Recoil magnitude
    float adsZoom;          // ADS zoom multiplier
    std::vector<std::string> textures; // Texture paths
    std::vector<std::string> sounds;   // Sound paths
};

// Event types for mod hooks
enum class GunEvent {
    Fire,
    Reload,
    Equip,
    Unequip,
    Hit,
    Damage,
};

// Fire event data
struct FireEvent {
    std::string gunName;
    int ammoUsed;
    float spread;
    bool isADS;
};

// Reload event data
struct ReloadEvent {
    std::string gunName;
    int roundsLoaded;
    bool isFullReload;
};

// Equip event data
struct EquipEvent {
    std::string gunName;
    bool isEquipped;
};

// Hit event data
struct HitEvent {
    std::string gunName;
    int damageDealt;
    int distance;
};

// Mod hook callbacks
using FireCallback = std::function<void(const FireEvent&)>;
using ReloadCallback = std::function<void(const ReloadEvent&)>;
using EquipCallback = std::function<void(const EquipEvent&)>;
using HitCallback = std::function<void(const HitEvent&)>;

// GunPackParser - parses TaCZ gun pack zip archives
class GunPackParser {
public:
    static std::vector<GunDefinition> parsePack(const std::string& packPath);
    static std::vector<uint8_t> exportAsMCAddon(const std::vector<GunDefinition>& guns);
};

// HUD overlay for tactical info
class TacticalHUD {
public:
    static void drawCrosshair(float x, float y);
    static void drawRecoilIndicator(int magnitude);
    static void drawADSOverlay(float zoomFactor);
    static void drawAmmoCounter(int current, int max);
};

// Mod hook registration
class ModHookRegistrar {
public:
    static void onFire(FireCallback cb);
    static void onReload(ReloadCallback cb);
    static void onEquip(EquipCallback cb);
    static void onHit(HitCallback cb);
};

} // namespace tacz

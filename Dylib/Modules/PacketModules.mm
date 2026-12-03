#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "SDK/ModuleManager.hpp"

namespace LeviLauncher {

// ============================================================
// Fullbright Module
// ============================================================
class FullbrightModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;

    FullbrightModule() {
        id = "fullbright";
        name = "Fullbright";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Injects/maintains an infinite Night Vision effect packet locally so dark caves and night are fully lit";
        enabled = false;
        loadOrder = 0;
    }

    void enable() {
        NSLog(@"[LeviLauncher] Fullbright enabled");
        // Inject infinite night vision effect locally
    }

    void disable() {
        NSLog(@"[LeviLauncher] Fullbright disabled");
    }

    void update(float delta) {
        if (!enabled) return;
        // Maintain infinite night vision effect
        NSLog(@"[LeviLauncher] Fullbright update: delta=%f", delta);
    }
};

// ============================================================
// ArmorHUD Module
// ============================================================
class ArmorHUDModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;

    ArmorHUDModule() {
        id = "armor_hud";
        name = "Armor HUD";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Parses MobArmorEquipmentPacket to display equipped helmet, chestplate, leggings, boots, and durability bars on screen";
        enabled = false;
        loadOrder = 1;
    }

    void enable() {
        NSLog(@"[LeviLauncher] ArmorHUD enabled");
    }

    void disable() {
        NSLog(@"[LeviLauncher] ArmorHUD disabled");
    }

    void update(float delta) {
        if (!enabled) return;
        // Parse MobArmorEquipmentPacket and display armor durability
        NSLog(@"[LeviLauncher] ArmorHUD update: delta=%f", delta);
    }
};

// ============================================================
// PotionHUD Module
// ============================================================
class PotionHUDModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;

    PotionHUDModule() {
        id = "potion_hud";
        name = "Potion HUD";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Parses MobEffectPacket to render active potion effects and countdown timers";
        enabled = false;
        loadOrder = 2;
    }

    void enable() {
        NSLog(@"[LeviLauncher] PotionHUD enabled");
    }

    void disable() {
        NSLog(@"[LeviLauncher] PotionHUD disabled");
    }

    void update(float delta) {
        if (!enabled) return;
        // Parse MobEffectPacket and render potion effect timers
        NSLog(@"[LeviLauncher] PotionHUD update: delta=%f", delta);
    }
};

// ============================================================
// CoordinatesHUD Module
// ============================================================
class CoordinatesHUDModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;

    CoordinatesHUDModule() {
        id = "coordinates_hud";
        name = "Coordinates HUD";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Parses MovePlayerPacket to display live X / Y / Z coordinates and Nether/Overworld conversion";
        enabled = false;
        loadOrder = 3;
    }

    void enable() {
        NSLog(@"[LeviLauncher] CoordinatesHUD enabled");
    }

    void disable() {
        NSLog(@"[LeviLauncher] CoordinatesHUD disabled");
    }

    void update(float delta) {
        if (!enabled) return;
        // Parse MovePlayerPacket and display coordinates
        NSLog(@"[LeviLauncher] CoordinatesHUD update: delta=%f", delta);
    }
};

// ============================================================
// PingCounter Module
// ============================================================
class PingCounterModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    int pingMs = 0;

    PingCounterModule() {
        id = "ping_counter";
        name = "Ping Counter";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Measures RakNet ConnectedPing/ConnectedPong round-trip latency in ms";
        enabled = false;
        loadOrder = 4;
    }

    void enable() {
        NSLog(@"[LeviLauncher] PingCounter enabled");
    }

    void disable() {
        NSLog(@"[LeviLauncher] PingCounter disabled");
    }

    void update(float delta) {
        if (!enabled) return;
        // Measure RakNet ConnectedPing/ConnectedPong round-trip
        NSLog(@"[LeviLauncher] PingCounter: ping=%dms", pingMs);
    }
};

// ============================================================
// AutoGG Module
// ============================================================
class AutoGGModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    float delay = 1.5f;
    bool hasSentGG = false;

    AutoGGModule() {
        id = "auto_gg";
        name = "AutoGG";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Watches TextPacket chat messages for game-end keywords ('Victory', 'Game Over', '1st Killer') and automatically sends 'gg' with a configurable delay slider";
        enabled = false;
        loadOrder = 5;
    }

    void enable() {
        NSLog(@"[LeviLauncher] AutoGG enabled (delay: %f)", delay);
        hasSentGG = false;
    }

    void disable() {
        NSLog(@"[LeviLauncher] AutoGG disabled");
        hasSentGG = false;
    }

    void update(float delta) {
        if (!enabled) return;
        // Watch TextPacket for 'Victory', 'Game Over', '1st Killer' and send gg
        NSLog(@"[LeviLauncher] AutoGG update: delay=%f", delay);
    }
};

// ============================================================
// ToggleSprint Module
// ============================================================
class ToggleSprintModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    bool sprintEnabled = false;

    ToggleSprintModule() {
        id = "toggle_sprint";
        name = "ToggleSprint";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Automatically injects the sprint flag into outgoing PlayerAuthInputPacket movement packets so you sprint without double-tapping";
        enabled = false;
        loadOrder = 6;
    }

    void enable() {
        NSLog(@"[LeviLauncher] ToggleSprint enabled");
        sprintEnabled = true;
    }

    void disable() {
        NSLog(@"[LeviLauncher] ToggleSprint disabled");
        sprintEnabled = false;
    }

    void update(float delta) {
        if (!enabled) return;
        // Inject sprint flag into PlayerAuthInputPacket
        NSLog(@"[LeviLauncher] ToggleSprint update: sprintEnabled=%d", sprintEnabled);
    }
};

} // namespace LeviLauncher
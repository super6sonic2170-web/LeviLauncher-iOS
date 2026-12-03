#include "Module.hpp"
#include <iostream>

namespace LeviLauncher {

class SDKBridge {
public:
    static void initDefaults() {
        // ==================== VISUALS (6 modules) ====================
        ModuleInfo motionBlurMod{"motion_blur", "Motion Blur", "1.0.0", "LeviLauncher",
            "Simulates smooth directional motion blur by capturing/blending trailing frame ghosts with adjustable blur intensity (0.1-0.9 slider) when panning/touch-dragging the camera",
            false, 0};
        motionBlurMod.category = "Visuals";

        ModuleInfo zoomMod{"zoom_module", "Zoom", "1.0.0", "LeviLauncher",
            "Smooth animated Optifine-style zoom (adjustable zoom factor 1.5x-5.0x slider) triggered by an on-screen toggle/hold pill button that smoothly scales the active CAMetalLayer transform",
            false, 1};
        zoomMod.category = "Visuals";

        ModuleInfo crosshairMod{"custom_crosshair", "Custom Crosshair", "1.0.0", "LeviLauncher",
            "Replaces/overlays the center crosshair with customizable styles (Dot, Cross, Circle, T-Shape), adjustable size, thickness, gap, and RGB color",
            false, 2};
        crosshairMod.category = "Visuals";

        ModuleInfo hitColorMod{"hit_color", "Hit Color", "1.0.0", "LeviLauncher",
            "Customizable colored flash overlay when taking damage or tapping rapidly in combat, with adjustable color and opacity",
            false, 3};
        hitColorMod.category = "Visuals";

        ModuleInfo noHurtCamMod{"no_hurt_cam", "No Hurt Cam", "1.0.0", "LeviLauncher",
            "Stabilizes/dampens screen shake transforms on damage events",
            false, 4};
        noHurtCamMod.category = "Visuals";

        ModuleInfo freelookMod{"freelook", "Freelook", "1.0.0", "LeviLauncher",
            "On-screen hold button that locks movement direction while letting touch-drag pan the camera view freely",
            false, 5};
        freelookMod.category = "Visuals";

        // ==================== HUD (6 modules) ====================
        ModuleInfo fpsMod{"fps_counter", "FPS Counter", "1.0.0", "LeviLauncher",
            "Real-time frame rate counter powered by CADisplayLink in a customizable draggable HUD pill",
            true, 6};
        fpsMod.category = "HUD";

        ModuleInfo cpsMod{"cps_counter", "CPS Counter", "1.0.0", "LeviLauncher",
            "Tracks Left/Touch CPS and Right/Secondary CPS using a rolling 1-second timestamp queue on UIWindow touch events",
            true, 7};
        cpsMod.category = "HUD";

        ModuleInfo keysMod{"keystrokes_hud", "Keystrokes HUD", "1.0.0", "LeviLauncher",
            "Displays live touch/movement directional indicators (W A S D, SPACE, LMB/RMB) plus live CPS readout in a draggable HUD grid",
            true, 8};
        keysMod.category = "HUD";

        ModuleInfo comboMod{"combo_counter", "Combo Counter & Reach Display", "1.0.0", "LeviLauncher",
            "Tracks consecutive hits without taking damage and estimates hit distance from combat packets/touch events",
            false, 9};
        comboMod.category = "HUD";

        ModuleInfo clockMod{"clock", "Clock", "1.0.0", "LeviLauncher",
            "Displays real-world time and current play session stopwatch on screen",
            true, 10};
        clockMod.category = "HUD";

        ModuleInfo serverIPMod{"server_ip", "Server IP / Watermark", "1.0.0", "LeviLauncher",
            "Displays the LeviLauncher client watermark and currently connected server address",
            true, 11};
        serverIPMod.category = "HUD";

        // ==================== PACKET / UTILITY (7 modules) ====================
        ModuleInfo fullbrightMod{"fullbright", "Fullbright", "1.0.0", "LeviLauncher",
            "Injects/maintains an infinite Night Vision effect packet locally so dark caves and night are fully lit",
            false, 12};
        fullbrightMod.category = "Packet / Utility";

        ModuleInfo armorMod{"armor_hud", "Armor HUD", "1.0.0", "LeviLauncher",
            "Parses MobArmorEquipmentPacket to display equipped helmet, chestplate, leggings, boots, and durability bars on screen",
            false, 13};
        armorMod.category = "Packet / Utility";

        ModuleInfo potionMod{"potion_hud", "Potion HUD", "1.0.0", "LeviLauncher",
            "Parses MobEffectPacket to render active potion effects and countdown timers",
            false, 14};
        potionMod.category = "Packet / Utility";

        ModuleInfo coordsMod{"coordinates_hud", "Coordinates HUD", "1.0.0", "LeviLauncher",
            "Parses MovePlayerPacket to display live X / Y / Z coordinates and Nether/Overworld conversion",
            false, 15};
        coordsMod.category = "Packet / Utility";

        ModuleInfo pingMod{"ping_counter", "Ping Counter", "1.0.0", "LeviLauncher",
            "Measures RakNet ConnectedPing/ConnectedPong round-trip latency in ms",
            true, 16};
        pingMod.category = "Packet / Utility";

        ModuleInfo autoGGMod{"auto_gg", "AutoGG", "1.0.0", "LeviLauncher",
            "Watches TextPacket chat messages for game-end keywords (\"Victory\", \"Game Over\", \"1st Killer\") and automatically sends \"gg\" with a configurable delay slider",
            false, 17};
        autoGGMod.category = "Packet / Utility";

        ModuleInfo toggleSprintMod{"toggle_sprint", "ToggleSprint", "1.0.0", "LeviLauncher",
            "Automatically injects the sprint flag into outgoing PlayerAuthInputPacket movement packets so you sprint without double-tapping",
            false, 18};
        toggleSprintMod.category = "Packet / Utility";

        auto& mgr = ModuleManager::getInstance();
        mgr.registerModule(motionBlurMod);
        mgr.registerModule(zoomMod);
        mgr.registerModule(crosshairMod);
        mgr.registerModule(hitColorMod);
        mgr.registerModule(noHurtCamMod);
        mgr.registerModule(freelookMod);
        mgr.registerModule(fpsMod);
        mgr.registerModule(cpsMod);
        mgr.registerModule(keysMod);
        mgr.registerModule(comboMod);
        mgr.registerModule(clockMod);
        mgr.registerModule(serverIPMod);
        mgr.registerModule(fullbrightMod);
        mgr.registerModule(armorMod);
        mgr.registerModule(potionMod);
        mgr.registerModule(coordsMod);
        mgr.registerModule(pingMod);
        mgr.registerModule(autoGGMod);
        mgr.registerModule(toggleSprintMod);
    }
};

} // namespace LeviLauncher
#include "Module.hpp"
#include <iostream>

namespace LeviLauncher {

class SDKBridge {
public:
    static void initDefaults() {
        ModuleInfo fpsMod{"fps_counter", "FPS Counter", "1.0.0", "LeviLauncher", "Displays current frames per second", true, 0};
        ModuleInfo cpsMod{"cps_counter", "CPS Counter", "1.0.0", "LeviLauncher", "Displays clicks per second", true, 1};
        ModuleInfo keysMod{"keystrokes_hud", "Keystrokes HUD", "1.0.0", "LeviLauncher", "Shows WASD keystrokes on screen", true, 2};
        ModuleInfo crosshairMod{"custom_crosshair", "Custom Crosshair", "1.0.0", "LeviLauncher", "Customizable on-screen crosshair", false, 3};
        ModuleInfo zoomMod{"zoom_module", "Zoom", "1.0.0", "LeviLauncher", "Smooth optical zoom on keypress", true, 4};
        ModuleInfo fullbrightMod{"fullbright", "Fullbright", "1.0.0", "LeviLauncher", "Removes darkness in-game", true, 5};
        ModuleInfo coordsMod{"coordinates_hud", "Coordinates HUD", "1.0.0", "LeviLauncher", "Real-time player position HUD", true, 6};
        ModuleInfo armorMod{"armor_hud", "Armor HUD", "1.0.0", "LeviLauncher", "Durability and armor status HUD", true, 7};
        ModuleInfo potionMod{"potion_hud", "Potion HUD", "1.0.0", "LeviLauncher", "Active status effect timer HUD", true, 8};
        ModuleInfo pingMod{"ping_counter", "Ping Counter", "1.0.0", "LeviLauncher", "RakNet server latency ping counter", true, 9};

        auto& mgr = ModuleManager::getInstance();
        mgr.registerModule(fpsMod);
        mgr.registerModule(cpsMod);
        mgr.registerModule(keysMod);
        mgr.registerModule(crosshairMod);
        mgr.registerModule(zoomMod);
        mgr.registerModule(fullbrightMod);
        mgr.registerModule(coordsMod);
        mgr.registerModule(armorMod);
        mgr.registerModule(potionMod);
        mgr.registerModule(pingMod);
    }
};

} // namespace LeviLauncher

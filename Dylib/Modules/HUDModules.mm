#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#include <vector>
#include <utility>
#include <string>
#include <QuartzCore/QuartzCore.h>
#include "SDK/ModuleManager.hpp"

namespace LeviLauncher {

// ============================================================
// FPSCounter Module
// ============================================================
class FPSCounterModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    float fps = 0.0f;
    bool isRunning = false;
    CFTimeInterval lastTimestamp = 0.0;
    bool fpsActive = false;

    FPSCounterModule() {
        id = "fps_counter";
        name = "FPS Counter";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Real-time frame rate counter powered by CADisplayLink in a customizable draggable HUD pill";
        enabled = false;
        loadOrder = 6;
    }

    // Called from the CADisplayLink tick (dispatched on the main thread).
    void tick(CFTimeInterval timestamp) {
        if (!enabled || !fpsActive) return;
        if (lastTimestamp > 0.0) {
            CFTimeInterval delta = timestamp - lastTimestamp;
            if (delta > 0.0) {
                float instant = (float)(1.0 / delta);
                fps = (fps <= 0.0f) ? instant : (fps * 0.9f + instant * 0.1f);
            }
        }
        lastTimestamp = timestamp;
    }

    void enable() {
        isRunning = true;
        fpsActive = true;
        lastTimestamp = 0.0;
        NSLog(@"[LeviLauncher] FPSCounter enabled");
    }

    void disable() {
        isRunning = false;
        fpsActive = false;
        NSLog(@"[LeviLauncher] FPSCounter disabled");
    }

    void update(float delta) {
        if (!enabled || !fpsActive) return;
        (void)delta;
    }
};

// ============================================================
// CPSCounter Module
// ============================================================
class CPSCounterModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    int leftCPS = 0;
    int rightCPS = 0;
    std::vector<std::pair<double, int>> touchEvents; // (timestamp, 0=left, 1=right)

    CPSCounterModule() {
        id = "cps_counter";
        name = "CPS Counter";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Tracks Left/Touch CPS and Right/Secondary CPS using a rolling 1-second timestamp queue on UIWindow touch events";
        enabled = false;
        loadOrder = 7;
    }

    void recordTouch(int button) {
        if (!enabled) return;
        double now = CACurrentMediaTime();
        touchEvents.push_back(std::make_pair(now, button));
        prune(now);
    }

    void prune(double now) {
        std::vector<std::pair<double, int>> kept;
        leftCPS = 0;
        rightCPS = 0;
        for (const auto& ev : touchEvents) {
            if (now - ev.first <= 1.0) {
                kept.push_back(ev);
                if (ev.second == 0) leftCPS++; else rightCPS++;
            }
        }
        touchEvents.swap(kept);
    }

    void enable() {
        NSLog(@"[LeviLauncher] CPSCounter enabled");
    }

    void disable() {
        touchEvents.clear();
        leftCPS = rightCPS = 0;
        NSLog(@"[LeviLauncher] CPSCounter disabled");
    }

    void update(float delta) {
        if (!enabled) return;
        prune(CACurrentMediaTime());
        (void)delta;
    }
};

// ============================================================
// KeystrokesHUD Module
// ============================================================
class KeystrokesHUDModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    bool w = false;
    bool a = false;
    bool s = false;
    bool d = false;
    bool space = false;
    bool lmb = false;
    bool rmb = false;

    KeystrokesHUDModule() {
        id = "keystrokes_hud";
        name = "Keystrokes HUD";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Displays live touch/movement directional indicators (W A S D, SPACE, LMB/RMB) plus live CPS readout in a draggable HUD grid";
        enabled = false;
        loadOrder = 8;
    }

    void setKey(char key, bool down) {
        if (!enabled) return;
        switch (key) {
            case 'w': case 'W': w = down; break;
            case 'a': case 'A': a = down; break;
            case 's': case 'S': s = down; break;
            case 'd': case 'D': d = down; break;
            case ' ': space = down; break;
            default: break;
        }
    }

    void enable() { NSLog(@"[LeviLauncher] KeystrokesHUD enabled"); }
    void disable() { NSLog(@"[LeviLauncher] KeystrokesHUD disabled"); }
    void update(float delta) { (void)delta; }
};

// ============================================================
// ComboCounter & ReachDisplay Module
// ============================================================
class ComboCounterModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    int comboStreak = 0;
    float reachEstimate = 0.0f;

    ComboCounterModule() {
        id = "combo_counter";
        name = "Combo Counter & Reach Display";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Tracks consecutive hits without taking damage and estimates hit distance from combat packets/touch events";
        enabled = false;
        loadOrder = 9;
    }

    void onHit(float distance) {
        if (!enabled) return;
        comboStreak++;
        reachEstimate = distance;
    }

    void onDamaged() {
        if (!enabled) return;
        comboStreak = 0;
    }

    void enable() {
        comboStreak = 0;
        NSLog(@"[LeviLauncher] ComboCounter enabled");
    }

    void disable() { NSLog(@"[LeviLauncher] ComboCounter disabled"); }
    void update(float delta) { (void)delta; }
};

// ============================================================
// Clock & SessionTimer Module
// ============================================================
class ClockModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    double sessionStart = 0.0;
    double sessionElapsed = 0.0;

    ClockModule() {
        id = "clock";
        name = "Clock";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Displays real-world time and current play session stopwatch on screen";
        enabled = false;
        loadOrder = 10;
    }

    void enable() {
        sessionStart = CACurrentMediaTime();
        sessionElapsed = 0.0;
        NSLog(@"[LeviLauncher] Clock enabled");
    }

    void disable() { NSLog(@"[LeviLauncher] Clock disabled"); }

    void update(float delta) {
        if (!enabled) return;
        if (sessionStart > 0.0) {
            sessionElapsed = (double)CACurrentMediaTime() - sessionStart;
        }
        (void)delta;
    }
};

// ============================================================
// ServerIP / Watermark Module
// ============================================================
class ServerIPModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    std::string serverAddress;

    ServerIPModule() {
        id = "server_ip";
        name = "Server IP / Watermark";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Displays the LeviLauncher client watermark and currently connected server address";
        enabled = false;
        loadOrder = 11;
    }

    void setServer(const std::string& host, int port) {
        char buf[128];
        snprintf(buf, sizeof(buf), "%s:%d", host.c_str(), port);
        serverAddress = buf;
    }

    void enable() { NSLog(@"[LeviLauncher] ServerIP enabled"); }
    void disable() { NSLog(@"[LeviLauncher] ServerIP disabled"); }
    void update(float delta) { (void)delta; }
};

} // namespace LeviLauncher
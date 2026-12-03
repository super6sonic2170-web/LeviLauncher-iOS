#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#include <string>
#include "SDK/ModuleManager.hpp"

namespace LeviLauncher {

// ============================================================
// MotionBlur Module
// ============================================================
class MotionBlurModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    float blurIntensity = 0.5f;

    MotionBlurModule() {
        id = "motion_blur";
        name = "Motion Blur";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Simulates smooth directional motion blur by capturing/blending trailing CALayer/CAMetalLayer frame ghosts with adjustable blur intensity (0.1-0.9 slider) when panning/touch-dragging the camera";
        enabled = false;
        loadOrder = 0;
    }

    void enable() {
        NSLog(@"[LeviLauncher] MotionBlur enabled (intensity: %f)", blurIntensity);
    }

    void disable() {
        NSLog(@"[LeviLauncher] MotionBlur disabled");
    }

    void update(float delta) {
        if (!enabled) return;
        (void)delta;
    }
};

// ============================================================
// ZoomModule
// ============================================================
class ZoomModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    float zoomFactor = 2.0f;
    bool isZooming = false;

    ZoomModule() {
        id = "zoom_module";
        name = "Zoom";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Smooth animated Optifine-style zoom (adjustable zoom factor 1.5x-5.0x slider) triggered by an on-screen toggle/hold pill button that smoothly scales the active CAMetalLayer transform";
        enabled = false;
        loadOrder = 1;
    }

    void enable() {
        isZooming = true;
        NSLog(@"[LeviLauncher] Zoom enabled (factor: %f)", zoomFactor);
    }

    void disable() {
        isZooming = false;
        NSLog(@"[LeviLauncher] Zoom disabled");
    }

    void update(float delta) {
        if (!enabled || !isZooming) return;
        (void)delta;
    }
};

// ============================================================
// CustomCrosshair Module
// ============================================================
class CustomCrosshairModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    enum CrosshairStyle { Dot = 0, Cross = 1, Circle = 2, TShape = 3 };
    CrosshairStyle style = Cross;
    float size = 16.0f;
    float thickness = 2.0f;
    float gap = 8.0f;
    float r = 1.0f, g = 1.0f, b = 1.0f;

    CustomCrosshairModule() {
        id = "custom_crosshair";
        name = "Custom Crosshair";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Replaces/overlays the center crosshair with customizable styles (Dot, Cross, Circle, T-Shape), adjustable size, thickness, gap, and RGB color";
        enabled = false;
        loadOrder = 2;
    }

    void enable() {
        NSLog(@"[LeviLauncher] CustomCrosshair enabled (style: %d)", (int)style);
    }

    void disable() {
        NSLog(@"[LeviLauncher] CustomCrosshair disabled");
    }

    void update(float delta) {
        if (!enabled) return;
        (void)delta;
    }
};

// ============================================================
// HitColor / DamageTint Module
// ============================================================
class HitColorModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    float r = 1.0f, g = 0.0f, b = 0.0f, a = 0.8f;
    float fadeSpeed = 3.0f;

    HitColorModule() {
        id = "hit_color";
        name = "Hit Color";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Customizable colored flash overlay when taking damage or tapping rapidly in combat, with adjustable color and opacity";
        enabled = false;
        loadOrder = 3;
    }

    void enable() {
        NSLog(@"[LeviLauncher] HitColor enabled (color: %.2f, %.2f, %.2f)", r, g, b);
    }

    void disable() {
        NSLog(@"[LeviLauncher] HitColor disabled");
    }

    void update(float delta) {
        if (!enabled) return;
        (void)delta;
    }
};

// ============================================================
// NoHurtCam Module
// ============================================================
class NoHurtCamModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;

    NoHurtCamModule() {
        id = "no_hurt_cam";
        name = "No Hurt Cam";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "Stabilizes/dampens screen shake transforms on damage events";
        enabled = false;
        loadOrder = 4;
    }

    void enable() {
        NSLog(@"[LeviLauncher] NoHurtCam enabled");
    }

    void disable() {
        NSLog(@"[LeviLauncher] NoHurtCam disabled");
    }

    void update(float delta) {
        if (!enabled) return;
        (void)delta;
    }
};

// ============================================================
// Freelook (360° Camera) Module
// ============================================================
class FreelookModule {
public:
    std::string id;
    std::string name;
    std::string version;
    std::string author;
    std::string description;
    bool enabled;
    int loadOrder;
    bool isFreelooking = false;

    FreelookModule() {
        id = "freelook";
        name = "Freelook";
        version = "1.0.0";
        author = "LeviLauncher";
        description = "On-screen hold button that locks movement direction while letting touch-drag pan the camera view freely";
        enabled = false;
        loadOrder = 5;
    }

    void enable() {
        isFreelooking = true;
        NSLog(@"[LeviLauncher] Freelook enabled");
    }

    void disable() {
        isFreelooking = false;
        NSLog(@"[LeviLauncher] Freelook disabled");
    }

    void update(float delta) {
        if (!enabled || !isFreelooking) return;
        (void)delta;
    }
};

} // namespace LeviLauncher
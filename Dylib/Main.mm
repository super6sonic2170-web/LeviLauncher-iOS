#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#include "SDK/ModuleManager.hpp"
#import "UI/LeviModMenu.h"

static UIWindow *getLeviKeyWindow() {
    for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive) {
            for (UIWindow *window in scene.windows) {
                if (window.isKeyWindow) {
                    return window;
                }
            }
            if (scene.windows.firstObject) {
                return scene.windows.firstObject;
            }
        }
    }
    for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            for (UIWindow *window in scene.windows) {
                if (window.isKeyWindow) {
                    return window;
                }
            }
            if (scene.windows.firstObject) {
                return scene.windows.firstObject;
            }
        }
    }
    return nil;
}

__attribute__((constructor)) static void leviModMenuEntry() {
    NSLog(@"[LeviLauncher] LeviModMenu.dylib loaded into process!");
    LeviLauncher::SDKBridge::initDefaults();

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        Class controllerClass = NSClassFromString(@"LeviModMenuController");
        if (!controllerClass) {
            controllerClass = [LeviModMenuController class];
        }
        if (controllerClass) {
            UIViewController *vc = [[controllerClass alloc] init];
            UIWindow *keyWindow = getLeviKeyWindow();
            if (keyWindow && keyWindow.rootViewController) {
                [keyWindow.rootViewController addChildViewController:vc];
                [vc didMoveToParentViewController:keyWindow.rootViewController];
            }
            NSLog(@"[LeviLauncher] LeviModMenu UI successfully initialized.");
        }
    });
}

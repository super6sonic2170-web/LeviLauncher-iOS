#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#include "SDK/ModuleManager.hpp"

__attribute__((constructor)) static void leviModMenuEntry() {
    NSLog(@"[LeviLauncher] LeviModMenu.dylib loaded into process!");
    LeviLauncher::SDKBridge::initDefaults();

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        Class controllerClass = NSClassFromString(@"LeviModMenuController");
        if (!controllerClass) {
            // Controller defined in LeviModMenu.mm
            controllerClass = [LeviModMenuController class];
        }
        if (controllerClass) {
            UIViewController *vc = [[controllerClass alloc] init];
            UIWindow *keyWindow = [UIApplication sharedKeyWindow];
            if (keyWindow && keyWindow.rootViewController) {
                [keyWindow.rootViewController addChildViewController:vc];
                [vc didMoveToParentViewController:keyWindow.rootViewController];
            }
            NSLog(@"[LeviLauncher] LeviModMenu UI successfully initialized.");
        }
    });
}

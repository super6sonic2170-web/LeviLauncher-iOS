#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <Metal/Metal.h>
#import <mach/mach.h>
#include <malloc/malloc.h>

@interface LeviBoostEngine : NSObject
+sharedInstance;
- (void)startMemoryGuard;
@end

@implementation LeviBoostEngine

+ (instancetype)sharedInstance {
    static LeviBoostEngine *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[LeviBoostEngine alloc] init];
    });
    return sharedInstance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        [self startMemoryGuard];
        NSLog(@"[LeviBoost] Initialized CADisplayLink frame-pacing & Jetsam memory guard.");
    }
    return self;
}

- (void)startMemoryGuard {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_BACKGROUND, 0), ^{
        // CADisplayLink setup for frame pacing
        CADisplayLink *displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(onFrame:)];
        [displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSDefaultRunLoopMode];
        displayLink.preferredFrameRateRange = CAFrameRateRangeMake(60, 120, 120);

        while (true) {
            struct mach_task_basic_info info;
            mach_msg_type_number_t size = MACH_TASK_BASIC_INFO_COUNT;
            kern_return_t kerr = task_info(mach_task_self(), MACH_TASK_BASIC_INFO, (task_info_t)&info, &size);
            if (kerr == KERN_SUCCESS) {
                // Check physical footprint and trigger memory pressure relief if footprint > 1.2GB
                if (info.resident_size > 1200 * 1024 * 1024) {
                    NSLog(@"[LeviBoost] High memory footprint detected (%lu MB). Triggering memory pressure relief.", (unsigned long)(info.resident_size / 1024 / 1024));
                    malloc_zone_pressure_relief(NULL, 0);
                }
            }
            sleep(10);
        }
    });
}

- (void)onFrame:(CADisplayLink *)link {
    // Sync frame pacing logic if needed
}
@end

__attribute__((constructor)) void leviboost_constructor() {
    NSLog(@"[LeviBoost] Dylib loaded into memory.");
    [LeviBoostEngine sharedInstance];
}

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <Metal/Metal.h>
#import <QuartzCore/QuartzCore.h>
#import <mach/mach.h>
#import <malloc/malloc.h>

// MARK: - LeviBoost C++ / Objective-C++ Performance Engine for Minecraft Bedrock iOS
// Provides 60/120Hz CADisplayLink frame pacing, Jetsam memory guard (malloc_zone_pressure_relief),
// MTL_HUD_ENABLED debugging, and RenderDragon feature flags.

@interface LeviBoostEngine : NSObject
+ (instancetype)sharedInstance;
- (void)initializeBoosts;
- (void)setTargetFramerate:(NSInteger)fps;
- (void)triggerMemoryPressureRelief;
- (void)enableMetalHUD:(BOOL)enabled;
@end

@implementation LeviBoostEngine {
    CADisplayLink *_displayLink;
    NSInteger _targetFPS;
    BOOL _hudEnabled;
}

+ (instancetype)sharedInstance {
    static LeviBoostEngine *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[LeviBoostEngine alloc] init];
    });
    return sharedInstance;
}

@interface LeviBoost : NSObject {
    CADisplayLink *_displayLink;
    NSInteger _targetFPS;
}
@end

@implementation LeviBoost

- instancetype)init {
    self = [super init];
    if (self) {
        _targetFPS = 120; // Default to high refresh rate
        _hudEnabled = NO;
    }
    return self;
}

- (void)initializeBoosts {
    NSLog(@"[LeviBoost] Initializing C++ performance optimizations for Minecraft Bedrock...");

    // 1. Configure RenderDragon & Metal Performance Flags
    setenv("MTL_HUD_ENABLED", "0", 1);
    setenv("RenderDragon_EnableAsyncPipelineCompile", "1", 1);
    setenv("RenderDragon_MaxThreadCount", "4", 1);
    setenv("RenderDragon_UseUnifiedMemory", "1", 1);

    // 2. Setup CADisplayLink frame pacing for 60/120Hz Promotion displays
    dispatch_async(dispatch_get_main_queue(), ^{
        [self setupDisplayLink];
    });

    // 3. Periodic memory pressure relief timer (Jetsam guard)
    [NSTimer scheduledTimerWithTimeInterval:30.0 repeats:YES block:^(NSTimer * _Nonnull timer) {
        [self triggerMemoryPressureRelief];
    }];

    NSLog(@"[LeviBoost] Performance engine successfully initialized.");
}

- (void)setupDisplayLink {
    if (_displayLink) {
        [_displayLink invalidate];
        _displayLink = nil;
    }

    _displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(onDisplayLinkTick:)];

    // Configure preferred frame rate range for iOS 15+ ProMotion (60 - 120 FPS)
    if (@available(iOS 15.0, *)) {
        _displayLink.preferredFrameRateRange = CAFrameRateRangeMake(60, 120, 120);
    } else {
        _displayLink.frameInterval = 1;
    }

    [_displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (void)onDisplayLinkTick:(CADisplayLink *)sender {
    // Frame pacing sync hook for RenderDragon
}

- (void)setTargetFramerate:(NSInteger)fps {
    _targetFPS = fps;
    if (@available(iOS 15.0, *)) {
        CGFloat minFPS = (fps <= 60) ? 60 : 60;
        CGFloat maxFPS = (CGFloat)fps;
        _displayLink.preferredFrameRateRange = CAFrameRateRangeMake(minFPS, maxFPS, maxFPS);
    }
    NSLog(@"[LeviBoost] Target framerate set to %ld FPS", (long)fps);
}

- (void)triggerMemoryPressureRelief {
    // Purge malloc heap zones to prevent Jetsam memory kills
    malloc_zone_pressure_relief(NULL, 0);

    // Purge URL cache and image caches
    [[NSURLCache sharedURLCache] removeAllCachedResponses];

    // Log memory usage
    struct task_basic_info info;
    mach_msg_type_number_t size = TASK_BASIC_INFO_COUNT;
    kern_return_t kerr = task_info(mach_task_self(), TASK_BASIC_INFO, (task_info_t)&info, &size);
    if (kerr == KERN_SUCCESS) {
        NSUInteger residentMB = info.resident_size / (1024 * 1024);
        NSLog(@"[LeviBoost] Memory pressure relief executed. Resident memory: %lu MB", (unsigned long)residentMB);
    }
}

- (void)enableMetalHUD:(BOOL)enabled {
    _hudEnabled = enabled;
    setenv("MTL_HUD_ENABLED", enabled ? "1" : "0", 1);
    NSLog(@"[LeviBoost] Metal HUD enabled: %s", enabled ? "YES" : "NO");
}

@end

// C-callable entry point for dylib injection loader
__attribute__((constructor)) static void levi_boost_entry(void) {
    NSLog(@"[LeviBoost] dylib injected into process.");
    [[LeviBoostEngine sharedInstance] initializeBoosts];
}

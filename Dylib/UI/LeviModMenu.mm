#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "SDK/ModuleManager.hpp"
#import "UI/LeviModMenu.h"

// MARK: - LeviLauncher Theme Colors (Dark Gray + Vibrant Green)

static inline UIColor *leviBackgroundPrimary() {
    return [UIColor colorWithRed:0x14/255.0f green:0x16/255.0f blue:0x19/255.0f alpha:1.0f];      // #141619
}
static inline UIColor *leviBackgroundElevated() {
    return [UIColor colorWithRed:0x1E/255.0f green:0x21/255.0f blue:0x26/255.0f alpha:1.0f];      // #1E2126
}
static inline UIColor *leviBackgroundTertiary() {
    return [UIColor colorWithRed:0x2A/255.0f green:0x2E/255.0f blue:0x35/255.0f alpha:1.0f];      // #2A2E35
}
static inline UIColor *leviGreenPrimary() {
    return [UIColor colorWithRed:0x22/255.0f green:0xC5/255.0f blue:0x5E/255.0f alpha:1.0f];      // #22C55E
}
static inline UIColor *leviGreenSecondary() {
    return [UIColor colorWithRed:0x16/255.0f green:0xA3/255.0f blue:0x4A/255.0f alpha:1.0f];      // #16A34A
}
static inline UIColor *leviGreenMuted() {
    return [UIColor colorWithRed:0x22/255.0f green:0xC5/255.0f blue:0x5E/255.0f alpha:0.15f];
}
static inline UIColor *leviGreenGlow() {
    return [UIColor colorWithRed:0x22/255.0f green:0xC5/255.0f blue:0x5E/255.0f alpha:0.4f];
}
static inline UIColor *leviTextPrimary() { return [UIColor whiteColor]; }
static inline UIColor *leviTextSecondary() { return [[UIColor whiteColor] colorWithAlphaComponent:0.7f]; }
static inline UIColor *leviTextMuted() { return [[UIColor whiteColor] colorWithAlphaComponent:0.4f]; }
static inline UIColor *leviTextOnGreen() { return [UIColor blackColor]; }
static inline UIColor *leviCardBorder() { return leviBackgroundTertiary(); }
static inline UIColor *leviDisabledGray() { return [UIColor colorWithRed:0x3A/255.0f green:0x3F/255.0f blue:0x47/255.0f alpha:1.0f]; }

// MARK: - Helper to get key window

static UIWindow *getLeviKeyWindow() {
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

// MARK: - LeviModMenuController Implementation

@implementation LeviModMenuController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.userInteractionEnabled = NO;

    // Listen for orientation changes to clamp floating button position
    [[UIDevice currentDevice] beginGeneratingDeviceOrientationNotifications];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(deviceOrientationDidChange:)
                                                 name:UIDeviceOrientationDidChangeNotification
                                               object:nil];

    // Load saved HUD position from NSUserDefaults
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    self.hudX = [defaults floatForKey:@"levi_mod_hud_x"];
    self.hudY = [defaults floatForKey:@"levi_mod_hud_y"];
    if (self.hudX == 0 && self.hudY == 0) {
        // Default position: bottom-right area (safe for Minecraft menu/pause screens)
        self.hudX = 50.0f;
        self.hudY = UIScreen.mainScreen.bounds.size.height - 150.0f;
    }

    // Create floating LeviLauncher button (Minecraft grass block style)
    self.floatingButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.floatingButton.frame = CGRectMake(self.hudX, self.hudY, 56, 56);
    self.floatingButton.backgroundColor = leviBackgroundElevated();
    self.floatingButton.layer.cornerRadius = 16; // Rounded square like a block
    self.floatingButton.layer.borderWidth = 2.0f;
    self.floatingButton.layer.borderColor = leviGreenPrimary().CGColor;
    self.floatingButton.layer.shadowColor = leviGreenGlow().CGColor;
    self.floatingButton.layer.shadowOffset = CGSizeMake(0, 4);
    self.floatingButton.layer.shadowOpacity = 0.3;
    self.floatingButton.layer.shadowRadius = 8;
    self.floatingButton.userInteractionEnabled = YES;

    // Grass block icon (green top with brown sides hint)
    UIImage *grassIcon = [self createGrassBlockIcon];
    [self.floatingButton setImage:grassIcon forState:UIControlStateNormal];
    self.floatingButton.imageView.contentMode = UIViewContentModeScaleAspectFit;
    self.floatingButton.imageEdgeInsets = UIEdgeInsetsMake(8, 8, 8, 8);

    [self.floatingButton addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];

    // Pan gesture for dragging floating button
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [self.floatingButton addGestureRecognizer:pan];

    // Long press for haptic feedback
    UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    longPress.minimumPressDuration = 0.3;
    [self.floatingButton addGestureRecognizer:longPress];

    // Attach floating button to key window (above Minecraft's UI)
    UIWindow *keyWindow = getLeviKeyWindow();
    [keyWindow addSubview:self.floatingButton];
    [keyWindow bringSubviewToFront:self.floatingButton];

    // Create Mod Menu Container
    CGFloat menuWidth = 320;
    CGFloat menuHeight = 520;
    CGFloat menuX = (UIScreen.mainScreen.bounds.size.width - menuWidth) / 2.0f;
    CGFloat menuY = (UIScreen.mainScreen.bounds.size.height - menuHeight) / 2.0f;

    self.menuContainerView = [[UIView alloc] initWithFrame:CGRectMake(menuX, menuY, menuWidth, menuHeight)];
    self.menuContainerView.backgroundColor = leviBackgroundElevated();
    self.menuContainerView.layer.cornerRadius = 16;
    self.menuContainerView.layer.borderWidth = 1.0;
    self.menuContainerView.layer.borderColor = leviCardBorder().CGColor;
    self.menuContainerView.layer.shadowColor = leviGreenGlow().CGColor;
    self.menuContainerView.layer.shadowOffset = CGSizeMake(0, 8);
    self.menuContainerView.layer.shadowOpacity = 0.2;
    self.menuContainerView.layer.shadowRadius = 16;
    self.menuContainerView.hidden = YES;
    self.menuContainerView.userInteractionEnabled = YES;

    // Add subtle green glow border
    CALayer *glowLayer = [CALayer layer];
    glowLayer.frame = self.menuContainerView.bounds;
    glowLayer.cornerRadius = 16;
    glowLayer.borderWidth = 1.5;
    glowLayer.borderColor = leviGreenPrimary().CGColor;
    glowLayer.opacity = 0.3;
    [self.menuContainerView.layer insertSublayer:glowLayer atIndex:0];

    // Header
    UIView *headerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, menuWidth, 60)];
    headerView.backgroundColor = leviBackgroundPrimary();

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 12, menuWidth - 80, 36)];
    titleLabel.text = @"LeviLauncher Mod Menu";
    titleLabel.textColor = leviTextPrimary();
    titleLabel.font = [UIFont boldSystemFontOfSize:20];
    [headerView addSubview:titleLabel];

    // Version label
    UILabel *versionLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 40, menuWidth - 80, 16)];
    versionLabel.text = @"v1.0.0 • 3 Built-in + 19 Modules";
    versionLabel.textColor = leviGreenPrimary();
    versionLabel.font = [UIFont systemFontOfSize:11];
    [headerView addSubview:versionLabel];

    // Close button
    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    closeBtn.frame = CGRectMake(menuWidth - 50, 12, 36, 36);
    closeBtn.backgroundColor = leviBackgroundTertiary();
    closeBtn.layer.cornerRadius = 10;
    closeBtn.layer.borderWidth = 1;
    closeBtn.layer.borderColor = leviCardBorder().CGColor;
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    [closeBtn setTitleColor:leviTextSecondary() forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    [closeBtn addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
    [headerView addSubview:closeBtn];

    [self.menuContainerView addSubview:headerView];

    // Tabs segment control (LeviLauncher style)
    NSArray *tabItems = @[@"Visuals", @"HUD", @"Packet"];
    UISegmentedControl *segmentControl = [[UISegmentedControl alloc] initWithItems:tabItems];
    segmentControl.frame = CGRectMake(16, 70, menuWidth - 32, 36);
    segmentControl.selectedSegmentIndex = 0;
    segmentControl.selectedSegmentTintColor = leviGreenPrimary();
    [segmentControl setTitleTextAttributes:@{
        NSForegroundColorAttributeName: leviTextOnGreen(),
        NSFontAttributeName: [UIFont boldSystemFontOfSize:13]
    } forState:UIControlStateSelected];
    [segmentControl setTitleTextAttributes:@{
        NSForegroundColorAttributeName: leviTextSecondary(),
        NSFontAttributeName: [UIFont boldSystemFontOfSize:13]
    } forState:UIControlStateNormal];
    segmentControl.backgroundColor = leviBackgroundPrimary();
    segmentControl.layer.cornerRadius = 10;
    segmentControl.layer.borderWidth = 1;
    segmentControl.layer.borderColor = leviCardBorder().CGColor;
    segmentControl.layer.masksToBounds = YES;
    [segmentControl addTarget:self action:@selector(segmentChanged:) forControlEvents:UIControlEventValueChanged];
    [self.menuContainerView addSubview:segmentControl];

    // Module table view
    self.moduleTableView = [[UITableView alloc] initWithFrame:CGRectMake(16, 116, menuWidth - 32, menuHeight - 140) style:UITableViewStylePlain];
    self.moduleTableView.backgroundColor = [UIColor clearColor];
    self.moduleTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.moduleTableView.delegate = (id<UITableViewDelegate>)self;
    self.moduleTableView.dataSource = (id<UITableViewDataSource>)self;
    self.moduleTableView.showsVerticalScrollIndicator = NO;
    self.moduleTableView.contentInset = UIEdgeInsetsMake(0, 0, 16, 0);
    [self.menuContainerView addSubview:self.moduleTableView];

    [keyWindow addSubview:self.menuContainerView];
    [keyWindow bringSubviewToFront:self.menuContainerView];
}

- (UIImage *)createGrassBlockIcon {
    // Create a simple grass block icon (green top, brown sides)
    CGSize size = CGSizeMake(40, 40);
    UIGraphicsBeginImageContextWithOptions(size, NO, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();

    // Grass top (green)
    CGRect topRect = CGRectMake(0, 0, 40, 16);
    CGContextSetFillColorWithColor(ctx, leviGreenPrimary().CGColor);
    CGContextFillRect(ctx, topRect);

    // Dirt sides (brown)
    CGRect sideRect = CGRectMake(0, 16, 40, 24);
    UIColor *dirtColor = [UIColor colorWithRed:0x8B/255.0f green:0x5E/255.0f blue:0x3C/255.0f alpha:1.0f];
    CGContextSetFillColorWithColor(ctx, dirtColor.CGColor);
    CGContextFillRect(ctx, sideRect);

    // Subtle highlight on top edge
    CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:1 green:1 blue:1 alpha:0.2].CGColor);
    CGContextFillRect(ctx, CGRectMake(0, 0, 40, 2));

    UIImage *icon = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return icon;
}

- (void)handlePan:(UIPanGestureRecognizer *)gesture {
    UIWindow *keyWindow = getLeviKeyWindow();
    CGPoint translation = [gesture translationInView:keyWindow];
    CGPoint center = gesture.view.center;

    switch (gesture.state) {
        case UIGestureRecognizerStateChanged:
            gesture.view.center = CGPointMake(center.x + translation.x, center.y + translation.y);
            [gesture setTranslation:CGPointZero inView:keyWindow];
            break;
        case UIGestureRecognizerStateEnded: {
            [self clampButtonPosition];
            break;
        }
        default:
            break;
    }
}

- (void)clampButtonPosition {
    UIWindow *keyWindow = getLeviKeyWindow();
    if (!keyWindow) return;

    // Constrain to screen bounds (with margin for rounded button)
    CGFloat margin = 28.0f;
    CGFloat screenWidth = UIScreen.mainScreen.bounds.size.width;
    CGFloat screenHeight = UIScreen.mainScreen.bounds.size.height;
    CGFloat maxX = screenWidth - margin;
    CGFloat maxY = screenHeight - margin;
    CGFloat minX = margin;
    CGFloat minY = margin;

    self.hudX = MAX(minX, MIN(maxX, self.floatingButton.center.x));
    self.hudY = MAX(minY, MIN(maxY, self.floatingButton.center.y));
    self.floatingButton.center = CGPointMake(self.hudX, self.hudY);

    // Save HUD position to NSUserDefaults
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setFloat:self.hudX forKey:@"levi_mod_hud_x"];
    [defaults setFloat:self.hudY forKey:@"levi_mod_hud_y"];
    [defaults synchronize];

    // Haptic feedback on drop
    UIImpactFeedbackGenerator *generator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [generator impactOccurred];
}

- (void)deviceOrientationDidChange:(NSNotification *)notification {
    // Re-clamp floating button position after rotation
    dispatch_async(dispatch_get_main_queue(), ^{
        [self clampButtonPosition];

        // Also re-center the menu container if open
        if (self.isMenuOpen && self.menuContainerView) {
            CGFloat menuWidth = 320;
            CGFloat menuHeight = 520;
            CGFloat screenWidth = UIScreen.mainScreen.bounds.size.width;
            CGFloat screenHeight = UIScreen.mainScreen.bounds.size.height;
            CGFloat menuX = (screenWidth - menuWidth) / 2.0f;
            CGFloat menuY = (screenHeight - menuHeight) / 2.0f;
            self.menuContainerView.frame = CGRectMake(menuX, menuY, menuWidth, menuHeight);
        }
    });
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self
                                                    name:UIDeviceOrientationDidChangeNotification
                                                  object:nil];
    [[UIDevice currentDevice] endGeneratingDeviceOrientationNotifications];
    [super dealloc];
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        // Haptic feedback
        UIImpactFeedbackGenerator *generator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
        [generator impactOccurred];

        // Visual feedback - pulse animation
        [UIView animateWithDuration:0.1 animations:^{
            self.floatingButton.transform = CGAffineTransformMakeScale(0.9, 0.9);
        } completion:^(BOOL finished) {
            [UIView animateWithDuration:0.1 animations:^{
                self.floatingButton.transform = CGAffineTransformIdentity;
            }];
        }];
    }
}

- (void)segmentChanged:(UISegmentedControl *)sender {
    self.currentTab = sender.selectedSegmentIndex;
    [self.moduleTableView reloadData];

    // Haptic feedback on tab change
    UISelectionFeedbackGenerator *generator = [[UISelectionFeedbackGenerator alloc] init];
    [generator selectionChanged];
}

- (void)toggleMenu {
    self.isMenuOpen = !self.isMenuOpen;
    self.menuContainerView.hidden = !self.isMenuOpen;

    if (self.isMenuOpen) {
        [UIView animateWithDuration:0.25 delay:0 usingSpringWithDamping:0.8 initialSpringVelocity:0.5 options:0 animations:^{
            self.menuContainerView.alpha = 1.0;
            self.menuContainerView.transform = CGAffineTransformIdentity;
        } completion:nil];
        self.menuContainerView.alpha = 0.0;
        self.menuContainerView.transform = CGAffineTransformMakeScale(0.9, 0.9);
    } else {
        [UIView animateWithDuration:0.2 animations:^{
            self.menuContainerView.alpha = 0.0;
            self.menuContainerView.transform = CGAffineTransformMakeScale(0.9, 0.9);
        } completion:nil];
    }

    // Haptic feedback
    UIImpactFeedbackGenerator *generator = [[UIImpactFeedbackGenerator alloc] initWithStyle:self.isMenuOpen ? UIImpactFeedbackStyleMedium : UIImpactFeedbackStyleLight];
    [generator impactOccurred];

    [self.moduleTableView reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    auto &mods = LeviLauncher::ModuleManager::getInstance().getModules();
    int count = 0;
    for (size_t i = 0; i < mods.size(); ++i) {
        const auto &mod = mods[i];
        if (self.currentTab == 0 && mod.category == "Visuals") count++;
        else if (self.currentTab == 1 && mod.category == "HUD") count++;
        else if (self.currentTab == 2 && mod.category == "Packet / Utility") count++;
    }
    return count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cellId = @"ModCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cellId];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = leviTextPrimary();
        cell.textLabel.font = [UIFont boldSystemFontOfSize:16];
        cell.detailTextLabel.textColor = leviTextSecondary();
        cell.detailTextLabel.font = [UIFont systemFontOfSize:12];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;

        // Custom background for cell
        UIView *bgView = [[UIView alloc] initWithFrame:cell.bounds];
        bgView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        bgView.backgroundColor = leviBackgroundPrimary();
        bgView.layer.cornerRadius = 12;
        bgView.layer.borderWidth = 1;
        bgView.layer.borderColor = leviCardBorder().CGColor;
        cell.backgroundView = bgView;

        // Selected background
        UIView *selectedBg = [[UIView alloc] initWithFrame:cell.bounds];
        selectedBg.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        selectedBg.backgroundColor = leviGreenMuted();
        selectedBg.layer.cornerRadius = 12;
        selectedBg.layer.borderWidth = 1.5;
        selectedBg.layer.borderColor = leviGreenPrimary().CGColor;
        cell.selectedBackgroundView = selectedBg;
    }

    auto &mods = LeviLauncher::ModuleManager::getInstance().getModules();

    // Find the Nth module matching current tab
    int foundIdx = -1;
    int matchCount = 0;
    for (size_t i = 0; i < mods.size(); ++i) {
        const auto &mod = mods[i];
        bool match = false;
        if (self.currentTab == 0 && mod.category == "Visuals") match = true;
        else if (self.currentTab == 1 && mod.category == "HUD") match = true;
        else if (self.currentTab == 2 && mod.category == "Packet / Utility") match = true;

        if (match) {
            if (matchCount == indexPath.row) {
                foundIdx = (int)i;
                break;
            }
            matchCount++;
        }
    }

    if (foundIdx >= 0) {
        const auto &mod = mods[foundIdx];
        cell.textLabel.text = [NSString stringWithUTF8String:mod.name.c_str()];
        cell.detailTextLabel.text = [NSString stringWithUTF8String:mod.description.c_str()];

        // Create switch for toggle (LeviLauncher green style)
        UISwitch *sw = [[UISwitch alloc] init];
        sw.onTintColor = leviGreenPrimary();
        sw.thumbTintColor = leviTextOnGreen();
        sw.backgroundColor = leviBackgroundTertiary();
        sw.layer.cornerRadius = 16;
        sw.layer.masksToBounds = YES;
        [sw addTarget:self action:@selector(switchToggled:) forControlEvents:UIControlEventValueChanged];
        sw.tag = foundIdx;
        sw.on = mod.enabled;
        cell.accessoryView = sw;
    }

    return cell;
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 72;
}

- (void)switchToggled:(UISwitch *)sender {
    auto &mods = LeviLauncher::ModuleManager::getInstance().getModules();
    if (sender.tag < (int)mods.size()) {
        mods[sender.tag].enabled = sender.on;

        // Persist to NSUserDefaults (synced with SwiftUI)
        NSString *key = [NSString stringWithFormat:@"levi_mod_%s", mods[sender.tag].id.c_str()];
        [[NSUserDefaults standardUserDefaults] setBool:sender.on forKey:key];
        [[NSUserDefaults standardUserDefaults] synchronize];

        // Haptic feedback
        UIImpactFeedbackGenerator *generator = [[UIImpactFeedbackGenerator alloc] initWithStyle:sender.on ? UIImpactFeedbackStyleMedium : UIImpactFeedbackStyleLight];
        [generator impactOccurred];
    }
}

@end

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "SDK/ModuleManager.hpp"
#import "UI/LeviModMenu.h"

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

@implementation LeviModMenuController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.userInteractionEnabled = NO;

    // Load saved HUD position from NSUserDefaults
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    self.hudX = [defaults floatForKey:@"levi_mod_hud_x"];
    self.hudY = [defaults floatForKey:@"levi_mod_hud_y"];
    if (self.hudX == 0 && self.hudY == 0) {
        self.hudX = 100.0f;
        self.hudY = 80.0f;
    }

    // Create floating LeviLauncher button
    self.floatingButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.floatingButton.frame = CGRectMake(self.hudX, self.hudY, 56, 56);
    self.floatingButton.backgroundColor = [UIColor colorWithRed:0.1 green:0.6 blue:0.9 alpha:0.9];
    [self.floatingButton setTitle:@"Levi" forState:UIControlStateNormal];
    [self.floatingButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.floatingButton.titleLabel.font = [UIFont boldSystemFontOfSize:14];
    self.floatingButton.layer.cornerRadius = 28;
    self.floatingButton.layer.shadowColor = [[UIColor blackColor] CGColor];
    self.floatingButton.layer.shadowOffset = CGSizeMake(0, 4);
    self.floatingButton.layer.shadowOpacity = 0.3;
    self.floatingButton.layer.shadowRadius = 4;
    self.floatingButton.userInteractionEnabled = YES;

    [self.floatingButton addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];

    // Pan gesture for dragging floating button
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [self.floatingButton addGestureRecognizer:pan];

    // Attach floating button to key window
    UIWindow *keyWindow = getLeviKeyWindow();
    [keyWindow addSubview:self.floatingButton];

    // Create Mod Menu Container
    self.menuContainerView = [[UIView alloc] initWithFrame:CGRectMake(100, 80, 320, 520)];
    self.menuContainerView.backgroundColor = [UIColor colorWithRed:0.12 green:0.12 blue:0.15 alpha:0.95];
    self.menuContainerView.layer.cornerRadius = 16;
    self.menuContainerView.layer.borderWidth = 1.0;
    self.menuContainerView.layer.borderColor = [[UIColor colorWithRed:0.2 green:0.7 blue:1.0 alpha:0.5] CGColor];
    self.menuContainerView.hidden = YES;
    self.menuContainerView.userInteractionEnabled = YES;

    UILabel *titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 16, 288, 30)];
    titleLabel.text = @"LeviLauncher Mod Menu";
    titleLabel.textColor = [UIColor whiteColor];
    titleLabel.font = [UIFont boldSystemFontOfSize:18];
    [self.menuContainerView addSubview:titleLabel];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(274, 16, 30, 30);
    [closeBtn setTitle:@"✕" forState:UIControlStateNormal];
    [closeBtn setTitleColor:[UIColor lightGrayColor] forState:UIControlStateNormal];
    [closeBtn addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
    [self.menuContainerView addSubview:closeBtn];

    // Tabs segment control
    UISegmentedControl *segmentControl = [[UISegmentedControl alloc] initWithItems:@[@"Visuals", @"HUD", @"Packet / Utility"]];
    segmentControl.frame = CGRectMake(16, 52, 288, 30);
    segmentControl.selectedSegmentIndex = 0;
    [segmentControl addTarget:self action:@selector(segmentChanged:) forControlEvents:UIControlEventValueChanged];
    [self.menuContainerView addSubview:segmentControl];

    // Module table view
    self.moduleTableView = [[UITableView alloc] initWithFrame:CGRectMake(16, 92, 288, 400) style:UITableViewStylePlain];
    self.moduleTableView.backgroundColor = [UIColor clearColor];
    self.moduleTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.moduleTableView.delegate = (id<UITableViewDelegate>)self;
    self.moduleTableView.dataSource = (id<UITableViewDataSource>)self;
    [self.menuContainerView addSubview:self.moduleTableView];

    [keyWindow addSubview:self.menuContainerView];
}

- (void)handlePan:(UIPanGestureRecognizer *__nonnull)gesture {
    UIWindow *keyWindow = getLeviKeyWindow();
    CGPoint translation = [gesture translationInView:keyWindow];
    CGPoint center = gesture.view.center;

    switch (gesture.state) {
        case UIGestureRecognizerStateChanged:
            gesture.view.center = CGPointMake(center.x + translation.x, center.y + translation.y);
            [gesture setTranslation:CGPointZero inView:keyWindow];
            break;
        case UIGestureRecognizerStateEnded: {
            // Save HUD position to NSUserDefaults
            self.hudX = gesture.view.center.x;
            self.hudY = gesture.view.center.y;
            NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
            [defaults setFloat:self.hudX forKey:@"levi_mod_hud_x"];
            [defaults setFloat:self.hudY forKey:@"levi_mod_hud_y"];
            [defaults synchronize];
            break;
        }
        default:
            break;
    }
}

- (void)segmentChanged:(UISegmentedControl *)sender {
    self.currentTab = sender.selectedSegmentIndex;
    [self.moduleTableView reloadData];
}

- (void)toggleMenu {
    self.isMenuOpen = !self.isMenuOpen;
    self.menuContainerView.hidden = !self.isMenuOpen;
    [self.moduleTableView reloadData];
}

- (NSInteger)tableView:(UITableView *__nonnull)tableView numberOfRowsInSection:(NSInteger)section {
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

- (UITableViewCell *__nonnull)tableView:(UITableView *__nonnull)tableView cellForRowAtIndexPath:(NSIndexPath *__nonnull)indexPath {
    static NSString *cellId = @"ModCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cellId];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.detailTextLabel.textColor = [UIColor lightGrayColor];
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

        // Create switch for toggle
        UISwitch *sw = [[UISwitch alloc] init];
        [sw addTarget:self action:@selector(switchToggled:) forControlEvents:UIControlEventValueChanged];
        sw.tag = foundIdx;
        sw.on = mod.enabled;
        cell.accessoryView = sw;
    }

    return cell;
}

- (void)switchToggled:(UISwitch *__nonnull)sender {
    auto &mods = LeviLauncher::ModuleManager::getInstance().getModules();
    if (sender.tag < (int)mods.size()) {
        mods[sender.tag].enabled = sender.on;
        // Persist to NSUserDefaults
        NSString *key = [NSString stringWithFormat:@"levi_mod_%s", mods[sender.tag].id.c_str()];
        [[NSUserDefaults standardUserDefaults] setBool:sender.on forKey:key];
    }
}

@end
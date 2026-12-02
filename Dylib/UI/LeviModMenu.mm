#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#include "SDK/ModuleManager.hpp"

@interface LeviModMenuController : UIViewController
@property (nonatomic, strong) UIButton *floatingButton;
@property (nonatomic, strong) UIView *menuContainerView;
@property (nonatomic, strong) UITableView *moduleTableView;
@property (nonatomic, assign) BOOL isMenuOpen;
@end

@implementation LeviModMenuController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.userInteractionEnabled = NO;

    // Create floating LeviLauncher button
    self.floatingButton = [UIButton buttonWithType:UIButtonTypeCustom];
    self.floatingButton.frame = CGRectMake(20, 100, 56, 56);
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

    // Add pan gesture for dragging floating button
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [self.floatingButton addGestureRecognizer:pan];

    // Attach floating button to key window
    UIWindow *keyWindow = [UIApplication sharedKeyWindow];
    [keyWindow addSubview:self.floatingButton];

    // Create Mod Menu Container
    self.menuContainerView = [[UIView alloc] initWithFrame:CGRectMake(100, 80, 320, 400)];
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

    // Table view for modules
    self.moduleTableView = [[UITableView alloc] initWithFrame:CGRectMake(16, 60, 288, 324) style:UITableViewStylePlain];
    self.moduleTableView.backgroundColor = [UIColor clearColor];
    self.moduleTableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.moduleTableView.delegate = (id<UITableViewDelegate>)self;
    self.moduleTableView.dataSource = (id<UITableViewDataSource>)self;
    [self.menuContainerView addSubview:self.moduleTableView];

    [keyWindow addSubview:self.menuContainerView];
}

- (void)handlePan:(UIPanGestureRecognizer *__nonnull)gesture {
    UIWindow *keyWindow = [UIApplication sharedKeyWindow];
    CGPoint translation = [gesture translationInView:keyWindow];
    CGPoint center = gesture.view.center;
    gesture.view.center = CGPointMake(center.x + translation.x, center.y + translation.y);
    [gesture setTranslation:CGPointZero inView:keyWindow];
}

- (void)toggleMenu {
    self.isMenuOpen = !self.isMenuOpen;
    self.menuContainerView.hidden = !self.isMenuOpen;
    [self.moduleTableView reloadData];
}

- (NSInteger)tableView:(UITableView *__nonnull)tableView numberOfRowsInSection:(NSInteger)section {
    return LeviLauncher::ModuleManager::getInstance().getModules().size();
}

- (UITableViewCell *__nonnull)tableView:(UITableView *__nonnull)tableView cellForRowAtIndexPath:(NSIndexPath *__nonnull)indexPath {
    static NSString *cellId = @"ModCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cellId];
        cell.backgroundColor = [UIColor clearColor];
        cell.textLabel.textColor = [UIColor whiteColor];
        cell.detailTextLabel.textColor = [UIColor lightGrayColor];

        UISwitch *sw = [[UISwitch alloc] init];
        [sw addTarget:self action:@selector(switchToggled:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
    }

    auto &mods = LeviLauncher::ModuleManager::getInstance().getModules();
    auto &mod = mods[indexPath.row];

    cell.textLabel.text = [NSString stringWithUTF8String:mod.name.c_str()];
    cell.detailTextLabel.text = [NSString stringWithUTF8String:mod.description.c_str()];

    UISwitch *sw = (UISwitch *)cell.accessoryView;
    sw.tag = indexPath.row;
    sw.on = mod.enabled;

    return cell;
}

- (void)switchToggled:(UISwitch *__nonnull)sender {
    auto &mods = LeviLauncher::ModuleManager::getInstance().getModules();
    if (sender.tag < mods.size()) {
        mods[sender.tag].enabled = sender.on;
        // Persist to NSUserDefaults
        NSString *key = [NSString stringWithFormat:@"levi_mod_%s", mods[sender.tag].id.c_str()];
        [[NSUserDefaults standardUserDefaults] setBool:sender.on forKey:key];
    }
}

@end

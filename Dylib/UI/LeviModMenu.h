#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

@interface LeviModMenuController : UIViewController
@property (nonatomic, strong) UIButton *floatingButton;
@property (nonatomic, strong) UIView *menuContainerView;
@property (nonatomic, strong) UITableView *moduleTableView;
@property (nonatomic, assign) BOOL isMenuOpen;
@property (nonatomic, assign) CGFloat hudX;
@property (nonatomic, assign) CGFloat hudY;
@property (nonatomic, assign) int currentTab;
@end

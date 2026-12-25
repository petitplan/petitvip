#import "Menu.h"
#import "ESPView.h"

PetitConfig g_Config;

@interface PetitMenuController ()
@property (nonatomic, strong) UIVisualEffectView *menuView;
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) UIView *logContainer;
@property (nonatomic, strong) UILabel *logLabel;
@property (nonatomic, strong) NSMutableArray<NSString *> *logs;
@property (nonatomic, strong) ESPView *espView;
@end

@implementation PetitMenuController

+ (instancetype)shared {
    static PetitMenuController *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[PetitMenuController alloc] init];
        instance.logs = [NSMutableArray array];
    });
    return instance;
}

- (UIWindow *)keyWindow {
    for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive) {
            for (UIWindow *w in scene.windows) {
                if (w.isKeyWindow) return w;
            }
        }
    }
    return [UIApplication sharedApplication].windows.firstObject;
}

- (void)setup {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *win = [self keyWindow];
        if (!win) return;

        // ESP Overlay
        self.espView = [[ESPView alloc] initWithFrame:win.bounds];
        [win addSubview:self.espView];

        // Floating Toggle Pill
        self.toggleButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.toggleButton.frame = CGRectMake(20, 60, 44, 44);
        self.toggleButton.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.55];
        self.toggleButton.layer.cornerRadius = 22;
        self.toggleButton.layer.borderWidth = 0.8;
        self.toggleButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;
        [self.toggleButton setTitle:@"PV" forState:UIControlStateNormal];
        [self.toggleButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        self.toggleButton.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        [self.toggleButton addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
        [self.toggleButton addGestureRecognizer:pan];
        [win addSubview:self.toggleButton];

        // Frosted Glass Transparent Menu
        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
        self.menuView = [[UIVisualEffectView alloc] initWithEffect:blur];
        self.menuView.frame = CGRectMake(74, 60, 260, 380);
        self.menuView.layer.cornerRadius = 16;
        self.menuView.clipsToBounds = YES;
        self.menuView.layer.borderWidth = 0.6;
        self.menuView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
        [win addSubview:self.menuView];

        UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:self.menuView.bounds];
        scroll.contentSize = CGSizeMake(260, 560);
        [self.menuView.contentView addSubview:scroll];

        UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(14, 12, 232, 22)];
        title.text = @"PetitVIP";
        title.textColor = [UIColor colorWithWhite:0.96 alpha:0.95];
        title.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
        [scroll addSubview:title];

        CGFloat y = 44;
        y = [self addSwitch:@"ESP Master" y:y tag:100 inView:scroll];
        y = [self addSwitch:@"ESP Fish" y:y tag:101 inView:scroll];
        y = [self addSwitch:@"ESP Bug" y:y tag:102 inView:scroll];
        y = [self addSwitch:@"ESP Tree" y:y tag:103 inView:scroll];
        y = [self addSwitch:@"ESP Rock" y:y tag:104 inView:scroll];
        y = [self addSwitch:@"Auto Fish" y:y tag:200 inView:scroll];
        y = [self addSwitch:@"Auto Catch Bug" y:y tag:201 inView:scroll];
        y = [self addSwitch:@"Auto Mine Rock" y:y tag:202 inView:scroll];
        y = [self addSwitch:@"Auto Shake Tree" y:y tag:203 inView:scroll];
        y = [self addSwitch:@"Auto Eat/Drink" y:y tag:204 inView:scroll];
        y = [self addSwitch:@"Show Mini Log" y:y tag:300 inView:scroll];

        // Teleport Button
        UIButton *tpTree = [UIButton buttonWithType:UIButtonTypeSystem];
        tpTree.frame = CGRectMake(14, y + 6, 232, 32);
        tpTree.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
        tpTree.layer.cornerRadius = 8;
        [tpTree setTitle:@"Teleport Nearest Tree" forState:UIControlStateNormal];
        [tpTree setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        tpTree.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
        [tpTree addTarget:self action:@selector(teleportTreeTapped) forControlEvents:UIControlEventTouchUpInside];
        [scroll addSubview:tpTree];

        // Compact Mini Log
        self.logContainer = [[UIView alloc] initWithFrame:CGRectMake(14, win.bounds.size.height - 110, 230, 80)];
        self.logContainer.backgroundColor = [UIColor colorWithWhite:0.05 alpha:0.45];
        self.logContainer.layer.cornerRadius = 10;
        self.logContainer.userInteractionEnabled = NO;
        [win addSubview:self.logContainer];

        self.logLabel = [[UILabel alloc] initWithFrame:CGRectInset(self.logContainer.bounds, 8, 6)];
        self.logLabel.numberOfLines = 4;
        self.logLabel.font = [UIFont monospacedSystemFontOfSize:10 weight:UIFontWeightRegular];
        self.logLabel.textColor = [UIColor colorWithWhite:0.92 alpha:0.9];
        self.logLabel.text = @"[PetitVIP] Ready";
        [self.logContainer addSubview:self.logLabel];
    });
}

- (CGFloat)addSwitch:(NSString *)title y:(CGFloat)y tag:(NSInteger)tag inView:(UIView *)view {
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, 170, 28)];
    lbl.text = title;
    lbl.textColor = [UIColor colorWithWhite:0.9 alpha:0.9];
    lbl.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    [view addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(195, y - 2, 0, 0)];
    sw.transform = CGAffineTransformMakeScale(0.75, 0.75);
    sw.tag = tag;
    sw.onTintColor = [UIColor colorWithWhite:0.85 alpha:0.65];
    [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    [view addSubview:sw];
    return y + 34;
}

- (void)switchChanged:(UISwitch *)sender {
    bool on = sender.isOn;
    switch (sender.tag) {
        case 100: g_Config.espEnabled = on; break;
        case 101: g_Config.espFish = on; break;
        case 102: g_Config.espBug = on; break;
        case 103: g_Config.espTree = on; break;
        case 104: g_Config.espRock = on; break;
        case 200: g_Config.autoFish = on; [self addLog:on ? @"Auto Fish: ON" : @"Auto Fish: OFF"]; break;
        case 201: g_Config.autoCatchBug = on; [self addLog:on ? @"Auto Bug: ON" : @"Auto Bug: OFF"]; break;
        case 202: g_Config.autoMineRock = on; [self addLog:on ? @"Auto Mine: ON" : @"Auto Mine: OFF"]; break;
        case 203: g_Config.autoShakeTree = on; [self addLog:on ? @"Auto Tree: ON" : @"Auto Tree: OFF"]; break;
        case 204: g_Config.autoEatDrink = on; [self addLog:on ? @"Auto Eat: ON" : @"Auto Eat: OFF"]; break;
        case 300: g_Config.showMiniLog = on; self.logContainer.hidden = !on; break;
    }
}

- (void)teleportTreeTapped {
    [self addLog:@"Teleporting to nearest tree..."];
}

- (void)toggleMenu {
    g_Config.menuVisible = !g_Config.menuVisible;
    self.menuView.hidden = !g_Config.menuVisible;
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    CGPoint delta = [pan translationInView:pan.view.superview];
    pan.view.center = CGPointMake(pan.view.center.x + delta.x, pan.view.center.y + delta.y);
    [pan setTranslation:CGPointZero inView:pan.view.superview];
}

- (void)addLog:(NSString *)message {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.logs addObject:message];
        if (self.logs.count > 4) [self.logs removeObjectAtIndex:0];
        self.logLabel.text = [self.logs componentsJoinedByString:@"\n"];
    });
}

@end

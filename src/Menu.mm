#import "Menu.h"
#import "ESPView.h"
#import "GameAPI.h"

VinConfig g_Config;

@interface VinCuteMenuController ()
@property (nonatomic, strong) UIVisualEffectView *menuView;
@property (nonatomic, strong) UIButton *toggleButton;
@property (nonatomic, strong) UIVisualEffectView *logContainer;
@property (nonatomic, strong) UILabel *logLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) NSMutableArray<NSString *> *logs;
@property (nonatomic, strong) ESPView *espView;
@property (nonatomic, strong) UISegmentedControl *tabs;
@property (nonatomic, strong) NSArray<UIScrollView *> *tabPages;
@end

@implementation VinCuteMenuController

+ (instancetype)shared {
    static VinCuteMenuController *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[VinCuteMenuController alloc] init];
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
            if (scene.windows.firstObject) return scene.windows.firstObject;
        }
    }
    return [UIApplication sharedApplication].windows.firstObject;
}

- (void)setup {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.menuView) return;
        UIWindow *win = [self keyWindow];
        if (!win) return;

        // 1. ESP Overlay
        self.espView = [[ESPView alloc] initWithFrame:win.bounds];
        [win addSubview:self.espView];

        // 2. Draggable Translucent Toggle Pill ("VC")
        self.toggleButton = [UIButton buttonWithType:UIButtonTypeSystem];
        self.toggleButton.frame = CGRectMake(16, 54, 40, 40);
        self.toggleButton.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.52];
        self.toggleButton.layer.cornerRadius = 20;
        self.toggleButton.layer.borderWidth = 0.6;
        self.toggleButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
        [self.toggleButton setTitle:@"VC" forState:UIControlStateNormal];
        [self.toggleButton setTitleColor:[UIColor colorWithWhite:0.95 alpha:0.92] forState:UIControlStateNormal];
        self.toggleButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
        [self.toggleButton addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];

        UIPanGestureRecognizer *pillPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
        [self.toggleButton addGestureRecognizer:pillPan];
        [win addSubview:self.toggleButton];

        // 3. Clean iOS Frosted Glass Menu (no glow, no neon)
        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
        self.menuView = [[UIVisualEffectView alloc] initWithEffect:blur];
        self.menuView.frame = CGRectMake(64, 54, 282, 370);
        self.menuView.layer.cornerRadius = 16;
        self.menuView.clipsToBounds = YES;
        self.menuView.layer.borderWidth = 0.6;
        self.menuView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.15].CGColor;
        [win addSubview:self.menuView];

        UIView *content = self.menuView.contentView;
        content.backgroundColor = [UIColor colorWithWhite:0.05 alpha:0.18];

        // Draggable Header
        UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 282, 42)];
        UIPanGestureRecognizer *menuPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleMenuPan:)];
        [header addGestureRecognizer:menuPan];
        [content addSubview:header];

        UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(14, 7, 140, 18)];
        title.text = @"Vin Cute";
        title.textColor = [UIColor colorWithWhite:0.96 alpha:0.95];
        title.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
        [header addSubview:title];

        self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(14, 25, 224, 13)];
        self.statusLabel.text = @"Stamina: --/--  |  Ent: 0";
        self.statusLabel.textColor = [UIColor colorWithWhite:0.75 alpha:0.80];
        self.statusLabel.font = [UIFont monospacedDigitSystemFontOfSize:10 weight:UIFontWeightRegular];
        [header addSubview:self.statusLabel];

        UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        closeBtn.frame = CGRectMake(246, 8, 26, 24);
        [closeBtn setTitle:@"×" forState:UIControlStateNormal];
        [closeBtn setTitleColor:[UIColor colorWithWhite:0.85 alpha:0.85] forState:UIControlStateNormal];
        closeBtn.titleLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightRegular];
        [closeBtn addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
        [header addSubview:closeBtn];

        // Segmented Tabs
        self.tabs = [[UISegmentedControl alloc] initWithItems:@[@"Auto", @"ESP", @"Tele", @"Misc"]];
        self.tabs.frame = CGRectMake(12, 46, 258, 26);
        self.tabs.selectedSegmentIndex = 0;
        self.tabs.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
        self.tabs.selectedSegmentTintColor = [UIColor colorWithWhite:1.0 alpha:0.20];
        [self.tabs setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor colorWithWhite:0.80 alpha:0.85], NSFontAttributeName: [UIFont systemFontOfSize:11 weight:UIFontWeightMedium]} forState:UIControlStateNormal];
        [self.tabs setTitleTextAttributes:@{NSForegroundColorAttributeName: [UIColor whiteColor], NSFontAttributeName: [UIFont systemFontOfSize:11 weight:UIFontWeightSemibold]} forState:UIControlStateSelected];
        [self.tabs addTarget:self action:@selector(tabChanged) forControlEvents:UIControlEventValueChanged];
        [content addSubview:self.tabs];

        CGRect pageFrame = CGRectMake(0, 78, 282, 292);
        UIScrollView *autoPage = [[UIScrollView alloc] initWithFrame:pageFrame];
        UIScrollView *espPage  = [[UIScrollView alloc] initWithFrame:pageFrame];
        UIScrollView *telePage = [[UIScrollView alloc] initWithFrame:pageFrame];
        UIScrollView *miscPage = [[UIScrollView alloc] initWithFrame:pageFrame];
        espPage.hidden = YES; telePage.hidden = YES; miscPage.hidden = YES;
        self.tabPages = @[autoPage, espPage, telePage, miscPage];
        for (UIScrollView *p in self.tabPages) [content addSubview:p];

        // --- AUTO TAB ---
        CGFloat y = 6;
        y = [self addSwitch:@"Auto Câu Cá (Ko Cần)" on:g_Config.autoFishNoCast y:y tag:200 inView:autoPage];
        y = [self addSwitch:@"Auto Bắt Bọ"          on:g_Config.autoCatchBug y:y tag:201 inView:autoPage];
        y = [self addSwitch:@"Auto Bắt Hải Sản"     on:g_Config.autoCatchSeafood y:y tag:202 inView:autoPage];
        y = [self addSwitch:@"Auto Đập Đá"          on:g_Config.autoMineRock y:y tag:203 inView:autoPage];
        y = [self addSwitch:@"Auto Rung Cây"        on:g_Config.autoShakeTree y:y tag:204 inView:autoPage];
        y = [self addSwitch:@"Auto Chặt Cây"        on:g_Config.autoChopTree y:y tag:205 inView:autoPage];
        y = [self addSwitch:@"Auto Thu Hoạch"       on:g_Config.autoHarvestCrop y:y tag:206 inView:autoPage];
        y = [self addSwitch:@"Auto Nhặt Đồ / Nấm"   on:g_Config.autoPickDrops y:y tag:207 inView:autoPage];
        y = [self addSwitch:@"Auto Ăn Uống"         on:g_Config.autoEatDrink y:y tag:208 inView:autoPage];
        y = [self addSlider:@"Độ Trễ Auto" val:g_Config.autoDelay min:0.10f max:3.0f unit:@"s" y:y tag:504 inView:autoPage];
        y = [self addSlider:@"Phạm Vi Auto" val:g_Config.autoRange min:4.0f max:40.0f unit:@"m" y:y tag:500 inView:autoPage];
        autoPage.contentSize = CGSizeMake(282, y + 12);

        // --- ESP TAB ---
        y = 6;
        y = [self addSwitch:@"Bật ESP Tổng"         on:g_Config.espEnabled y:y tag:100 inView:espPage];
        y = [self addSwitch:@"ESP Cá"               on:g_Config.espFish y:y tag:101 inView:espPage];
        y = [self addSwitch:@"ESP Bọ / Côn Trùng"   on:g_Config.espBug y:y tag:102 inView:espPage];
        y = [self addSwitch:@"ESP Hải Sản"          on:g_Config.espSeafood y:y tag:103 inView:espPage];
        y = [self addSwitch:@"ESP Cây"              on:g_Config.espTree y:y tag:104 inView:espPage];
        y = [self addSwitch:@"ESP Đá / Quặng"       on:g_Config.espRock y:y tag:105 inView:espPage];
        y = [self addSwitch:@"ESP Cây Trồng"        on:g_Config.espCrop y:y tag:106 inView:espPage];
        y = [self addSwitch:@"ESP Đồ Rơi / Nấm"     on:g_Config.espDrop y:y tag:107 inView:espPage];
        y = [self addSwitch:@"ESP NPC"              on:g_Config.espNPC y:y tag:108 inView:espPage];
        y = [self addSwitch:@"ESP Người Chơi"       on:g_Config.espPlayer y:y tag:109 inView:espPage];
        y = [self addSwitch:@"Hiện Khoảng Cách"     on:g_Config.espDistance y:y tag:110 inView:espPage];
        y = [self addSwitch:@"Đường Kẻ ESP"         on:g_Config.espTracers y:y tag:111 inView:espPage];
        y = [self addSlider:@"Tầm Xa ESP" val:g_Config.espMaxDistance min:20.0f max:200.0f unit:@"m" y:y tag:501 inView:espPage];
        espPage.contentSize = CGSizeMake(282, y + 12);

        // --- TELEPORT TAB ---
        y = 8;
        y = [self addButton:@"Tele Đến Cây Gần Nhất"     y:y tag:400 inView:telePage];
        y = [self addButton:@"Tele Đến Cá Gần Nhất"      y:y tag:401 inView:telePage];
        y = [self addButton:@"Tele Đến Bọ Gần Nhất"      y:y tag:402 inView:telePage];
        y = [self addButton:@"Tele Đến Hải Sản Gần Nhất" y:y tag:403 inView:telePage];
        y = [self addButton:@"Tele Đến Đá Gần Nhất"      y:y tag:404 inView:telePage];
        y = [self addButton:@"Tele Đến Nông Sản Gần Nhất" y:y tag:405 inView:telePage];
        y = [self addButton:@"Tele Đến Đồ Rơi Gần Nhất"  y:y tag:406 inView:telePage];
        y = [self addButton:@"Tele Đến NPC Gần Nhất"     y:y tag:407 inView:telePage];
        telePage.contentSize = CGSizeMake(282, y + 12);

        // --- MISC TAB ---
        y = 6;
        y = [self addSwitch:@"Hiện Mini Log" on:g_Config.showMiniLog y:y tag:300 inView:miscPage];
        y = [self addSlider:@"Tốc Độ Chạy" val:g_Config.speedMultiplier min:1.0f max:5.0f unit:@"x" y:y tag:502 inView:miscPage];
        y = [self addSlider:@"Tốc Độ Game" val:g_Config.gameTimeScale min:1.0f max:3.0f unit:@"x" y:y tag:503 inView:miscPage];
        y = [self addButton:@"Gỡ Kẹt (Unstuck)" y:y + 4 tag:450 inView:miscPage];
        miscPage.contentSize = CGSizeMake(282, y + 12);

        // 4. Compact Frosted Mini Log (small, clean, toggleable)
        UIBlurEffect *logBlur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
        self.logContainer = [[UIVisualEffectView alloc] initWithEffect:logBlur];
        self.logContainer.frame = CGRectMake(14, win.bounds.size.height - 78, 210, 62);
        self.logContainer.layer.cornerRadius = 10;
        self.logContainer.clipsToBounds = YES;
        self.logContainer.layer.borderWidth = 0.5;
        self.logContainer.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
        self.logContainer.userInteractionEnabled = NO;
        [win addSubview:self.logContainer];

        self.logLabel = [[UILabel alloc] initWithFrame:CGRectInset(self.logContainer.bounds, 8, 4)];
        self.logLabel.numberOfLines = 4;
        self.logLabel.font = [UIFont monospacedSystemFontOfSize:9.0 weight:UIFontWeightRegular];
        self.logLabel.textColor = [UIColor colorWithWhite:0.92 alpha:0.88];
        self.logLabel.text = @"[Vin Cute] Ready";
        [self.logContainer.contentView addSubview:self.logLabel];
    });
}

- (CGFloat)addSwitch:(NSString *)title on:(bool)isOn y:(CGFloat)y tag:(NSInteger)tag inView:(UIView *)view {
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, 192, 28)];
    lbl.text = title;
    lbl.textColor = [UIColor colorWithWhite:0.92 alpha:0.90];
    lbl.font = [UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    [view addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(216, y - 2, 0, 0)];
    sw.transform = CGAffineTransformMakeScale(0.72, 0.72);
    sw.on = isOn;
    sw.tag = tag;
    sw.onTintColor = [UIColor colorWithWhite:0.75 alpha:0.65];
    [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    [view addSubview:sw];
    return y + 32;
}

- (CGFloat)addSlider:(NSString *)title val:(float)val min:(float)min max:(float)max unit:(NSString *)unit y:(CGFloat)y tag:(NSInteger)tag inView:(UIView *)view {
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, 254, 16)];
    lbl.text = [NSString stringWithFormat:@"%@: %.2f%@", title, val, unit];
    lbl.textColor = [UIColor colorWithWhite:0.85 alpha:0.88];
    lbl.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    lbl.tag = tag + 1000;
    [view addSubview:lbl];

    UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(14, y + 16, 254, 22)];
    sl.minimumValue = min;
    sl.maximumValue = max;
    sl.value = val;
    sl.tag = tag;
    sl.minimumTrackTintColor = [UIColor colorWithWhite:0.85 alpha:0.75];
    sl.maximumTrackTintColor = [UIColor colorWithWhite:1.0 alpha:0.18];
    [sl addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [view addSubview:sl];
    return y + 44;
}

- (CGFloat)addButton:(NSString *)title y:(CGFloat)y tag:(NSInteger)tag inView:(UIView *)view {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(14, y, 254, 31);
    btn.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    btn.layer.cornerRadius = 8;
    btn.layer.borderWidth = 0.5;
    btn.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.14].CGColor;
    btn.tag = tag;
    [btn setTitle:title forState:UIControlStateNormal];
    [btn setTitleColor:[UIColor colorWithWhite:0.95 alpha:0.92] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [btn addTarget:self action:@selector(buttonTapped:) forControlEvents:UIControlEventTouchUpInside];
    [view addSubview:btn];
    return y + 37;
}

- (void)tabChanged {
    NSInteger idx = self.tabs.selectedSegmentIndex;
    for (NSInteger i = 0; i < (NSInteger)self.tabPages.count; i++) {
        self.tabPages[i].hidden = (i != idx);
    }
}

- (void)switchChanged:(UISwitch *)sender {
    bool on = sender.isOn;
    switch (sender.tag) {
        case 100: g_Config.espEnabled = on; [self addLog:on ? @"[ESP] ON" : @"[ESP] OFF"]; break;
        case 101: g_Config.espFish = on; break;
        case 102: g_Config.espBug = on; break;
        case 103: g_Config.espSeafood = on; break;
        case 104: g_Config.espTree = on; break;
        case 105: g_Config.espRock = on; break;
        case 106: g_Config.espCrop = on; break;
        case 107: g_Config.espDrop = on; break;
        case 108: g_Config.espNPC = on; break;
        case 109: g_Config.espPlayer = on; break;
        case 110: g_Config.espDistance = on; break;
        case 111: g_Config.espTracers = on; break;

        case 200: g_Config.autoFishNoCast = on;   [self addLog:on ? @"[Auto] Fish: ON" : @"[Auto] Fish: OFF"]; break;
        case 201: g_Config.autoCatchBug = on;     [self addLog:on ? @"[Auto] Bug: ON" : @"[Auto] Bug: OFF"]; break;
        case 202: g_Config.autoCatchSeafood = on; [self addLog:on ? @"[Auto] Sea: ON" : @"[Auto] Sea: OFF"]; break;
        case 203: g_Config.autoMineRock = on;     [self addLog:on ? @"[Auto] Mine: ON" : @"[Auto] Mine: OFF"]; break;
        case 204: g_Config.autoShakeTree = on;    [self addLog:on ? @"[Auto] Shake: ON" : @"[Auto] Shake: OFF"]; break;
        case 205: g_Config.autoChopTree = on;     [self addLog:on ? @"[Auto] Chop: ON" : @"[Auto] Chop: OFF"]; break;
        case 206: g_Config.autoHarvestCrop = on;  [self addLog:on ? @"[Auto] Crop: ON" : @"[Auto] Crop: OFF"]; break;
        case 207: g_Config.autoPickDrops = on;    [self addLog:on ? @"[Auto] Pick: ON" : @"[Auto] Pick: OFF"]; break;
        case 208: g_Config.autoEatDrink = on;     [self addLog:on ? @"[Auto] Eat: ON" : @"[Auto] Eat: OFF"]; break;

        case 300: g_Config.showMiniLog = on; self.logContainer.hidden = !on; break;
    }
}

- (void)sliderChanged:(UISlider *)sender {
    float v = sender.value;
    UILabel *lbl = (UILabel *)[sender.superview viewWithTag:sender.tag + 1000];
    switch (sender.tag) {
        case 500:
            g_Config.autoRange = v;
            lbl.text = [NSString stringWithFormat:@"Phạm Vi Auto: %.0fm", v];
            break;
        case 501:
            g_Config.espMaxDistance = v;
            lbl.text = [NSString stringWithFormat:@"Tầm Xa ESP: %.0fm", v];
            break;
        case 502:
            g_Config.speedMultiplier = v;
            lbl.text = [NSString stringWithFormat:@"Tốc Độ Chạy: %.1fx", v];
            break;
        case 503:
            g_Config.gameTimeScale = v;
            lbl.text = [NSString stringWithFormat:@"Tốc Độ Game: %.1fx", v];
            GameAPI::ApplySpeed();
            break;
        case 504:
            g_Config.autoDelay = v;
            lbl.text = [NSString stringWithFormat:@"Độ Trễ Auto: %.2fs", v];
            break;
    }
}

- (void)buttonTapped:(UIButton *)sender {
    switch (sender.tag) {
        case 400: GameAPI::TeleportNearest(ESP_Tree); break;
        case 401: GameAPI::TeleportNearest(ESP_Fish); break;
        case 402: GameAPI::TeleportNearest(ESP_Bug); break;
        case 403: GameAPI::TeleportNearest(ESP_Seafood); break;
        case 404: GameAPI::TeleportNearest(ESP_Rock); break;
        case 405: GameAPI::TeleportNearest(ESP_Crop); break;
        case 406: GameAPI::TeleportNearest(ESP_Drop); break;
        case 407: GameAPI::TeleportNearest(ESP_NPC); break;
        case 450: GameAPI::TriggerUnstuck(); break;
    }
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

- (void)handleMenuPan:(UIPanGestureRecognizer *)pan {
    CGPoint delta = [pan translationInView:self.menuView.superview];
    self.menuView.center = CGPointMake(self.menuView.center.x + delta.x, self.menuView.center.y + delta.y);
    [pan setTranslation:CGPointZero inView:self.menuView.superview];
}

- (void)addLog:(NSString *)message {
    if (!message) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self.logs addObject:message];
        if (self.logs.count > 4) [self.logs removeObjectAtIndex:0];
        self.logLabel.text = [self.logs componentsJoinedByString:@"\n"];
    });
}

- (void)updateESPItems:(const std::vector<ESPItem> &)items {
    [self.espView updateItems:items];
}

- (void)refreshTelemetry {
    if (!self.statusLabel || self.menuView.hidden) return;
    uint32_t s = GameAPI::GetCurrentStamina();
    uint32_t m = GameAPI::GetMaxStamina();
    int cnt = GameAPI::GetLastEntityCount();
    self.statusLabel.text = [NSString stringWithFormat:@"Stamina: %u/%u  |  Ent: %d", s, m, cnt];
}

@end

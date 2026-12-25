#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#import "Menu.h"
#import "GameAPI.h"

@interface VinCuteRunner : NSObject
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, assign) double lastTelemetry;
- (void)start;
@end

@implementation VinCuteRunner

+ (instancetype)shared {
    static VinCuteRunner *r = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ r = [[VinCuteRunner alloc] init]; });
    return r;
}

- (void)start {
    [[VinCuteMenuController shared] setup];
    [[VinCuteMenuController shared] addLog:@"[Vin Cute] Waiting for game..."];

    self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(onFrame:)];
    if (@available(iOS 15.0, *)) {
        self.displayLink.preferredFrameRateRange = CAFrameRateRangeMake(20, 60, 30);
    }
    [self.displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (void)onFrame:(CADisplayLink *)link {
    double now = link.timestamp;
    if (!GameAPI::IsReady()) {
        if ((now - self.lastTelemetry) < 1.0) return;
        self.lastTelemetry = now;
        if (GameAPI::Initialize()) {
            [[VinCuteMenuController shared] addLog:@"[Vin Cute] UnityFramework hooked!"];
        }
        return;
    }

    GameAPI::TickFrame(now);

    if ((now - self.lastTelemetry) >= 0.5) {
        self.lastTelemetry = now;
        [[VinCuteMenuController shared] refreshTelemetry];
    }
}

@end

__attribute__((constructor))
static void VinCuteInit() {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(4.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[VinCuteRunner shared] start];
    });
}

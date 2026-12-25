#import "ESPView.h"
#import "Menu.h"

@implementation ESPView {
    std::vector<ESPItem> _items;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.userInteractionEnabled = NO;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }
    return self;
}

- (void)updateItems:(const std::vector<ESPItem> &)items {
    _items = items;
    dispatch_async(dispatch_get_main_queue(), ^{
        [self setNeedsDisplay];
    });
}

- (void)drawRect:(CGRect)rect {
    if (!g_Config.espEnabled || _items.empty()) return;

    CGContextRef ctx = UIGraphicsGetCurrentContext();
    NSDictionary *attrs = @{
        NSFontAttributeName: [UIFont systemFontOfSize:10 weight:UIFontWeightMedium],
        NSForegroundColorAttributeName: [UIColor colorWithWhite:0.95 alpha:0.9]
    };

    for (const auto &item : _items) {
        if (item.category == 0 && !g_Config.espFish) continue;
        if (item.category == 1 && !g_Config.espBug) continue;
        if (item.category == 2 && !g_Config.espTree) continue;
        if (item.category == 3 && !g_Config.espRock) continue;

        UIColor *color = [UIColor colorWithWhite:0.9 alpha:0.85];
        if (item.category == 0) color = [UIColor colorWithRed:0.45 green:0.75 blue:0.95 alpha:0.85];      // Fish: soft blue
        else if (item.category == 1) color = [UIColor colorWithRed:0.55 green:0.88 blue:0.60 alpha:0.85]; // Bug: soft green
        else if (item.category == 2) color = [UIColor colorWithRed:0.85 green:0.75 blue:0.50 alpha:0.85]; // Tree: soft amber
        else if (item.category == 3) color = [UIColor colorWithRed:0.75 green:0.75 blue:0.80 alpha:0.85]; // Rock: soft slate

        CGContextSetStrokeColorWithColor(ctx, color.CGColor);
        CGContextSetLineWidth(ctx, 1.2);
        CGRect box = CGRectMake(item.x - 14, item.y - 14, 28, 28);
        CGContextStrokeRect(ctx, box);

        NSString *text = g_Config.espDistance
            ? [NSString stringWithFormat:@"%s [%.0fm]", item.label.c_str(), item.distance]
            : [NSString stringWithUTF8String:item.label.c_str()];

        [text drawAtPoint:CGPointMake(item.x - 14, item.y - 27) withAttributes:attrs];
    }
}

@end

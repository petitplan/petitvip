#import "ESPView.h"
#import "Menu.h"

@implementation ESPView {
    std::vector<ESPItem> _items;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        self.userInteractionEnabled = NO;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    }
    return self;
}

- (void)updateItems:(const std::vector<ESPItem> &)items {
    _items = items;
    if ([NSThread isMainThread]) {
        [self setNeedsDisplay];
    } else {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self setNeedsDisplay];
        });
    }
}

- (UIColor *)colorForCategory:(ESPCategory)cat {
    // Clean, muted iOS palette — sharp & readable, zero glow/neon
    switch (cat) {
        case ESP_Fish:    return [UIColor colorWithRed:0.48 green:0.76 blue:0.94 alpha:0.90];
        case ESP_Bug:     return [UIColor colorWithRed:0.54 green:0.84 blue:0.60 alpha:0.90];
        case ESP_Seafood: return [UIColor colorWithRed:0.45 green:0.85 blue:0.82 alpha:0.90];
        case ESP_Tree:    return [UIColor colorWithRed:0.84 green:0.75 blue:0.50 alpha:0.90];
        case ESP_Rock:    return [UIColor colorWithRed:0.74 green:0.76 blue:0.82 alpha:0.90];
        case ESP_Crop:    return [UIColor colorWithRed:0.72 green:0.86 blue:0.52 alpha:0.90];
        case ESP_Drop:    return [UIColor colorWithRed:0.90 green:0.82 blue:0.64 alpha:0.90];
        case ESP_NPC:     return [UIColor colorWithRed:0.78 green:0.72 blue:0.88 alpha:0.90];
        case ESP_Player:  return [UIColor colorWithRed:0.90 green:0.60 blue:0.60 alpha:0.90];
    }
    return [UIColor colorWithWhite:0.9 alpha:0.88];
}

- (void)drawRect:(CGRect)rect {
    if (!g_Config.espEnabled || _items.empty()) return;

    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    UIFont *font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightMedium];
    CGPoint originPt = CGPointMake(rect.size.width * 0.5f, rect.size.height);

    for (const auto &item : _items) {
        UIColor *col = [self colorForCategory:item.category];
        CGContextSetStrokeColorWithColor(ctx, col.CGColor);

        if (g_Config.espTracers) {
            CGContextSetLineWidth(ctx, 0.6);
            CGContextMoveToPoint(ctx, originPt.x, originPt.y);
            CGContextAddLineToPoint(ctx, item.x, item.y + 11);
            CGContextStrokePath(ctx);
        }

        // Sharp minimal corner brackets
        CGFloat half = 11.0;
        CGFloat len = 5.0;
        CGFloat l = item.x - half, r = item.x + half;
        CGFloat t = item.y - half, b = item.y + half;

        CGContextSetLineWidth(ctx, 1.15);
        CGContextMoveToPoint(ctx, l, t + len); CGContextAddLineToPoint(ctx, l, t); CGContextAddLineToPoint(ctx, l + len, t);
        CGContextMoveToPoint(ctx, r - len, t); CGContextAddLineToPoint(ctx, r, t); CGContextAddLineToPoint(ctx, r, t + len);
        CGContextMoveToPoint(ctx, l, b - len); CGContextAddLineToPoint(ctx, l, b); CGContextAddLineToPoint(ctx, l + len, b);
        CGContextMoveToPoint(ctx, r - len, b); CGContextAddLineToPoint(ctx, r, b); CGContextAddLineToPoint(ctx, r, b - len);
        CGContextStrokePath(ctx);

        NSString *text = g_Config.espDistance
            ? [NSString stringWithFormat:@"%s · %.0fm", item.label.c_str(), item.distance]
            : [NSString stringWithUTF8String:item.label.c_str()];

        NSDictionary *attrs = @{
            NSFontAttributeName: font,
            NSForegroundColorAttributeName: [UIColor colorWithWhite:0.96 alpha:0.94]
        };
        CGSize textSize = [text sizeWithAttributes:attrs];
        CGRect pill = CGRectMake(item.x - textSize.width * 0.5 - 4, t - textSize.height - 5,
                                 textSize.width + 8, textSize.height + 3);

        CGContextSetFillColorWithColor(ctx, [UIColor colorWithWhite:0.06 alpha:0.55].CGColor);
        UIBezierPath *pillPath = [UIBezierPath bezierPathWithRoundedRect:pill cornerRadius:4.0];
        [pillPath fill];

        [text drawAtPoint:CGPointMake(pill.origin.x + 4, pill.origin.y + 1.5) withAttributes:attrs];
    }
}

@end

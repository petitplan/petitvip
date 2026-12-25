#pragma once
#import <UIKit/UIKit.h>
#include <vector>
#include <string>

struct ESPItem {
    std::string label;
    float x;
    float y;
    float distance;
    int category; // 0=Fish, 1=Bug, 2=Tree, 3=Rock
};

@interface ESPView : UIView
- (void)updateItems:(const std::vector<ESPItem> &)items;
@end

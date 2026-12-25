#pragma once
#import <UIKit/UIKit.h>
#include <vector>
#include <string>

enum ESPCategory {
    ESP_Fish = 0,
    ESP_Bug = 1,
    ESP_Seafood = 2,
    ESP_Tree = 3,
    ESP_Rock = 4,
    ESP_Crop = 5,
    ESP_Drop = 6,
    ESP_NPC = 7,
    ESP_Player = 8
};

struct ESPItem {
    std::string label;
    float x;
    float y;
    float distance;
    ESPCategory category;
};

@interface ESPView : UIView
- (void)updateItems:(const std::vector<ESPItem> &)items;
@end

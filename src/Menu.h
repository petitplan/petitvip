#pragma once
#import <UIKit/UIKit.h>
#include <vector>
#include "ESPView.h"

struct VinConfig {
    bool menuVisible = true;
    bool showMiniLog = true;

    // ESP Toggles
    bool espEnabled = false;
    bool espFish = true;
    bool espBug = true;
    bool espSeafood = true;
    bool espTree = true;
    bool espRock = true;
    bool espCrop = true;
    bool espDrop = true;
    bool espNPC = false;
    bool espPlayer = false;
    bool espDistance = true;
    bool espTracers = false;
    float espMaxDistance = 90.0f;

    // Auto Features (all with configurable delay & range)
    bool autoFishNoCast = false; // Instant fish without casting rod
    bool autoCatchBug = false;
    bool autoCatchSeafood = false;
    bool autoMineRock = false;
    bool autoShakeTree = false;
    bool autoChopTree = false;
    bool autoHarvestCrop = false;
    bool autoPickDrops = false;
    bool autoEatDrink = false;

    float autoDelay = 0.40f;     // Delay between auto actions (seconds)
    float autoRange = 14.0f;     // Search radius (meters)

    // Speed & Misc
    float speedMultiplier = 1.0f;
    float gameTimeScale = 1.0f;
};

extern VinConfig g_Config;

@interface VinCuteMenuController : NSObject

+ (instancetype)shared;
- (void)setup;
- (void)addLog:(NSString *)message;
- (void)updateESPItems:(const std::vector<ESPItem> &)items;
- (void)refreshTelemetry;

@end

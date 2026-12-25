#pragma once
#import <UIKit/UIKit.h>

@interface PetitMenuController : NSObject

+ (instancetype)shared;
- (void)setup;
- (void)addLog:(NSString *)message;

@end

// Global feature flags
struct PetitConfig {
    bool menuVisible = true;
    bool showMiniLog = true;

    // ESP
    bool espEnabled = false;
    bool espFish = true;
    bool espBug = true;
    bool espTree = true;
    bool espRock = true;
    bool espDistance = true;

    // Auto Features
    bool autoFish = false;
    bool autoCatchBug = false;
    bool autoMineRock = false;
    bool autoShakeTree = false;
    bool autoEatDrink = false;

    // Movement / Teleport
    float speedMultiplier = 1.0f;
};

extern PetitConfig g_Config;

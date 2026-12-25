#pragma once
#import <Foundation/Foundation.h>
#include <vector>
#include <string>
#include "Il2Cpp.h"
#include "ESPView.h"

namespace GameAPI {
    struct WorldTarget {
        GameEntity entity;
        Vector3 position;
        float distance;
        ESPCategory category;
        std::string name;
    };

    bool Initialize();
    void TickFrame(double nowSec);
    bool TeleportNearest(ESPCategory category);
    void TriggerUnstuck();
    void ApplySpeed();

    // Live telemetry for Menu UI
    uint32_t GetCurrentStamina();
    uint32_t GetMaxStamina();
    int GetLastEntityCount();
    bool IsReady();
}

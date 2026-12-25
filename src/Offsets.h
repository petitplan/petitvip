#pragma once
#include <stdint.h>

// Extracted from Petit Planet (miHoYoHYG) dump.cs
namespace Offsets {
    // UnityEngine.Camera
    constexpr uintptr_t Camera_get_main          = 0x10EC2350;
    // UnityEngine.Transform / Component / GameObject resolved dynamically via IL2CPP API
    // Fishing
    constexpr uintptr_t FishingRodObj_OnDisable  = 0x6F1CCD0;
    constexpr uintptr_t FishingRodObj_get_Rod    = 0x6F1CC64;
}

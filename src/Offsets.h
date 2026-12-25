#pragma once
#include <stdint.h>

// All RVAs verified from Petit Planet (miHoYo.HYG) dump.cs
namespace Offsets {
    // =========================================================
    // UnityEngine Core
    // =========================================================
    constexpr uintptr_t Camera_get_main                 = 0x10EC2350; // Camera* ()
    constexpr uintptr_t Camera_WorldToScreenPoint       = 0x10EBFEB4; // Vector3 (Camera*, Vector3)
    constexpr uintptr_t Screen_get_width                = 0x10EF9818; // int ()
    constexpr uintptr_t Screen_get_height               = 0x10EF9858; // int ()
    constexpr uintptr_t Transform_get_position          = 0x10F26520; // Vector3 (Transform*)
    constexpr uintptr_t Transform_set_position          = 0x10F29514; // void (Transform*, Vector3)
    constexpr uintptr_t Time_set_timeScale              = 0x10F15A2C; // void (float)

    // =========================================================
    // Network & Player & Entity Management
    // =========================================================
    constexpr uintptr_t NetHandler_get_instance                 = 0x4414734; // NetHandler* ()
    constexpr uintptr_t GameplayUtilities_GetPlayerEntityGuid   = 0x510EA3C; // uint64_t ()
    constexpr uintptr_t GameplayUtilities_Entities_GetPlayer    = 0x5294E00; // Entity ()
    constexpr uintptr_t GameplayUtilities_Player_GetControlled  = 0x533845C; // Entity ()
    constexpr uintptr_t GameplayUtilities_Entities_GetMgr       = 0x52A933C; // EntityManager* ()
    constexpr uintptr_t EntityManager_DontUseThis_GetAllEntity  = 0x625D290; // List<Entity>* (EntityManager*)

    constexpr uintptr_t Entity_get_IsValid              = 0x6D6AEC4; // bool (Entity*)
    constexpr uintptr_t Entity_get_IsActive             = 0x6D6C7D0; // bool (Entity*)
    constexpr uintptr_t Entity_get_Guid                 = 0x6D6C26C; // uint64_t (Entity*)
    constexpr uintptr_t Entity_get_ConfigId             = 0x6D2C334; // uint32_t (Entity*)
    constexpr uintptr_t Entity_get_DebugName            = 0x6D6B140; // Il2CppString* (Entity*)
    constexpr uintptr_t Entity_GetEicType               = 0x6D6A864; // Il2CppReflectionType* (Entity*)
    constexpr uintptr_t Entity_IsEic                    = 0x6D6A734; // bool (Entity*, Il2CppReflectionType*, bool)
    constexpr uintptr_t EntityQueryExtension_TryGetPos  = 0x64938C8; // bool (Entity, Vector3*)
    constexpr uintptr_t GameplayUtilities_IsNPCEntity   = 0x5120748; // bool (uint64_t guid)
    constexpr uintptr_t GameplayUtilities_IsEntityPlayer = 0x511FE34; // bool (uint64_t guid)

    // =========================================================
    // EIC Authoring get_EntityInterfaceType (Returns exact runtime Type*)
    // =========================================================
    constexpr uintptr_t EICFishAuthoring_Type               = 0x69C7028; // Type* (void*)
    constexpr uintptr_t EICBioBeachAuthoring_Type           = 0x79BA1D8; // Type* (void*)
    constexpr uintptr_t EICWallCrawlerAuthoring_Type        = 0x50BF5A8; // Type* (void*)
    constexpr uintptr_t EICButterflyAuthoring_Type          = 0x7DD9320; // Type* (void*)
    constexpr uintptr_t EICCreatureAuthoring_Type           = 0x6E87530; // Type* (void*)
    constexpr uintptr_t EICTreeAuthoring_Type               = 0x7B6619C; // Type* (void*)
    constexpr uintptr_t EICPlanetTreeAuthoring_Type         = 0x6B4807C; // Type* (void*)
    constexpr uintptr_t EICStoneAuthoring_Type              = 0x5455E48; // Type* (void*)
    constexpr uintptr_t EICDropItemAuthoring_Type           = 0x7BDFAD4; // Type* (void*)
    constexpr uintptr_t EICCropAuthoring_Type               = 0x894C580; // Type* (void*)
    constexpr uintptr_t EICMushroomAuthoring_Type           = 0x7A0053C; // Type* (void*)
    constexpr uintptr_t EICBushAuthoring_Type               = 0x7BEE900; // Type* (void*)
    constexpr uintptr_t EICDewAuthoring_Type                = 0x76CCF70; // Type* (void*)
    constexpr uintptr_t EICFlowerPlantAuthoring_Type        = 0x6C73608; // Type* (void*)

    // =========================================================
    // Teleport / Locomotion / Speed / Unstuck
    // =========================================================
    constexpr uintptr_t Locomotion_TryResolveAndSetPos  = 0x5182FD0; // bool (Entity, Vector3, bool, bool, ResolvePosResult*)
    constexpr uintptr_t Move_GetMoveData                = 0x52E274C; // void* (Entity)
    constexpr uintptr_t Move_SetVelocityScaleRate       = 0x52E2FE8; // void (void* moveData, float rate)
    constexpr uintptr_t CsCommonUtil_Unstuck            = 0x6341A0C; // bool ()

    // =========================================================
    // Fishing (No Cast Required + Instant Reel)
    // =========================================================
    constexpr uintptr_t Fishing_TryGetRod               = 0x5986780; // bool (Entity fisher, void** outRod, bool create)
    constexpr uintptr_t Fishing_QueryNearestFish        = 0x598BA14; // bool (Entity fisher, float radius, bool check, Entity* outFish, float* outDist)
    constexpr uintptr_t Fishing_RealGetFish             = 0x598DBD0; // void (Entity fisher, Entity fish)
    constexpr uintptr_t FishingRod_get_State            = 0x7E8D6E0; // int32_t (FishingRod*)
    constexpr uintptr_t FishingRod_get_CurFish          = 0x7E8DD70; // Entity (FishingRod*)
    constexpr uintptr_t FishingRod_OnTouch              = 0x7E88CE8; // void (FishingRod*)
    constexpr uintptr_t FishingRod_SetFishingState      = 0x7E8DD8C; // void (FishingRod*, int32_t state)
    constexpr uintptr_t FishingRod_EatUpdate            = 0x7E8A3CC; // void (FishingRod*)

    // =========================================================
    // Bug Catching & Seafood Hunting
    // =========================================================
    constexpr uintptr_t InsectNet_GetTarget             = 0x51396B4; // uint64_t (uint64_t playerGuid)
    constexpr uintptr_t InsectNet_SendCatchByNetReq     = 0x5139778; // void (Entity player, Entity bug)
    constexpr uintptr_t Net_Request_CatchInsectReq      = 0x5CFC1E4; // void (NetHandler*, uint64_t bugGuid, uint64_t itemGuid, void* cb)
    constexpr uintptr_t Creature_IsBioBeachCatchable    = 0x519CBC4; // bool (Entity seafood)
    constexpr uintptr_t SeaHunting_SendSucceededMsg     = 0x5350D60; // void (Entity player, Entity seafood)

    // =========================================================
    // Mining Rocks / Chopping & Shaking Trees / Picking Drops
    // =========================================================
    constexpr uintptr_t Axe_AttackTreeToServer          = 0x51EE6B8; // void (Entity player, Entity tree)
    constexpr uintptr_t Axe_AttackMineToServer          = 0x51EED08; // void (Entity player, Entity rock)
    constexpr uintptr_t ShakeTree_IsAllowShakeTree      = 0x53521E0; // bool ()
    constexpr uintptr_t ShakeTree_ShakeTreeCall         = 0x5353528; // void (Entity player, Entity tree)
    constexpr uintptr_t Net_Request_PickUpEntityReq     = 0x5CF8F10; // void (NetHandler*, uint64_t guid)
    constexpr uintptr_t PickUp_CallTask                 = 0x446D368; // void (Entity player, uint64_t targetGuid, void* cb)

    // =========================================================
    // Farming (Harvesting Crops)
    // =========================================================
    constexpr uintptr_t Farming_CanTargetBeHarvest      = 0x52C1AFC; // bool (uint64_t guid)
    constexpr uintptr_t Farming_CallHarvestToTarget     = 0x52BB9CC; // void (uint64_t playerGuid, uint64_t targetGuid, void* cb)

    // =========================================================
    // Auto Eat / Drink / Stamina
    // =========================================================
    constexpr uintptr_t Cook_TryGetStamina              = 0x5130480; // bool (uint32_t* outStamina)
    constexpr uintptr_t Cook_TryGetMaxStamina           = 0x51301A8; // bool (uint32_t* outMaxStamina)
    constexpr uintptr_t Cook_GetStaminaFoodItemId       = 0x51305B8; // uint32_t ()
    constexpr uintptr_t Food_PlayerEatOneFood           = 0x52C7164; // void (uint64_t playerGuid, uint32_t foodItemId)
}

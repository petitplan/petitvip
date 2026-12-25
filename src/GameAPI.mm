#import "GameAPI.h"
#import "Menu.h"
#import "ESPView.h"
#import <UIKit/UIKit.h>
#include "Offsets.h"
#include <math.h>
#include <ctype.h>
#include <algorithm>

namespace GameAPI {

enum FishingState : int32_t {
    FS_Idle = 0,
    FS_Throw = 1,
    FS_Wait = 2,
    FS_Touch = 3,
    FS_Eat = 4,
    FS_Struggle = 5,
    FS_Lose = 6,
    FS_Success = 7,
    FS_GetEmpty = 8,
    FS_Perform = 9
};

static uintptr_t g_Base = 0;
static bool g_Ready = false;
static uint32_t g_Stamina = 0;
static uint32_t g_MaxStamina = 0;
static int g_EntityCount = 0;

// Cached runtime System.Type* resolved from EIC*Authoring.get_EntityInterfaceType()
static void* g_TypeFish = nullptr;
static void* g_TypeBioBeach = nullptr;
static void* g_TypeWallCrawler = nullptr;
static void* g_TypeButterfly = nullptr;
static void* g_TypeCreature = nullptr;
static void* g_TypeTree = nullptr;
static void* g_TypePlanetTree = nullptr;
static void* g_TypeStone = nullptr;
static void* g_TypeDrop = nullptr;
static void* g_TypeCrop = nullptr;
static void* g_TypeMushroom = nullptr;
static void* g_TypeBush = nullptr;
static void* g_TypeDew = nullptr;
static void* g_TypeFlower = nullptr;

// Individual cooldowns respecting g_Config.autoDelay
static double g_LastFishTick = 0.0;
static double g_LastBugTick = 0.0;
static double g_LastSeaTick = 0.0;
static double g_LastMineTick = 0.0;
static double g_LastTreeTick = 0.0;
static double g_LastHarvestTick = 0.0;
static double g_LastPickTick = 0.0;
static double g_LastEatTick = 0.0;

template <typename T>
static inline T Fn(uintptr_t rva) {
    return (T)(g_Base + rva);
}

static float Dist3D(const Vector3& a, const Vector3& b) {
    float dx = a.x - b.x;
    float dy = a.y - b.y;
    float dz = a.z - b.z;
    return sqrtf(dx * dx + dy * dy + dz * dz);
}

static std::string ToLower(std::string s) {
    for (char& c : s) c = (char)tolower((unsigned char)c);
    return s;
}

static std::string ShortCleanName(const std::string& raw, const char* fallback) {
    if (raw.empty()) return fallback;
    size_t colon = raw.find(':');
    std::string s = (colon != std::string::npos && colon + 1 < raw.size()) ? raw.substr(colon + 1) : raw;
    if (s.size() > 16) s = s.substr(0, 16);
    return s;
}

static void* ResolveAuthInterfaceType(uintptr_t rva, const char* authName, const char* fallbackName) {
    typedef void* (*GetTypeFn)(void*);
    void* obj = Il2Cpp::NewObjectOfClass("miHoYo.HYG.Entities", authName);
    if (obj) {
        void* t = Fn<GetTypeFn>(rva)(obj);
        if (t) return t;
    }
    return Il2Cpp::ResolveSystemType("miHoYo.HYG.Entities", fallbackName);
}

static void EnsureEicTypes() {
    if (g_TypeFish) return;
    g_TypeFish        = ResolveAuthInterfaceType(Offsets::EICFishAuthoring_Type,        "EICFishAuthoring", "EICFish");
    g_TypeBioBeach    = ResolveAuthInterfaceType(Offsets::EICBioBeachAuthoring_Type,    "EICBioBeachAuthoring", "EICBioBeach");
    g_TypeWallCrawler = ResolveAuthInterfaceType(Offsets::EICWallCrawlerAuthoring_Type, "EICWallCrawlerCreatureAuthoring", "EICWallCrawlerCreature");
    g_TypeButterfly   = ResolveAuthInterfaceType(Offsets::EICButterflyAuthoring_Type,   "EICButterflyAuthoring", "EICButterfly");
    g_TypeCreature    = ResolveAuthInterfaceType(Offsets::EICCreatureAuthoring_Type,    "EICCreatureAuthoring", "EICCreature");
    g_TypeTree        = ResolveAuthInterfaceType(Offsets::EICTreeAuthoring_Type,        "EICTreeAuthoring", "EICTree");
    g_TypePlanetTree  = ResolveAuthInterfaceType(Offsets::EICPlanetTreeAuthoring_Type,  "EICPlanetTreeAuthoring", "EICPlanetTree");
    g_TypeStone       = ResolveAuthInterfaceType(Offsets::EICStoneAuthoring_Type,       "EICStoneAuthoring", "EICStone");
    g_TypeDrop        = ResolveAuthInterfaceType(Offsets::EICDropItemAuthoring_Type,    "EICDropItemAuthoring", "EICDropItem");
    g_TypeCrop        = ResolveAuthInterfaceType(Offsets::EICCropAuthoring_Type,        "EICCropAuthoring", "EICCrop");
    g_TypeMushroom    = ResolveAuthInterfaceType(Offsets::EICMushroomAuthoring_Type,    "EICMushroomAuthoring", "EICMushroom");
    g_TypeBush        = ResolveAuthInterfaceType(Offsets::EICBushAuthoring_Type,        "EICBushAuthoring", "EICBush");
    g_TypeDew         = ResolveAuthInterfaceType(Offsets::EICDewAuthoring_Type,         "EICDewAuthoring", "EICDew");
    g_TypeFlower      = ResolveAuthInterfaceType(Offsets::EICFlowerPlantAuthoring_Type, "EICFlowerPlantAuthoring", "EICFlowerPlant");
}

static bool ClassifyEntity(GameEntity& ent, uint64_t playerGuid, ESPCategory& outCat, std::string& outName) {
    if (ent.guid == 0 || ent.guid == playerGuid) return false;

    auto fnIsEic     = Fn<bool(*)(GameEntity*, void*, bool)>(Offsets::Entity_IsEic);
    auto fnIsNpc     = Fn<bool(*)(uint64_t)>(Offsets::GameplayUtilities_IsNPCEntity);
    auto fnIsPlayer  = Fn<bool(*)(uint64_t)>(Offsets::GameplayUtilities_IsEntityPlayer);
    auto fnDebugName = Fn<Il2CppString*(*)(GameEntity*)>(Offsets::Entity_get_DebugName);

    std::string dbg = Il2Cpp::ToStdString(fnDebugName(&ent));
    std::string low = ToLower(dbg);

    if (g_TypeFish && fnIsEic(&ent, g_TypeFish, true)) {
        outCat = ESP_Fish; outName = ShortCleanName(dbg, "Fish"); return true;
    }
    if ((g_TypeBioBeach && fnIsEic(&ent, g_TypeBioBeach, true)) ||
        (g_TypeWallCrawler && fnIsEic(&ent, g_TypeWallCrawler, true))) {
        outCat = ESP_Seafood; outName = ShortCleanName(dbg, "Seafood"); return true;
    }
    if ((g_TypeButterfly && fnIsEic(&ent, g_TypeButterfly, true)) ||
        (g_TypeCreature && fnIsEic(&ent, g_TypeCreature, true))) {
        // Check if DebugName indicates beach/seafood creature vs bug
        if (low.find("beach") != std::string::npos || low.find("crab") != std::string::npos ||
            low.find("shell") != std::string::npos || low.find("clam") != std::string::npos ||
            low.find("seahunt") != std::string::npos) {
            outCat = ESP_Seafood; outName = ShortCleanName(dbg, "Seafood"); return true;
        }
        outCat = ESP_Bug; outName = ShortCleanName(dbg, "Bug"); return true;
    }
    if ((g_TypeTree && fnIsEic(&ent, g_TypeTree, true)) ||
        (g_TypePlanetTree && fnIsEic(&ent, g_TypePlanetTree, true))) {
        outCat = ESP_Tree; outName = ShortCleanName(dbg, "Tree"); return true;
    }
    if (g_TypeStone && fnIsEic(&ent, g_TypeStone, true)) {
        outCat = ESP_Rock; outName = ShortCleanName(dbg, "Rock"); return true;
    }
    if ((g_TypeCrop && fnIsEic(&ent, g_TypeCrop, true)) ||
        (g_TypeFlower && fnIsEic(&ent, g_TypeFlower, true))) {
        outCat = ESP_Crop; outName = ShortCleanName(dbg, "Crop"); return true;
    }
    if ((g_TypeDrop && fnIsEic(&ent, g_TypeDrop, true)) ||
        (g_TypeMushroom && fnIsEic(&ent, g_TypeMushroom, true)) ||
        (g_TypeDew && fnIsEic(&ent, g_TypeDew, true)) ||
        (g_TypeBush && fnIsEic(&ent, g_TypeBush, true))) {
        outCat = ESP_Drop; outName = ShortCleanName(dbg, "Drop"); return true;
    }
    if (fnIsPlayer(ent.guid)) {
        outCat = ESP_Player; outName = ShortCleanName(dbg, "Player"); return true;
    }
    if (fnIsNpc(ent.guid)) {
        outCat = ESP_NPC; outName = ShortCleanName(dbg, "NPC"); return true;
    }

    // Fallback DebugName matching
    if (low.find("fish") != std::string::npos) {
        outCat = ESP_Fish; outName = ShortCleanName(dbg, "Fish"); return true;
    }
    if (low.find("biobeach") != std::string::npos || low.find("shell") != std::string::npos ||
        low.find("crab") != std::string::npos || low.find("clam") != std::string::npos ||
        low.find("conch") != std::string::npos || low.find("shrimp") != std::string::npos) {
        outCat = ESP_Seafood; outName = ShortCleanName(dbg, "Seafood"); return true;
    }
    if (low.find("insect") != std::string::npos || low.find("butterfly") != std::string::npos || low.find("bug") != std::string::npos) {
        outCat = ESP_Bug; outName = ShortCleanName(dbg, "Bug"); return true;
    }
    if (low.find("stone") != std::string::npos || low.find("ore") != std::string::npos || low.find("mine") != std::string::npos) {
        outCat = ESP_Rock; outName = ShortCleanName(dbg, "Rock"); return true;
    }
    if (low.find("tree") != std::string::npos) {
        outCat = ESP_Tree; outName = ShortCleanName(dbg, "Tree"); return true;
    }
    if (low.find("crop") != std::string::npos) {
        outCat = ESP_Crop; outName = ShortCleanName(dbg, "Crop"); return true;
    }
    if (low.find("drop") != std::string::npos || low.find("mushroom") != std::string::npos || low.find("dew") != std::string::npos) {
        outCat = ESP_Drop; outName = ShortCleanName(dbg, "Drop"); return true;
    }
    return false;
}

static bool GetPlayerAndPos(GameEntity& outPlayer, Vector3& outPos) {
    auto fnGetPlayer = Fn<GameEntity(*)()>(Offsets::GameplayUtilities_Player_GetControlled);
    auto fnIsValid   = Fn<bool(*)(GameEntity*)>(Offsets::Entity_get_IsValid);
    auto fnTryGetPos = Fn<bool(*)(GameEntity, Vector3*)>(Offsets::EntityQueryExtension_TryGetPos);

    outPlayer = fnGetPlayer();
    if (outPlayer.isNull() || !fnIsValid(&outPlayer)) {
        auto fnFallback = Fn<GameEntity(*)()>(Offsets::GameplayUtilities_Entities_GetPlayer);
        outPlayer = fnFallback();
    }
    if (outPlayer.isNull() || !fnIsValid(&outPlayer)) return false;
    return fnTryGetPos(outPlayer, &outPos);
}

static std::vector<WorldTarget> CollectTargets(const GameEntity& player, const Vector3& playerPos) {
    std::vector<WorldTarget> targets;
    auto fnGetMgr = Fn<void*(*)()>(Offsets::GameplayUtilities_Entities_GetMgr);
    void* mgr = fnGetMgr();
    if (!mgr) return targets;

    auto fnGetAll = Fn<Il2CppList*(*)(void*)>(Offsets::EntityManager_DontUseThis_GetAllEntity);
    Il2CppList* list = fnGetAll(mgr);
    if (!list || !list->items || list->size <= 0 || list->size > 4096) return targets;

    g_EntityCount = list->size;
    GameEntity* arr = (GameEntity*)list->items->data;

    auto fnIsValid   = Fn<bool(*)(GameEntity*)>(Offsets::Entity_get_IsValid);
    auto fnIsActive  = Fn<bool(*)(GameEntity*)>(Offsets::Entity_get_IsActive);
    auto fnTryGetPos = Fn<bool(*)(GameEntity, Vector3*)>(Offsets::EntityQueryExtension_TryGetPos);

    for (int32_t i = 0; i < list->size; i++) {
        GameEntity ent = arr[i];
        if (ent.isNull() || ent.guid == player.guid) continue;
        if (!fnIsValid(&ent) || !fnIsActive(&ent)) continue;

        ESPCategory cat;
        std::string name;
        if (!ClassifyEntity(ent, player.guid, cat, name)) continue;

        Vector3 pos{};
        if (!fnTryGetPos(ent, &pos)) continue;

        float dist = Dist3D(playerPos, pos);
        targets.push_back({ent, pos, dist, cat, name});
    }

    std::sort(targets.begin(), targets.end(), [](const WorldTarget& a, const WorldTarget& b) {
        return a.distance < b.distance;
    });
    return targets;
}

bool Initialize() {
    g_Base = Il2Cpp::GetUnityFrameworkBase();
    if (!g_Base) return false;
    if (!Il2Cpp::EnsureThreadAttached()) return false;
    EnsureEicTypes();
    g_Ready = true;
    return true;
}

bool IsReady() { return g_Ready; }
uint32_t GetCurrentStamina() { return g_Stamina; }
uint32_t GetMaxStamina() { return g_MaxStamina; }
int GetLastEntityCount() { return g_EntityCount; }

static void RunESP(const std::vector<WorldTarget>& targets) {
    if (!g_Config.espEnabled) {
        [[VinCuteMenuController shared] updateESPItems:{}];
        return;
    }

    auto fnMainCam = Fn<void*(*)()>(Offsets::Camera_get_main);
    void* cam = fnMainCam();
    if (!cam) return;

    auto fnW2S = Fn<Vector3(*)(void*, Vector3)>(Offsets::Camera_WorldToScreenPoint);
    CGFloat scale = [UIScreen mainScreen].scale;
    if (scale <= 0.0) scale = 1.0;
    CGSize screenPts = [UIScreen mainScreen].bounds.size;

    std::vector<ESPItem> items;
    items.reserve(targets.size());

    for (const auto& t : targets) {
        if (t.distance > g_Config.espMaxDistance) continue;
        if (t.category == ESP_Fish    && !g_Config.espFish) continue;
        if (t.category == ESP_Bug     && !g_Config.espBug) continue;
        if (t.category == ESP_Seafood && !g_Config.espSeafood) continue;
        if (t.category == ESP_Tree    && !g_Config.espTree) continue;
        if (t.category == ESP_Rock    && !g_Config.espRock) continue;
        if (t.category == ESP_Crop    && !g_Config.espCrop) continue;
        if (t.category == ESP_Drop    && !g_Config.espDrop) continue;
        if (t.category == ESP_NPC     && !g_Config.espNPC) continue;
        if (t.category == ESP_Player  && !g_Config.espPlayer) continue;

        Vector3 sp = fnW2S(cam, t.position);
        if (sp.z <= 0.1f) continue;

        float sx = sp.x / (float)scale;
        float sy = (float)screenPts.height - (sp.y / (float)scale);
        if (sx < -40 || sx > screenPts.width + 40 || sy < -40 || sy > screenPts.height + 40) continue;

        items.push_back({t.name, sx, sy, t.distance, t.category});
    }
    [[VinCuteMenuController shared] updateESPItems:items];
}

static void RunAutoFish(double now, const GameEntity& player, const std::vector<WorldTarget>& targets) {
    if (!g_Config.autoFishNoCast || (now - g_LastFishTick) < g_Config.autoDelay) return;
    g_LastFishTick = now;

    auto fnTryGetRod   = Fn<bool(*)(GameEntity, void**, bool)>(Offsets::Fishing_TryGetRod);
    auto fnGetState    = Fn<int32_t(*)(void*)>(Offsets::FishingRod_get_State);
    auto fnGetCurFish  = Fn<GameEntity(*)(void*)>(Offsets::FishingRod_get_CurFish);
    auto fnOnTouch     = Fn<void(*)(void*)>(Offsets::FishingRod_OnTouch);
    auto fnSetState    = Fn<void(*)(void*, int32_t)>(Offsets::FishingRod_SetFishingState);
    auto fnEatUpdate   = Fn<void(*)(void*)>(Offsets::FishingRod_EatUpdate);
    auto fnNearestFish = Fn<bool(*)(GameEntity, float, bool, GameEntity*, float*)>(Offsets::Fishing_QueryNearestFish);
    auto fnRealGetFish = Fn<void(*)(GameEntity, GameEntity)>(Offsets::Fishing_RealGetFish);
    auto fnIsValid     = Fn<bool(*)(GameEntity*)>(Offsets::Entity_get_IsValid);

    // 1) If holding rod and fish is biting/waiting, finish instantly
    void* rod = nullptr;
    if (fnTryGetRod(player, &rod, false) && rod) {
        int32_t state = fnGetState(rod);
        if (state == FS_Wait || state == FS_Touch || state == FS_Eat || state == FS_Struggle) {
            GameEntity cur = fnGetCurFish(rod);
            if (state == FS_Wait || state == FS_Touch) {
                fnOnTouch(rod);
                fnSetState(rod, FS_Eat);
                fnEatUpdate(rod);
            }
            if (!cur.isNull() && fnIsValid(&cur)) {
                fnRealGetFish(player, cur);
                fnSetState(rod, FS_Success);
                [[VinCuteMenuController shared] addLog:@"[Fish] Instant rod catch"];
                return;
            }
        }
    }

    // 2) No-cast direct catch: query nearest fish or pick nearest ESP_Fish in range
    GameEntity fish{};
    float fishDist = 0.0f;
    if (!fnNearestFish(player, g_Config.autoRange, false, &fish, &fishDist) || fish.isNull() || !fnIsValid(&fish)) {
        for (const auto& t : targets) {
            if (t.category == ESP_Fish && t.distance <= g_Config.autoRange && fnIsValid((GameEntity*)&t.entity)) {
                fish = t.entity;
                fishDist = t.distance;
                break;
            }
        }
    }

    if (!fish.isNull() && fnIsValid(&fish)) {
        fnRealGetFish(player, fish);
        [[VinCuteMenuController shared] addLog:[NSString stringWithFormat:@"[Fish] Caught (%.1fm)", fishDist]];
    }
}

static void RunAutoActions(double now, const GameEntity& player, const std::vector<WorldTarget>& targets) {
    double delay = (double)g_Config.autoDelay;
    auto fnIsValid = Fn<bool(*)(GameEntity*)>(Offsets::Entity_get_IsValid);

    // Auto Catch Bug (Bọ)
    if (g_Config.autoCatchBug && (now - g_LastBugTick) >= delay) {
        g_LastBugTick = now;
        auto fnSendCatch = Fn<void(*)(GameEntity, GameEntity)>(Offsets::InsectNet_SendCatchByNetReq);
        for (const auto& t : targets) {
            if (t.category == ESP_Bug && t.distance <= g_Config.autoRange && fnIsValid((GameEntity*)&t.entity)) {
                fnSendCatch(player, t.entity);
                [[VinCuteMenuController shared] addLog:[NSString stringWithFormat:@"[Bug] %s (%.1fm)", t.name.c_str(), t.distance]];
                break;
            }
        }
    }

    // Auto Catch Seafood (Hải sản)
    if (g_Config.autoCatchSeafood && (now - g_LastSeaTick) >= delay) {
        g_LastSeaTick = now;
        auto fnIsCatchable = Fn<bool(*)(GameEntity)>(Offsets::Creature_IsBioBeachCatchable);
        auto fnSeaHunt     = Fn<void(*)(GameEntity, GameEntity)>(Offsets::SeaHunting_SendSucceededMsg);
        auto fnNetInst     = Fn<void*(*)()>(Offsets::NetHandler_get_instance);
        auto fnPickUp      = Fn<void(*)(void*, uint64_t)>(Offsets::Net_Request_PickUpEntityReq);

        for (const auto& t : targets) {
            if (t.category == ESP_Seafood && t.distance <= g_Config.autoRange && fnIsValid((GameEntity*)&t.entity)) {
                if (fnIsCatchable(t.entity)) {
                    fnSeaHunt(player, t.entity);
                } else {
                    fnSeaHunt(player, t.entity);
                    void* net = fnNetInst();
                    if (net) fnPickUp(net, t.entity.guid);
                }
                [[VinCuteMenuController shared] addLog:[NSString stringWithFormat:@"[Sea] %s (%.1fm)", t.name.c_str(), t.distance]];
                break;
            }
        }
    }

    // Auto Mine Rock (Đập đá)
    if (g_Config.autoMineRock && (now - g_LastMineTick) >= delay) {
        g_LastMineTick = now;
        auto fnAttackMine = Fn<void(*)(GameEntity, GameEntity)>(Offsets::Axe_AttackMineToServer);
        for (const auto& t : targets) {
            if (t.category == ESP_Rock && t.distance <= g_Config.autoRange && fnIsValid((GameEntity*)&t.entity)) {
                fnAttackMine(player, t.entity);
                [[VinCuteMenuController shared] addLog:[NSString stringWithFormat:@"[Mine] %s (%.1fm)", t.name.c_str(), t.distance]];
                break;
            }
        }
    }

    // Auto Shake / Chop Tree (Rung cây / Chặt cây)
    if ((g_Config.autoShakeTree || g_Config.autoChopTree) && (now - g_LastTreeTick) >= delay) {
        g_LastTreeTick = now;
        auto fnAllowShake = Fn<bool(*)()>(Offsets::ShakeTree_IsAllowShakeTree);
        auto fnShakeTree  = Fn<void(*)(GameEntity, GameEntity)>(Offsets::ShakeTree_ShakeTreeCall);
        auto fnAttackTree = Fn<void(*)(GameEntity, GameEntity)>(Offsets::Axe_AttackTreeToServer);

        for (const auto& t : targets) {
            if (t.category == ESP_Tree && t.distance <= g_Config.autoRange && fnIsValid((GameEntity*)&t.entity)) {
                if (g_Config.autoShakeTree && fnAllowShake()) {
                    fnShakeTree(player, t.entity);
                    [[VinCuteMenuController shared] addLog:[NSString stringWithFormat:@"[Tree] Shake %s", t.name.c_str()]];
                }
                if (g_Config.autoChopTree) {
                    fnAttackTree(player, t.entity);
                    [[VinCuteMenuController shared] addLog:[NSString stringWithFormat:@"[Tree] Chop %s", t.name.c_str()]];
                }
                break;
            }
        }
    }

    // Auto Harvest Crop (Thu hoạch nông sản)
    if (g_Config.autoHarvestCrop && (now - g_LastHarvestTick) >= delay) {
        g_LastHarvestTick = now;
        auto fnCanHarvest = Fn<bool(*)(uint64_t)>(Offsets::Farming_CanTargetBeHarvest);
        auto fnDoHarvest  = Fn<void(*)(uint64_t, uint64_t, void*)>(Offsets::Farming_CallHarvestToTarget);
        for (const auto& t : targets) {
            if (t.category == ESP_Crop && t.distance <= g_Config.autoRange && fnCanHarvest(t.entity.guid)) {
                fnDoHarvest(player.guid, t.entity.guid, nullptr);
                [[VinCuteMenuController shared] addLog:[NSString stringWithFormat:@"[Crop] %s", t.name.c_str()]];
                break;
            }
        }
    }

    // Auto Pick Drops / Collectibles (Nhặt đồ rơi, nấm, sương)
    if (g_Config.autoPickDrops && (now - g_LastPickTick) >= delay) {
        g_LastPickTick = now;
        auto fnNetInst = Fn<void*(*)()>(Offsets::NetHandler_get_instance);
        auto fnPickUp  = Fn<void(*)(void*, uint64_t)>(Offsets::Net_Request_PickUpEntityReq);
        void* net = fnNetInst();
        if (net) {
            for (const auto& t : targets) {
                if (t.category == ESP_Drop && t.distance <= g_Config.autoRange && fnIsValid((GameEntity*)&t.entity)) {
                    fnPickUp(net, t.entity.guid);
                    [[VinCuteMenuController shared] addLog:[NSString stringWithFormat:@"[Pick] %s (%.1fm)", t.name.c_str(), t.distance]];
                    break;
                }
            }
        }
    }

    // Auto Eat / Drink (Ăn uống hồi thể lực)
    if (g_Config.autoEatDrink && (now - g_LastEatTick) >= 2.0) {
        g_LastEatTick = now;
        if (g_MaxStamina > 0 && ((float)g_Stamina / (float)g_MaxStamina) < 0.45f) {
            auto fnGetFoodId = Fn<uint32_t(*)()>(Offsets::Cook_GetStaminaFoodItemId);
            auto fnEatOne    = Fn<void(*)(uint64_t, uint32_t)>(Offsets::Food_PlayerEatOneFood);
            uint32_t foodId = fnGetFoodId();
            if (foodId != 0) {
                fnEatOne(player.guid, foodId);
                [[VinCuteMenuController shared] addLog:[NSString stringWithFormat:@"[Eat] %u/%u -> #%u", g_Stamina, g_MaxStamina, foodId]];
            }
        }
    }
}

void TickFrame(double nowSec) {
    if (!g_Ready && !Initialize()) return;
    if (!Il2Cpp::EnsureThreadAttached()) return;

    auto fnGetStam    = Fn<bool(*)(uint32_t*)>(Offsets::Cook_TryGetStamina);
    auto fnGetMaxStam = Fn<bool(*)(uint32_t*)>(Offsets::Cook_TryGetMaxStamina);
    fnGetStam(&g_Stamina);
    fnGetMaxStam(&g_MaxStamina);

    GameEntity player{};
    Vector3 playerPos{};
    if (!GetPlayerAndPos(player, playerPos)) {
        if (g_Config.espEnabled) [[VinCuteMenuController shared] updateESPItems:{}];
        return;
    }

    if (fabsf(g_Config.speedMultiplier - 1.0f) > 0.05f) {
        auto fnGetMoveData = Fn<void*(*)(GameEntity)>(Offsets::Move_GetMoveData);
        auto fnSetSpeed    = Fn<void(*)(void*, float)>(Offsets::Move_SetVelocityScaleRate);
        void* moveData = fnGetMoveData(player);
        if (moveData) fnSetSpeed(moveData, g_Config.speedMultiplier);
    }

    auto targets = CollectTargets(player, playerPos);
    RunESP(targets);
    RunAutoFish(nowSec, player, targets);
    RunAutoActions(nowSec, player, targets);
}

bool TeleportNearest(ESPCategory category) {
    if (!g_Ready && !Initialize()) return false;
    if (!Il2Cpp::EnsureThreadAttached()) return false;

    GameEntity player{};
    Vector3 playerPos{};
    if (!GetPlayerAndPos(player, playerPos)) {
        [[VinCuteMenuController shared] addLog:@"[TP] Player not ready"];
        return false;
    }

    auto targets = CollectTargets(player, playerPos);
    const WorldTarget* best = nullptr;
    for (const auto& t : targets) {
        if (t.category == category) { best = &t; break; } // already sorted by distance
    }
    if (!best) {
        [[VinCuteMenuController shared] addLog:@"[TP] No target nearby"];
        return false;
    }

    Vector3 dir = {playerPos.x - best->position.x, 0.0f, playerPos.z - best->position.z};
    float len = sqrtf(dir.x * dir.x + dir.z * dir.z);
    Vector3 dest = best->position;
    if (len > 0.5f) {
        dest.x += (dir.x / len) * 1.2f;
        dest.z += (dir.z / len) * 1.2f;
    }
    dest.y += 0.35f;

    auto fnTrySetPos = Fn<bool(*)(GameEntity, Vector3, bool, bool, ResolvePosResult*)>(Offsets::Locomotion_TryResolveAndSetPos);
    ResolvePosResult res{};
    bool ok = fnTrySetPos(player, dest, false, true, &res);
    [[VinCuteMenuController shared] addLog:[NSString stringWithFormat:@"[TP] %s (%.1fm)", best->name.c_str(), best->distance]];
    return ok;
}

void TriggerUnstuck() {
    if (!g_Ready && !Initialize()) return;
    if (!Il2Cpp::EnsureThreadAttached()) return;
    auto fnUnstuck = Fn<bool(*)()>(Offsets::CsCommonUtil_Unstuck);
    fnUnstuck();
    [[VinCuteMenuController shared] addLog:@"[Misc] Unstuck executed"];
}

void ApplySpeed() {
    if (!g_Ready && !Initialize()) return;
    auto fnTimeScale = Fn<void(*)(float)>(Offsets::Time_set_timeScale);
    fnTimeScale(g_Config.gameTimeScale);
}

} // namespace GameAPI

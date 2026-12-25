#import <Foundation/Foundation.h>
#import "Menu.h"
#include "Il2Cpp.h"
#include "Offsets.h"
#include <pthread.h>
#include <unistd.h>

static void* MainLoop(void* arg) {
    sleep(4); // Wait for UnityFramework & UIWindow initialization
    [[PetitMenuController shared] setup];
    [[PetitMenuController shared] addLog:@"PetitVIP loaded"];

    while (true) {
        if (g_Config.autoFish) {
            // Auto-fishing tick
        }
        if (g_Config.autoCatchBug) {
            // Auto-bug tick
        }
        if (g_Config.autoMineRock) {
            // Auto-mine tick
        }
        if (g_Config.autoShakeTree) {
            // Auto-shake tree tick
        }
        if (g_Config.autoEatDrink) {
            // Auto-eat/drink tick
        }
        usleep(200000); // 200ms
    }
    return nullptr;
}

__attribute__((constructor))
static void PetitVIPInit() {
    pthread_t thread;
    pthread_create(&thread, nullptr, MainLoop, nullptr);
    pthread_detach(thread);
}

#pragma once
#include <stdint.h>
#include <stddef.h>
#include <dlfcn.h>
#include <mach-o/dyld.h>
#include <string.h>
#include <string>

struct Vector3 {
    float x, y, z;
};

struct Quaternion {
    float x, y, z, w;
};

// Matches [miHoYo.HYG.Entities] public struct Entity (16 bytes)
struct GameEntity {
    uint64_t guid;
    uint32_t serial;
    uint32_t _pad;

    bool isNull() const { return guid == 0; }
};

// Matches E70E8CA3FE7F4B93 (0x78 bytes) for TryResolveAndSetPosition out param
struct ResolvePosResult {
    uint8_t raw[128];
};

// IL2CPP System.Collections.Generic.List<T> memory layout on arm64
struct Il2CppArray {
    void* klass;
    void* monitor;
    void* bounds;
    uintptr_t max_length;
    uint8_t data[1];
};

struct Il2CppList {
    void* klass;
    void* monitor;
    Il2CppArray* items;
    int32_t size;
    int32_t version;
};

struct Il2CppString {
    void* klass;
    void* monitor;
    int32_t length;
    uint16_t chars[1];
};

namespace Il2Cpp {
    typedef void* (*il2cpp_domain_get_t)();
    typedef void* (*il2cpp_thread_attach_t)(void* domain);
    typedef void* (*il2cpp_object_new_t)(void* klass);
    typedef void** (*il2cpp_domain_get_assemblies_t)(void* domain, size_t* size);
    typedef void* (*il2cpp_assembly_get_image_t)(void* assembly);
    typedef void* (*il2cpp_class_from_name_t)(void* image, const char* namespaze, const char* name);
    typedef void* (*il2cpp_class_get_type_t)(void* klass);
    typedef void* (*il2cpp_type_get_object_t)(void* type);

    inline uintptr_t GetUnityFrameworkBase() {
        static uintptr_t cachedBase = 0;
        if (cachedBase) return cachedBase;
        uint32_t count = _dyld_image_count();
        for (uint32_t i = 0; i < count; i++) {
            const char* name = _dyld_get_image_name(i);
            if (name && strstr(name, "UnityFramework")) {
                cachedBase = (uintptr_t)_dyld_get_image_header(i);
                return cachedBase;
            }
        }
        return 0;
    }

    inline bool EnsureThreadAttached() {
        static auto domain_get = (il2cpp_domain_get_t)dlsym(RTLD_DEFAULT, "il2cpp_domain_get");
        static auto thread_attach = (il2cpp_thread_attach_t)dlsym(RTLD_DEFAULT, "il2cpp_thread_attach");
        if (!domain_get || !thread_attach) return false;
        void* domain = domain_get();
        if (!domain) return false;
        thread_attach(domain);
        return true;
    }

    inline void* NewObjectOfClass(const char* ns, const char* klassName) {
        static auto domain_get = (il2cpp_domain_get_t)dlsym(RTLD_DEFAULT, "il2cpp_domain_get");
        static auto get_assemblies = (il2cpp_domain_get_assemblies_t)dlsym(RTLD_DEFAULT, "il2cpp_domain_get_assemblies");
        static auto assembly_image = (il2cpp_assembly_get_image_t)dlsym(RTLD_DEFAULT, "il2cpp_assembly_get_image");
        static auto class_from_name = (il2cpp_class_from_name_t)dlsym(RTLD_DEFAULT, "il2cpp_class_from_name");
        static auto object_new = (il2cpp_object_new_t)dlsym(RTLD_DEFAULT, "il2cpp_object_new");

        if (!domain_get || !get_assemblies || !assembly_image || !class_from_name || !object_new)
            return nullptr;

        void* domain = domain_get();
        if (!domain) return nullptr;

        size_t size = 0;
        void** assemblies = get_assemblies(domain, &size);
        for (size_t i = 0; i < size; i++) {
            void* img = assembly_image(assemblies[i]);
            if (!img) continue;
            void* klass = class_from_name(img, ns, klassName);
            if (klass) return object_new(klass);
        }
        return nullptr;
    }

    inline void* ResolveSystemType(const char* ns, const char* klassName) {
        static auto domain_get = (il2cpp_domain_get_t)dlsym(RTLD_DEFAULT, "il2cpp_domain_get");
        static auto get_assemblies = (il2cpp_domain_get_assemblies_t)dlsym(RTLD_DEFAULT, "il2cpp_domain_get_assemblies");
        static auto assembly_image = (il2cpp_assembly_get_image_t)dlsym(RTLD_DEFAULT, "il2cpp_assembly_get_image");
        static auto class_from_name = (il2cpp_class_from_name_t)dlsym(RTLD_DEFAULT, "il2cpp_class_from_name");
        static auto class_get_type = (il2cpp_class_get_type_t)dlsym(RTLD_DEFAULT, "il2cpp_class_get_type");
        static auto type_get_object = (il2cpp_type_get_object_t)dlsym(RTLD_DEFAULT, "il2cpp_type_get_object");

        if (!domain_get || !get_assemblies || !assembly_image || !class_from_name || !class_get_type || !type_get_object)
            return nullptr;

        void* domain = domain_get();
        if (!domain) return nullptr;

        size_t size = 0;
        void** assemblies = get_assemblies(domain, &size);
        for (size_t i = 0; i < size; i++) {
            void* img = assembly_image(assemblies[i]);
            if (!img) continue;
            void* klass = class_from_name(img, ns, klassName);
            if (!klass) continue;
            void* type = class_get_type(klass);
            if (type) return type_get_object(type);
        }
        return nullptr;
    }

    inline std::string ToStdString(Il2CppString* str) {
        if (!str || str->length <= 0 || str->length > 512) return "";
        std::string out;
        out.reserve((size_t)str->length);
        for (int32_t i = 0; i < str->length; i++) {
            uint16_t c = str->chars[i];
            if (c < 0x80) {
                out.push_back((char)c);
            } else if (c < 0x800) {
                out.push_back((char)(0xC0 | (c >> 6)));
                out.push_back((char)(0x80 | (c & 0x3F)));
            } else {
                out.push_back((char)(0xE0 | (c >> 12)));
                out.push_back((char)(0x80 | ((c >> 6) & 0x3F)));
                out.push_back((char)(0x80 | (c & 0x3F)));
            }
        }
        return out;
    }
}

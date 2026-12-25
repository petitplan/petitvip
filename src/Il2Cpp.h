#pragma once
#include <stdint.h>
#include <stddef.h>
#include <dlfcn.h>
#include <mach-o/dyld.h>
#include <string.h>

struct Vector3 {
    float x, y, z;
};

namespace Il2Cpp {
    typedef void* (*il2cpp_domain_get_t)();
    typedef void** (*il2cpp_domain_get_assemblies_t)(void* domain, size_t* size);
    typedef void* (*il2cpp_assembly_get_image_t)(void* assembly);
    typedef void* (*il2cpp_class_from_name_t)(void* image, const char* namespaze, const char* name);
    typedef void* (*il2cpp_class_get_method_from_name_t)(void* klass, const char* name, int argsCount);
    typedef uintptr_t (*il2cpp_method_get_pointer_t)(void* method);

    inline uintptr_t GetUnityFrameworkBase() {
        uint32_t count = _dyld_image_count();
        for (uint32_t i = 0; i < count; i++) {
            const char* name = _dyld_get_image_name(i);
            if (name && strstr(name, "UnityFramework")) {
                return (uintptr_t)_dyld_get_image_header(i);
            }
        }
        return 0;
    }

    inline uintptr_t ResolveMethod(const char* ns, const char* klassName, const char* methodName, int argsCount) {
        static auto domain_get = (il2cpp_domain_get_t)dlsym(RTLD_DEFAULT, "il2cpp_domain_get");
        static auto get_assemblies = (il2cpp_domain_get_assemblies_t)dlsym(RTLD_DEFAULT, "il2cpp_domain_get_assemblies");
        static auto assembly_image = (il2cpp_assembly_get_image_t)dlsym(RTLD_DEFAULT, "il2cpp_assembly_get_image");
        static auto class_from_name = (il2cpp_class_from_name_t)dlsym(RTLD_DEFAULT, "il2cpp_class_from_name");
        static auto get_method = (il2cpp_class_get_method_from_name_t)dlsym(RTLD_DEFAULT, "il2cpp_class_get_method_from_name");

        if (!domain_get || !get_assemblies || !assembly_image || !class_from_name || !get_method)
            return 0;

        void* domain = domain_get();
        if (!domain) return 0;

        size_t size = 0;
        void** assemblies = get_assemblies(domain, &size);
        for (size_t i = 0; i < size; i++) {
            void* img = assembly_image(assemblies[i]);
            if (!img) continue;
            void* klass = class_from_name(img, ns, klassName);
            if (!klass) continue;
            void* method = get_method(klass, methodName, argsCount);
            if (method) {
                return *(uintptr_t*)method; // MethodInfo->methodPointer
            }
        }
        return 0;
    }
}

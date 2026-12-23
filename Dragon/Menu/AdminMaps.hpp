#pragma once

#include <cstring>
#include <map>

struct CStrLess
{
    bool operator()(const char* a, const char* b) const noexcept
    {
        if (a == b) return false;
        if (!a) return true;
        if (!b) return false;
        return std::strcmp(a, b) < 0;
    }
};

extern std::map<const char*, const wchar_t*, CStrLess> itemsMap;

extern std::map<const char*, const wchar_t*, CStrLess> dinoSpawnsAllOther;

extern std::map<const char*, const wchar_t*, CStrLess> specialDinoSpawnsAllOther;

extern const wchar_t kGiveAllSkinsCmd[];

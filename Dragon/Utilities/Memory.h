#pragma once

#include <mach-o/dyld.h>
#include <mach-o/loader.h>
#include <mach/mach.h>
#include <mach/mach_init.h>
#include <mach/vm_map.h>
#include <type_traits>
#include <utility>
#include "Macros.h"
#include "Core.h"
#include "StringUtils.h"

class IMemoryUtils
{
public:
    static const IMemoryUtils* Get()
    {
        static IMemoryUtils StaticInstance;
        return &StaticInstance;
    }

public:
    template<typename Type>
    inline Type Read(vm_address_t Address) const
    {
        Type OutData{};
        if (Address != 0)
        {
            VMRead_Internal(Address, reinterpret_cast<vm_address_t>(&OutData), sizeof(Type));
        }
        return OutData;
    }

    template<typename Type>
    inline bool Write(vm_address_t Address, Type Data) const
    {
        if (Address == 0)
            return false;
        return VMWrite_Internal(Address, reinterpret_cast<vm_address_t>(&Data), sizeof(Type));
    }

    inline bool IsBadReadPtr(const void* Ptr) const
    {
        if (!Ptr || reinterpret_cast<uintptr_t>(Ptr) < 0x1000)
            return true;

        uint8_t Data = 0;
        vm_size_t Size = 0;

        kern_return_t KR = vm_read_overwrite(mach_task_self_, (vm_address_t)Ptr, 1, (vm_address_t)&Data, &Size);
        return (KR != KERN_SUCCESS || Size != 1);
    }

    inline bool IsBadReadPtr(const vm_address_t Ptr) const
    {
        return IsBadReadPtr(reinterpret_cast<const void*>(Ptr));
    }

    bool VirtualProtect(vm_address_t Address, vm_size_t Size, vm_prot_t NewProtection) const
    {
        if (Address == 0 || Size == 0)
            return false;
        return vm_protect(mach_task_self_, Address, Size, FALSE, NewProtection) == KERN_SUCCESS;
    }

    void GetSegmentInfo(const mach_header_64* Header, const char* SegName, uint64* Start, uint64* End) const
    {
        if (Start) *Start = 0;
        if (End) *End = 0;
        if (!Header || !SegName || !Start || !End)
            return;

        const uint8_t* p = (const uint8_t*)Header + sizeof(mach_header_64);
        for (uint32_t i = 0; i < Header->ncmds; i++)
        {
            const struct load_command* lc = (const struct load_command*)p;
            if (lc->cmdsize == 0)
                break;

            if (lc->cmd == LC_SEGMENT_64)
            {
                const struct segment_command_64* s = (const struct segment_command_64*)p;
                if (TStringUtils<char>::Strcmp(s->segname, SegName) == 0)
                {
                    uintptr_t Base = (uintptr_t)Header + s->vmaddr;
                    *Start = Base;
                    *End   = Base + s->vmsize;
                    return;
                }
            }
            p += lc->cmdsize;
        }
    }

public:
    struct DyldInfo
    {
        const mach_header_64 *Header;
        intptr VMAddrSlide;
        uint32 Index;
        const char* Path;

        DyldInfo() : Header(nullptr), VMAddrSlide(0), Index(UINT32_MAX), Path(nullptr) {}
        DyldInfo(const char* _Name) : Header(nullptr), VMAddrSlide(0), Index(UINT32_MAX), Path(nullptr)
        {
            if (!_Name)
                return;

            const uint32 count = _dyld_image_count();
            for (uint32 i = 0; i < count; ++i)
            {
                const char* ImageName = _dyld_get_image_name(i);
                if (ImageName && TStringUtils<char>::Strstr(ImageName, _Name))
                {
                    this->Index = i;
                    this->Header = (const mach_header_64*)_dyld_get_image_header(i);
                    this->VMAddrSlide = _dyld_get_image_vmaddr_slide(i);
                    this->Path = ImageName;
                    break;
                }
            }
        }

        void *GetAddress(uint64 Offset) const
        {
            return reinterpret_cast<void*>(GetBaseAddress() + Offset);
        }

        uint64 GetOffset(void *Address) const
        {
            return reinterpret_cast<uint64>(Address) - GetBaseAddress();
        }

        intptr GetBaseAddress() const
        {
            return VMAddrSlide;
        }
    };

    static DyldInfo GetDyldInfo(const char* Name)
    {
        return DyldInfo(Name);
    }

private:
    bool VMRead_Internal(vm_address_t Address, vm_address_t Buffer, unsigned int Length) const
    {
        vm_size_t Size = 0;
        kern_return_t ErrorCode = vm_read_overwrite(mach_task_self_, Address, Length, Buffer, &Size);
        return ErrorCode == KERN_SUCCESS && Size == Length;
    }

    bool VMWrite_Internal(vm_address_t Address, vm_address_t Buffer, unsigned int Length) const
    {
        kern_return_t ErrorCode = vm_write(mach_task_self_, Address, Buffer, Length);
        return ErrorCode == KERN_SUCCESS;
    }
};

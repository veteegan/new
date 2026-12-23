#pragma once

#include "Memory.h"

template<typename FuncType>
class VMTHookManager
{
private:
    FuncType* OriginalFunction = nullptr;
    FuncType* NewFunction = nullptr;
    int32 FunctionIndex = 0;

public:
    VMTHookManager(FuncType* NewFunc, int32 Index)
        : OriginalFunction(nullptr), NewFunction(NewFunc), FunctionIndex(Index) {}
    explicit VMTHookManager(FuncType* NewFunc)
        : OriginalFunction(nullptr), NewFunction(NewFunc), FunctionIndex(0) {}

    void Swap(void* Class)
    {
        if (!Class || !NewFunction || FunctionIndex < 0)
            return;

        void** VTable = *reinterpret_cast<void***>(Class);
        if (!VTable || VTable[FunctionIndex] == reinterpret_cast<void*>(NewFunction))
            return;

        OriginalFunction = reinterpret_cast<FuncType*>(VTable[FunctionIndex]);

        void** Slot = &VTable[FunctionIndex];
        if (IMemoryUtils::Get()->VirtualProtect(reinterpret_cast<vm_address_t>(Slot), sizeof(void*), VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY))
        {
            *Slot = reinterpret_cast<void*>(NewFunction);
            IMemoryUtils::Get()->VirtualProtect(reinterpret_cast<vm_address_t>(Slot), sizeof(void*), VM_PROT_READ);
        }
    }

    void SwapInstanceless(void* AddressInVTable)
    {
        if (!AddressInVTable || !NewFunction)
            return;

        if (NewFunction == *reinterpret_cast<FuncType**>(AddressInVTable))
            return;

        OriginalFunction = *reinterpret_cast<FuncType**>(AddressInVTable);
        if (IMemoryUtils::Get()->VirtualProtect(reinterpret_cast<vm_address_t>(AddressInVTable), sizeof(void*), VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY))
        {
            *reinterpret_cast<void**>(AddressInVTable) = reinterpret_cast<void*>(NewFunction);
            IMemoryUtils::Get()->VirtualProtect(reinterpret_cast<vm_address_t>(AddressInVTable), sizeof(void*), VM_PROT_READ);
        }
    }

    void ResetInstanceless(void* AddressInVTable)
    {
        if (!AddressInVTable || !OriginalFunction)
            return;

        if (NewFunction != *reinterpret_cast<FuncType**>(AddressInVTable))
            return;

        if (IMemoryUtils::Get()->VirtualProtect(reinterpret_cast<vm_address_t>(AddressInVTable), sizeof(void*), VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY))
        {
            *reinterpret_cast<void**>(AddressInVTable) = reinterpret_cast<void*>(OriginalFunction);
            IMemoryUtils::Get()->VirtualProtect(reinterpret_cast<vm_address_t>(AddressInVTable), sizeof(void*), VM_PROT_READ);
        }
    }

    void Reset(void* Class)
    {
        if (!Class || !OriginalFunction || FunctionIndex < 0)
            return;

        void** VTable = *reinterpret_cast<void***>(Class);
        if (!VTable || VTable[FunctionIndex] != reinterpret_cast<void*>(NewFunction))
            return;

        void** Slot = &VTable[FunctionIndex];
        if (IMemoryUtils::Get()->VirtualProtect(reinterpret_cast<vm_address_t>(Slot), sizeof(void*), VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY))
        {
            *Slot = reinterpret_cast<void*>(OriginalFunction);
            IMemoryUtils::Get()->VirtualProtect(reinterpret_cast<vm_address_t>(Slot), sizeof(void*), VM_PROT_READ);
        }
    }

    template<typename... Args>
    auto InvokeOriginal(Args&&... args) const -> decltype(auto)
    {
        if constexpr (std::is_void_v<std::invoke_result_t<FuncType&, Args...>>)
        {
            if (OriginalFunction)
                (*OriginalFunction)(std::forward<Args>(args)...);
        }
        else
        {
            if (!OriginalFunction)
                return std::invoke_result_t<FuncType&, Args...>{};
            return (*OriginalFunction)(std::forward<Args>(args)...);
        }
    }
};

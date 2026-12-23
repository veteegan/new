#pragma once

#include <string>
#include <utility>
#include "Format/format.h"

#ifdef __APPLE__
#include <os/log.h>
#endif

class OSLogManager
{
public:
    OSLogManager() = delete;
    OSLogManager(const char* Subsystem, const char* Category)
    {
#ifdef __APPLE__
        Handle = (Subsystem && Category) ? os_log_create(Subsystem, Category) : OS_LOG_DEFAULT;
#else
        (void)Subsystem;
        (void)Category;
#endif
    }

    template<typename... Args>
    void Log(fmt::format_string<Args...> Fmt, Args&&... args)
    {
        try
        {
            std::string LogMessage = fmt::format(Fmt, std::forward<Args>(args)...);
#ifdef __APPLE__
            if (Handle)
            {
                os_log(Handle, "%{public}s", LogMessage.c_str());
            }
#endif
        }
        catch (...)
        {
        }
    }

private:
#ifdef __APPLE__
    os_log_t Handle = nullptr;
#endif
};

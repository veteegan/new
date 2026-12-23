#pragma once

#ifdef __cplusplus
extern "C" {
#endif

void DRG_OpenURL(const char *url);
#define OpenURL DRG_OpenURL

#ifdef __cplusplus
}
#endif

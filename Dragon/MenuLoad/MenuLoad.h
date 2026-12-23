#pragma once

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface DRGOverlayWindow : UIWindow
@end

@interface DRGMenuLoad : NSObject
@end

@interface DRGMenuInteraction : UIView
@end

NS_ASSUME_NONNULL_END

#ifdef __cplusplus
inline DRGOverlayWindow* _Nullable GOverlayWindow = nullptr;
#endif

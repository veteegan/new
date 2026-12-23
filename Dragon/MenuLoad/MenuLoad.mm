#import <UIKit/UIKit.h>
#import <ImageIO/ImageIO.h>

#include "Includes.h"
#include "../Menu/Map.h"

@interface MenuLoad()

@property (nonatomic, strong) ImGuiDrawView* ImGuiView;
@property (nonatomic, strong) UIImage* CachedGifImage;

- (ImGuiDrawView*)GetImGuiDrawView;
- (void)InitializeGestureRecognizers;

@end

static MenuLoad* GExtraInfo = nil;

static UIWindow* GetActiveKeyWindow(void)
{
    UIApplication* app = [UIApplication sharedApplication];
    if (!app)
        return nil;

    if (@available(iOS 13.0, *))
    {
        for (UIScene* scene in app.connectedScenes)
        {
            if (scene.activationState != UISceneActivationStateForegroundActive)
                continue;
            if (![scene isKindOfClass:[UIWindowScene class]])
                continue;

            UIWindowScene* windowScene = (UIWindowScene*)scene;
            for (UIWindow* window in windowScene.windows)
            {
                if (window.isKeyWindow)
                    return window;
            }
            if (windowScene.windows.firstObject)
                return windowScene.windows.firstObject;
        }
    }

    for (UIWindow* window in app.windows)
    {
        if (window.isKeyWindow)
            return window;
    }
    return app.windows.firstObject;
}

@interface MenuInteraction()

@end

@implementation MenuInteraction

- (BOOL)pointInside:(CGPoint)InPoint withEvent:(UIEvent*)InEvent
{
    if (MenDeal)
    {
        ImGuiContext* Context = ImGui::GetCurrentContext();

        if (Context)
        {
            const ImVector<ImGuiWindow*>& Windows = Context->Windows;
            for (int i = 0; i < Windows.Size; ++i)
            {
                ImGuiWindow* CurrentWindow = Windows[i];
                if (!CurrentWindow)
                    continue;

                if (CurrentWindow->Active && !(CurrentWindow->Flags & ImGuiWindowFlags_NoInputs))
                {
                    CGRect TouchableArea = CGRectMake(CurrentWindow->Pos.x, CurrentWindow->Pos.y, CurrentWindow->Size.x, CurrentWindow->Size.y);
                    if (CGRectContainsPoint(TouchableArea, InPoint))
                    {
                        return [super pointInside:InPoint withEvent:InEvent];
                    }
                }
            }
        }
    }

    if (settings.MapEnabled)
    {
        Map& map = Map::GetInstance();

        ImVec2 widgetPos  = map.GetWidgetPosition();
        float  widgetSize = map.GetWidgetSize();
        CGRect widgetRect = CGRectMake(widgetPos.x, widgetPos.y, widgetSize, widgetSize);

        if (map.IsVisible())
        {
            ImVec2 mapPos  = map.GetMapPosition();
            float  mapSize = settings.MapSetting.MapSize;
            CGRect mapRect = CGRectMake(mapPos.x, mapPos.y, mapSize, mapSize);

            if (CGRectContainsPoint(widgetRect, InPoint) || CGRectContainsPoint(mapRect, InPoint))
            {
                return [super pointInside:InPoint withEvent:InEvent];
            }
        }
        else if (CGRectContainsPoint(widgetRect, InPoint))
        {
            return [super pointInside:InPoint withEvent:InEvent];
        }
    }

    return NO;
}

- (void)touchesBegan:(NSSet<UITouch*>*)InTouches withEvent:(UIEvent*)InEvent
{
    ImGuiDrawView* drawView = [GExtraInfo GetImGuiDrawView];
    if (drawView && InEvent)
        [drawView updateIOWithTouchEvent:InEvent];
}

- (void)touchesMoved:(NSSet<UITouch*>*)InTouches withEvent:(UIEvent*)InEvent
{
    ImGuiDrawView* drawView = [GExtraInfo GetImGuiDrawView];
    if (drawView && InEvent)
        [drawView updateIOWithTouchEvent:InEvent];
}

- (void)touchesCancelled:(NSSet<UITouch*>*)InTouches withEvent:(UIEvent*)InEvent
{
    ImGuiDrawView* drawView = [GExtraInfo GetImGuiDrawView];
    if (drawView && InEvent)
        [drawView updateIOWithTouchEvent:InEvent];
}

- (void)touchesEnded:(NSSet<UITouch*>*)InTouches withEvent:(UIEvent*)InEvent
{
    ImGuiDrawView* drawView = [GExtraInfo GetImGuiDrawView];
    if (drawView && InEvent)
        [drawView updateIOWithTouchEvent:InEvent];
}

@end

@implementation MenuLoad

bool bIsMenuOpened = false;

- (ImGuiDrawView*)GetImGuiDrawView
{
    return _ImGuiView;
}

static void InitializeMenuWithRetry(int remainingAttempts)
{
    UIWindow* keyWindow = GetActiveKeyWindow();
    UIView* mainView = keyWindow.rootViewController.view ?: keyWindow;

    if (!mainView)
    {
        if (remainingAttempts > 0)
        {
            CallAfterSeconds(1)
            {
                InitializeMenuWithRetry(remainingAttempts - 1);
            });
        }
        return;
    }

    if (!GExtraInfo)
    {
        GExtraInfo = [MenuLoad new];
        [GExtraInfo InitializeGestureRecognizers];
    }
}

+ (void)load
{
    [super load];

    CallAfterSeconds(3)
    {
        settings.Load();
        InitializeMenuWithRetry(10);
    });
}

- (void)InitializeGestureRecognizers
{
    UIWindow* keyWindow = GetActiveKeyWindow();
    UIView* const MainApplicationView = keyWindow.rootViewController.view ?: keyWindow;
    if (!MainApplicationView)
        return;

    const CGRect ScreenBounds = [[UIScreen mainScreen] bounds];

    [self SetupHiddenRecordingComponents:ScreenBounds InWindow:keyWindow];
    [self InitializeImGuiDrawSystemInFallbackView:MainApplicationView];
    [self SetupTouchInteractionLayer:MainApplicationView];
    [self LoadAnimatedMenuButton:MainApplicationView];
    [self SetupInvisibleDraggableButton:MainApplicationView];
    [self CreateSwitches:ScreenBounds InWindow:keyWindow];
}

- (void)SetupHiddenRecordingComponents:(CGRect)InScreenBounds InWindow:(UIWindow*)InWindow
{
    GHideRecordTextField = [[UITextField alloc] initWithFrame:InScreenBounds];
    UIView* containerView = [[UIView alloc] initWithFrame:InScreenBounds];
    containerView.backgroundColor = [UIColor clearColor];
    containerView.userInteractionEnabled = YES;
    GHideRecordTextField.secureTextEntry = settings.StreamerMode;
    [containerView addSubview:GHideRecordTextField];

    CALayer* const TextFieldLayer = GHideRecordTextField.layer;
    id firstSublayerDelegate = TextFieldLayer.sublayers.firstObject.delegate;

    if (firstSublayerDelegate && [firstSublayerDelegate isKindOfClass:[UIView class]])
    {
        GHideRecordView = (UIView*)firstSublayerDelegate;
        GHideRecordView.frame = InScreenBounds;
        GHideRecordView.backgroundColor = [UIColor clearColor];
        GHideRecordView.userInteractionEnabled = YES;
    }
    else
    {
        GHideRecordView = containerView;
    }

    if (GHideRecordView && InWindow)
    {
        [InWindow addSubview:GHideRecordView];
    }
}

- (void)InitializeImGuiDrawSystemInFallbackView:(UIView*)FallbackView
{
    if (!_ImGuiView)
    {
        _ImGuiView = [[ImGuiDrawView alloc] init];
    }

    if (!_ImGuiView || !_ImGuiView.view)
        return;

    // Open menu directly on launch so the user enters the interface immediately
    [ImGuiDrawView showChange:YES];

    UIView* hostView = GHideRecordView ?: FallbackView;
    if (hostView)
    {
        [hostView addSubview:_ImGuiView.view];
    }
}

- (void)SetupTouchInteractionLayer:(UIView*)InMainView
{
    if (!InMainView)
        return;

    GMenuTouchView = [[MenuInteraction alloc] initWithFrame:InMainView.bounds];
    GMenuTouchView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    GMenuTouchView.backgroundColor = [UIColor clearColor];
    [InMainView addSubview:GMenuTouchView];
}

- (UIImage*)CreateDefaultMenuButtonImage:(CGFloat)ButtonSize
{
    CGSize canvasSize = CGSizeMake(ButtonSize, ButtonSize);
    UIGraphicsBeginImageContextWithOptions(canvasSize, NO, [UIScreen mainScreen].scale);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx)
    {
        UIGraphicsEndImageContext();
        return nil;
    }

    CGRect rect = CGRectInset(CGRectMake(0, 0, ButtonSize, ButtonSize), 2.0f, 2.0f);
    UIBezierPath* path = [UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:ButtonSize * 0.32f];
    [[UIColor colorWithRed:0.04f green:0.09f blue:0.13f alpha:0.85f] setFill];
    [path fill];

    [[UIColor colorWithRed:0.02f green:0.91f blue:0.92f alpha:0.90f] setStroke];
    path.lineWidth = 2.0f;
    [path stroke];

    NSDictionary* attrs = @{
        NSFontAttributeName: [UIFont boldSystemFontOfSize:14.0f],
        NSForegroundColorAttributeName: [UIColor colorWithRed:0.77f green:0.91f blue:0.98f alpha:1.0f]
    };
    NSString* badge = @"DRG";
    CGSize textSize = [badge sizeWithAttributes:attrs];
    CGRect textRect = CGRectMake(
        (ButtonSize - textSize.width) * 0.5f,
        (ButtonSize - textSize.height) * 0.5f,
        textSize.width,
        textSize.height
    );
    [badge drawInRect:textRect withAttributes:attrs];

    UIImage* img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return img;
}

- (void)LoadAnimatedMenuButton:(UIView*)InMainView
{
    if (!InMainView)
        return;

    UIImage* buttonImage = [self CreateDefaultMenuButtonImage:56.0f];
    if (buttonImage)
    {
        self.CachedGifImage = buttonImage;
        [self CreateVisibleMenuButton:buttonImage InMainView:InMainView];
    }
}

- (void)SetupInvisibleDraggableButton:(UIView*)InMainView
{
    if (!InMainView)
        return;

    const CGFloat ButtonSize = 56.0f;
    const CGFloat Margin = 20.0f;
    const CGRect defaultFrame = GVisibleMenuButton
        ? GVisibleMenuButton.frame
        : CGRectMake(Margin, CGRectGetMidY(InMainView.bounds) - ButtonSize * 0.5f, ButtonSize, ButtonSize);

    GInvisibleMenuButton = [UIButton buttonWithType:UIButtonTypeCustom];
    GInvisibleMenuButton.frame = defaultFrame;
    GInvisibleMenuButton.backgroundColor = [UIColor clearColor];

    [GInvisibleMenuButton addTarget:self
                             action:@selector(OnButtonDragged:withEvent:)
                   forControlEvents:UIControlEventTouchDragInside];

    UITapGestureRecognizer* MenuTapGesture = [[UITapGestureRecognizer alloc]
                                             initWithTarget:self
                                             action:@selector(OnMenuButtonTapped:)];
    [GInvisibleMenuButton addGestureRecognizer:MenuTapGesture];
    [InMainView addSubview:GInvisibleMenuButton];
}

- (void)CreateVisibleMenuButton:(UIImage*)InAnimatedImage InMainView:(UIView*)InMainView
{
    if (!InMainView)
        return;

    const CGFloat ButtonSize = 56.0f;
    const CGFloat Margin = 20.0f;
    const CGFloat CornerRadius = 18.0f;

    GVisibleMenuButton = [UIButton buttonWithType:UIButtonTypeCustom];
    GVisibleMenuButton.frame = CGRectMake(
        Margin,
        CGRectGetMidY(InMainView.bounds) - ButtonSize * 0.5f,
        ButtonSize,
        ButtonSize
    );
    GVisibleMenuButton.backgroundColor = [UIColor clearColor];
    GVisibleMenuButton.layer.cornerRadius = CornerRadius;
    GVisibleMenuButton.clipsToBounds = YES;
    GVisibleMenuButton.userInteractionEnabled = NO;
    if (InAnimatedImage)
    {
        [GVisibleMenuButton setImage:InAnimatedImage forState:UIControlStateNormal];
    }

    UIView* hostView = GHideRecordView ?: InMainView;
    [hostView addSubview:GVisibleMenuButton];
}

- (void)CreateSwitches:(CGRect)ScreenBounds InWindow:(UIWindow*)InWindow
{
    if (!InWindow)
        return;

    // AutoFireSwitch
    AutoFireSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    AutoFireSwitch.frame = CGRectMake(ScreenBounds.size.width - 53, CGRectGetMidY(ScreenBounds) - 16, 51, 31);
    AutoFireSwitch.hidden = YES;
    [InWindow addSubview:AutoFireSwitch];

    // HideDrawSwitch
    HideDrawSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    HideDrawSwitch.frame = CGRectMake(ScreenBounds.size.width - 53, 35, 51, 31);
    HideDrawSwitch.hidden = YES;
    [InWindow addSubview:HideDrawSwitch];

    // AimlockSwitch
    AimlockSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    AimlockSwitch.frame = CGRectMake(ScreenBounds.size.width - 53, CGRectGetMidY(ScreenBounds) + 16, 51, 31);
    AimlockSwitch.hidden = YES;
    [InWindow addSubview:AimlockSwitch];

    // FreezeSwitch
    FreezeSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    FreezeSwitch.frame = CGRectMake(53, CGRectGetMidY(ScreenBounds), 51, 31);
    FreezeSwitch.hidden = YES;
    [InWindow addSubview:FreezeSwitch];
}

- (UIImage* _Nullable)ProcessAnimatedImageData:(NSData* _Nonnull)InImageData
{
    if (!InImageData || InImageData.length == 0)
    {
        return nil;
    }

    CGImageSourceRef ImageSource = CGImageSourceCreateWithData((__bridge CFDataRef)InImageData, NULL);
    if (!ImageSource)
    {
        return nil;
    }

    const size_t FrameCount = CGImageSourceGetCount(ImageSource);
    if (FrameCount == 0)
    {
        CFRelease(ImageSource);
        return nil;
    }

    NSMutableArray<UIImage*>* FrameImages = [NSMutableArray arrayWithCapacity:FrameCount];
    NSTimeInterval TotalAnimationDuration = 0.0;

    for (size_t FrameIndex = 0; FrameIndex < FrameCount; FrameIndex++)
    {
        @autoreleasepool
        {
            const CGImageRef _Nullable CurrentFrameRef = CGImageSourceCreateImageAtIndex(ImageSource, FrameIndex, NULL);
            if (!CurrentFrameRef)
            {
                continue;
            }

            NSDictionary* FrameProperties = (__bridge_transfer NSDictionary*)CGImageSourceCopyPropertiesAtIndex(ImageSource, FrameIndex, NULL);
            NSDictionary* GifFrameProperties = FrameProperties[(NSString* _Nonnull)kCGImagePropertyGIFDictionary];

            NSNumber* FrameDelayTime = GifFrameProperties[(NSString* _Nonnull)kCGImagePropertyGIFUnclampedDelayTime];
            if (!FrameDelayTime)
            {
                FrameDelayTime = GifFrameProperties[(NSString* _Nonnull)kCGImagePropertyGIFDelayTime];
            }

            const float MinFrameDuration = 0.011f;
            const float DefaultFrameDuration = 0.100f;
            if (!FrameDelayTime || FrameDelayTime.floatValue < MinFrameDuration)
            {
                FrameDelayTime = @(DefaultFrameDuration);
            }

            TotalAnimationDuration += FrameDelayTime.floatValue;

            UIImage* ProcessedFrameImage = [UIImage imageWithCGImage:CurrentFrameRef
                                                               scale:[UIScreen mainScreen].scale
                                                         orientation:UIImageOrientationUp];
            if (ProcessedFrameImage)
            {
                [FrameImages addObject:ProcessedFrameImage];
            }

            CGImageRelease(CurrentFrameRef);
        }
    }

    CFRelease(ImageSource);

    if (FrameImages.count == 0)
    {
        return nil;
    }

    if (TotalAnimationDuration <= 0.0)
    {
        constexpr float DefaultFPS = 10.0f;
        TotalAnimationDuration = (1.0f / DefaultFPS) * FrameImages.count;
    }

    return [UIImage animatedImageWithImages:FrameImages duration:TotalAnimationDuration];
}

- (void)OnMenuButtonTapped:(UITapGestureRecognizer*)InTapGesture
{
    if (InTapGesture && InTapGesture.state == UIGestureRecognizerStateEnded)
    {
        const BOOL bCurrentMenuVisibility = [ImGuiDrawView isMenuShowing];

        if (bCurrentMenuVisibility)
        {
            settings.Save();
        }

        [ImGuiDrawView showChange:!bCurrentMenuVisibility];
    }
}

- (void)OnButtonDragged:(UIButton*)InDraggedButton withEvent:(UIEvent*)InDragEvent
{
    if (!InDraggedButton || !InDragEvent)
        return;

    UITouch* DragTouch = [[InDragEvent touchesForView:InDraggedButton] anyObject];
    if (!DragTouch)
        return;

    const CGPoint PreviousTouchLocation = [DragTouch previousLocationInView:InDraggedButton];
    const CGPoint CurrentTouchLocation = [DragTouch locationInView:InDraggedButton];
    const CGFloat HorizontalDelta = CurrentTouchLocation.x - PreviousTouchLocation.x;
    const CGFloat VerticalDelta = CurrentTouchLocation.y - PreviousTouchLocation.y;

    InDraggedButton.center = CGPointMake(
        InDraggedButton.center.x + HorizontalDelta,
        InDraggedButton.center.y + VerticalDelta
    );

    UIWindow* keyWindow = GetActiveKeyWindow();
    const CGRect ScreenBounds = keyWindow.rootViewController.view
        ? keyWindow.rootViewController.view.bounds
        : [[UIScreen mainScreen] bounds];
    [self ClampButtonToScreenBounds:InDraggedButton WithScreenBounds:ScreenBounds];

    if (GVisibleMenuButton)
    {
        GVisibleMenuButton.center = InDraggedButton.center;
        GVisibleMenuButton.frame = InDraggedButton.frame;
    }
}

- (void)ClampButtonToScreenBounds:(UIButton*)InButton WithScreenBounds:(CGRect)InScreenBounds
{
    if (!InButton)
        return;

    CGPoint ClampedCenter = InButton.center;

    if (ClampedCenter.x < 0)
    {
        ClampedCenter.x = 0;
    }
    else if (ClampedCenter.x > InScreenBounds.size.width)
    {
        ClampedCenter.x = InScreenBounds.size.width;
    }

    if (ClampedCenter.y < 0)
    {
        ClampedCenter.y = 0;
    }
    else if (ClampedCenter.y > InScreenBounds.size.height)
    {
        ClampedCenter.y = InScreenBounds.size.height;
    }

    InButton.center = ClampedCenter;
}

@end

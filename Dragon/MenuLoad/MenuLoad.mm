#import <UIKit/UIKit.h>
#import <ImageIO/ImageIO.h>
#include <atomic>

#include "Includes.h"
#include "../Menu/Map.h"

@interface DRGMenuLoad ()

@property (nonatomic, strong) DRGImGuiDrawView* ImGuiView;
@property (nonatomic, strong) UIImage* CachedButtonImage;
@property (nonatomic, assign) BOOL bInitialized;

- (DRGImGuiDrawView*)GetImGuiDrawView;
- (void)InitializeOverlayInScene:(UIWindowScene* _Nullable)WindowScene fallbackWindow:(UIWindow* _Nullable)FallbackWindow;

@end

static DRGMenuLoad* GDRGMenuController = nil;
static std::atomic<bool> GDRGObserversRegistered{false};

static UIWindowScene* _Nullable GetActiveWindowScene(void) API_AVAILABLE(ios(13.0))
{
    UIApplication* app = [UIApplication sharedApplication];
    if (!app)
        return nil;

    UIWindowScene* fallbackScene = nil;
    for (UIScene* scene in app.connectedScenes)
    {
        if (![scene isKindOfClass:[UIWindowScene class]])
            continue;
        UIWindowScene* ws = (UIWindowScene*)scene;
        if (ws.activationState == UISceneActivationStateForegroundActive)
            return ws;
        if (!fallbackScene)
            fallbackScene = ws;
    }
    return fallbackScene;
}

static UIWindow* _Nullable GetActiveKeyWindow(void)
{
    UIApplication* app = [UIApplication sharedApplication];
    if (!app)
        return nil;

    if (@available(iOS 13.0, *))
    {
        UIWindowScene* ws = GetActiveWindowScene();
        if (ws)
        {
            for (UIWindow* window in ws.windows)
            {
                if (window != GOverlayWindow && window.isKeyWindow)
                    return window;
            }
            for (UIWindow* window in ws.windows)
            {
                if (window != GOverlayWindow && !window.hidden)
                    return window;
            }
        }
    }

    for (UIWindow* window in app.windows)
    {
        if (window != GOverlayWindow && window.isKeyWindow)
            return window;
    }
    for (UIWindow* window in app.windows)
    {
        if (window != GOverlayWindow && !window.hidden)
            return window;
    }
    return nil;
}

static BOOL PointHitsInteractiveOverlay(CGPoint InPoint)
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
                    CGRect TouchableArea = CGRectMake(
                        CurrentWindow->Pos.x,
                        CurrentWindow->Pos.y,
                        CurrentWindow->Size.x,
                        CurrentWindow->Size.y
                    );
                    if (CGRectContainsPoint(TouchableArea, InPoint))
                    {
                        return YES;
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
                return YES;
            }
        }
        else if (CGRectContainsPoint(widgetRect, InPoint))
        {
            return YES;
        }
    }

    return NO;
}

@implementation DRGOverlayWindow

- (UIView* _Nullable)hitTest:(CGPoint)point withEvent:(UIEvent* _Nullable)event
{
    // If an alert / modal view controller is presented on top of our overlay root VC, let UIKit handle it normally
    if (self.rootViewController && self.rootViewController.presentedViewController != nil)
    {
        return [super hitTest:point withEvent:event];
    }

    // Always allow tapping/dragging the floating menu toggle button
    if (GInvisibleMenuButton && !GInvisibleMenuButton.hidden)
    {
        CGPoint btnPoint = [GInvisibleMenuButton convertPoint:point fromView:self];
        if ([GInvisibleMenuButton pointInside:btnPoint withEvent:event])
        {
            return GInvisibleMenuButton;
        }
    }

    // Allow interacting with any visible quick-toggle UISwitch controls
    UIView* switches[4] = { AutoFireSwitch, HideDrawSwitch, AimlockSwitch, FreezeSwitch };
    for (int i = 0; i < 4; ++i)
    {
        UIView* sw = switches[i];
        if (sw && !sw.hidden)
        {
            CGPoint swPoint = [sw convertPoint:point fromView:self];
            if ([sw pointInside:swPoint withEvent:event])
            {
                return sw;
            }
        }
    }

    // Forward touches inside active ImGui windows or minimap to our touch view
    if (GMenuTouchView && PointHitsInteractiveOverlay(point))
    {
        return GMenuTouchView;
    }

    // Pass all other touches cleanly through to the underlying game window
    return nil;
}

@end

@implementation DRGMenuInteraction

- (BOOL)pointInside:(CGPoint)InPoint withEvent:(UIEvent*)InEvent
{
    if (PointHitsInteractiveOverlay(InPoint))
    {
        return [super pointInside:InPoint withEvent:InEvent];
    }
    return NO;
}

- (void)touchesBegan:(NSSet<UITouch*>*)InTouches withEvent:(UIEvent*)InEvent
{
    DRGImGuiDrawView* drawView = [GDRGMenuController GetImGuiDrawView];
    if (drawView && InEvent)
        [drawView updateIOWithTouchEvent:InEvent];
}

- (void)touchesMoved:(NSSet<UITouch*>*)InTouches withEvent:(UIEvent*)InEvent
{
    DRGImGuiDrawView* drawView = [GDRGMenuController GetImGuiDrawView];
    if (drawView && InEvent)
        [drawView updateIOWithTouchEvent:InEvent];
}

- (void)touchesCancelled:(NSSet<UITouch*>*)InTouches withEvent:(UIEvent*)InEvent
{
    DRGImGuiDrawView* drawView = [GDRGMenuController GetImGuiDrawView];
    if (drawView && InEvent)
        [drawView updateIOWithTouchEvent:InEvent];
}

- (void)touchesEnded:(NSSet<UITouch*>*)InTouches withEvent:(UIEvent*)InEvent
{
    DRGImGuiDrawView* drawView = [GDRGMenuController GetImGuiDrawView];
    if (drawView && InEvent)
        [drawView updateIOWithTouchEvent:InEvent];
}

@end

@implementation DRGMenuLoad

- (DRGImGuiDrawView*)GetImGuiDrawView
{
    return _ImGuiView;
}

static void EnsureOverlayInitializedOnMainThread(int remainingAttempts)
{
    dispatch_block_t initBlock = ^{
        @try
        {
            try
            {
                if (GDRGMenuController && GDRGMenuController.bInitialized)
                {
                    if (GOverlayWindow)
                    {
                        GOverlayWindow.hidden = NO;
                        GOverlayWindow.windowLevel = UIWindowLevelAlert + 100.0f;
                    }
                    return;
                }

                UIWindowScene* activeScene = nil;
                if (@available(iOS 13.0, *))
                {
                    activeScene = GetActiveWindowScene();
                }
                UIWindow* keyWindow = GetActiveKeyWindow();

                if (!activeScene && !keyWindow)
                {
                    if (remainingAttempts > 0)
                    {
                        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                            EnsureOverlayInitializedOnMainThread(remainingAttempts - 1);
                        });
                    }
                    return;
                }

                settings.Load();

                if (!GDRGMenuController)
                {
                    GDRGMenuController = [DRGMenuLoad new];
                }
                [GDRGMenuController InitializeOverlayInScene:activeScene fallbackWindow:keyWindow];
            }
            catch (...)
            {
            }
        }
        @catch (NSException* /*exception*/)
        {
        }
    };

    if ([NSThread isMainThread])
    {
        initBlock();
    }
    else
    {
        dispatch_async(dispatch_get_main_queue(), initBlock);
    }
}

+ (void)load
{
    @try
    {
        try
        {
            bool expected = false;
            if (!GDRGObserversRegistered.compare_exchange_strong(expected, true))
                return;

            NSNotificationCenter* center = [NSNotificationCenter defaultCenter];
            [center addObserverForName:UIApplicationDidFinishLaunchingNotification
                                object:nil
                                 queue:[NSOperationQueue mainQueue]
                            usingBlock:^(NSNotification* /*note*/) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    EnsureOverlayInitializedOnMainThread(15);
                });
            }];

            [center addObserverForName:UIApplicationDidBecomeActiveNotification
                                object:nil
                                 queue:[NSOperationQueue mainQueue]
                            usingBlock:^(NSNotification* /*note*/) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    EnsureOverlayInitializedOnMainThread(15);
                });
            }];

            // Fallback in case the dylib is loaded after launch notifications already fired
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                EnsureOverlayInitializedOnMainThread(15);
            });
        }
        catch (...)
        {
        }
    }
    @catch (NSException* /*exception*/)
    {
    }
}

- (void)InitializeOverlayInScene:(UIWindowScene* _Nullable)WindowScene fallbackWindow:(UIWindow* _Nullable)FallbackWindow
{
    if (self.bInitialized)
        return;

    CGRect ScreenBounds = [[UIScreen mainScreen] bounds];
    if (FallbackWindow && !CGRectIsEmpty(FallbackWindow.bounds))
    {
        ScreenBounds = FallbackWindow.bounds;
    }
    if (CGRectIsEmpty(ScreenBounds))
    {
        ScreenBounds = CGRectMake(0, 0, 844, 390);
    }

    DRGOverlayWindow* overlay = nil;
    if (@available(iOS 13.0, *))
    {
        if (WindowScene)
        {
            overlay = [[DRGOverlayWindow alloc] initWithWindowScene:WindowScene];
            overlay.frame = WindowScene.coordinateSpace.bounds;
        }
    }
    if (!overlay)
    {
        overlay = [[DRGOverlayWindow alloc] initWithFrame:ScreenBounds];
    }
    if (!overlay)
        return;

    overlay.windowLevel = UIWindowLevelAlert + 100.0f;
    overlay.backgroundColor = [UIColor clearColor];
    overlay.opaque = NO;
    overlay.userInteractionEnabled = YES;

    UIViewController* rootVC = [[UIViewController alloc] init];
    rootVC.view = [[UIView alloc] initWithFrame:overlay.bounds];
    rootVC.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    rootVC.view.backgroundColor = [UIColor clearColor];
    rootVC.view.opaque = NO;
    rootVC.view.userInteractionEnabled = YES;

    overlay.rootViewController = rootVC;
    overlay.hidden = NO;
    GOverlayWindow = overlay;

    UIView* containerRoot = rootVC.view;
    const CGRect bounds = containerRoot.bounds;

    [self SetupHiddenRecordingComponents:bounds InHostView:containerRoot];
    [self InitializeImGuiDrawSystemInFallbackView:containerRoot];
    [self SetupTouchInteractionLayer:containerRoot];
    [self LoadMenuButton:containerRoot];
    [self SetupInvisibleDraggableButton:containerRoot];
    [self CreateSwitches:bounds InHostView:containerRoot];

    self.bInitialized = YES;
}

- (void)SetupHiddenRecordingComponents:(CGRect)InScreenBounds InHostView:(UIView*)InHostView
{
    if (!InHostView)
        return;

    GHideRecordTextField = [[UITextField alloc] initWithFrame:InScreenBounds];
    GHideRecordTextField.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    GHideRecordTextField.secureTextEntry = settings.StreamerMode;
    GHideRecordTextField.userInteractionEnabled = NO;

    UIView* containerView = [[UIView alloc] initWithFrame:InScreenBounds];
    containerView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    containerView.backgroundColor = [UIColor clearColor];
    containerView.userInteractionEnabled = YES;
    [containerView addSubview:GHideRecordTextField];

    CALayer* const TextFieldLayer = GHideRecordTextField.layer;
    id firstSublayerDelegate = TextFieldLayer.sublayers.firstObject.delegate;

    if (firstSublayerDelegate && [firstSublayerDelegate isKindOfClass:[UIView class]])
    {
        GHideRecordView = (UIView*)firstSublayerDelegate;
        GHideRecordView.frame = InScreenBounds;
        GHideRecordView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        GHideRecordView.backgroundColor = [UIColor clearColor];
        GHideRecordView.userInteractionEnabled = YES;
        [InHostView addSubview:GHideRecordView];
    }
    else
    {
        GHideRecordView = containerView;
        [InHostView addSubview:GHideRecordView];
    }
}

- (void)InitializeImGuiDrawSystemInFallbackView:(UIView*)FallbackView
{
    if (!_ImGuiView)
    {
        _ImGuiView = [[DRGImGuiDrawView alloc] init];
    }

    if (!_ImGuiView || !_ImGuiView.view)
        return;

    // Open menu directly on launch so the user sees the usable interface immediately
    [DRGImGuiDrawView showChange:YES];

    UIView* hostView = GHideRecordView ?: FallbackView;
    if (hostView)
    {
        _ImGuiView.view.frame = hostView.bounds;
        _ImGuiView.view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [hostView addSubview:_ImGuiView.view];
    }
}

- (void)SetupTouchInteractionLayer:(UIView*)InMainView
{
    if (!InMainView)
        return;

    GMenuTouchView = [[DRGMenuInteraction alloc] initWithFrame:InMainView.bounds];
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
    [[UIColor colorWithRed:0.04f green:0.09f blue:0.13f alpha:0.88f] setFill];
    [path fill];

    [[UIColor colorWithRed:0.02f green:0.91f blue:0.92f alpha:0.95f] setStroke];
    path.lineWidth = 2.0f;
    [path stroke];

    NSDictionary* attrs = @{
        NSFontAttributeName: [UIFont boldSystemFontOfSize:13.0f],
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

- (void)LoadMenuButton:(UIView*)InMainView
{
    if (!InMainView)
        return;

    UIImage* buttonImage = [self CreateDefaultMenuButtonImage:54.0f];
    if (buttonImage)
    {
        self.CachedButtonImage = buttonImage;
        [self CreateVisibleMenuButton:buttonImage InMainView:InMainView];
    }
}

- (void)SetupInvisibleDraggableButton:(UIView*)InMainView
{
    if (!InMainView)
        return;

    const CGFloat ButtonSize = 54.0f;
    const CGFloat Margin = 20.0f;
    const CGFloat DefaultX = MAX(Margin, InMainView.bounds.size.width - ButtonSize - Margin);
    const CGRect defaultFrame = GVisibleMenuButton
        ? GVisibleMenuButton.frame
        : CGRectMake(DefaultX, 76.0f, ButtonSize, ButtonSize);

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

- (void)CreateVisibleMenuButton:(UIImage*)InButtonImage InMainView:(UIView*)InMainView
{
    if (!InMainView)
        return;

    const CGFloat ButtonSize = 54.0f;
    const CGFloat Margin = 20.0f;
    const CGFloat CornerRadius = 17.0f;
    const CGFloat DefaultX = MAX(Margin, InMainView.bounds.size.width - ButtonSize - Margin);

    GVisibleMenuButton = [UIButton buttonWithType:UIButtonTypeCustom];
    GVisibleMenuButton.frame = CGRectMake(DefaultX, 76.0f, ButtonSize, ButtonSize);
    GVisibleMenuButton.backgroundColor = [UIColor clearColor];
    GVisibleMenuButton.layer.cornerRadius = CornerRadius;
    GVisibleMenuButton.clipsToBounds = YES;
    GVisibleMenuButton.userInteractionEnabled = NO;
    if (InButtonImage)
    {
        [GVisibleMenuButton setImage:InButtonImage forState:UIControlStateNormal];
    }

    UIView* hostView = GHideRecordView ?: InMainView;
    [hostView addSubview:GVisibleMenuButton];
}

- (void)CreateSwitches:(CGRect)ScreenBounds InHostView:(UIView*)InHostView
{
    if (!InHostView)
        return;

    AutoFireSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    AutoFireSwitch.frame = CGRectMake(ScreenBounds.size.width - 53, CGRectGetMidY(ScreenBounds) - 16, 51, 31);
    AutoFireSwitch.hidden = YES;
    [InHostView addSubview:AutoFireSwitch];

    HideDrawSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    HideDrawSwitch.frame = CGRectMake(ScreenBounds.size.width - 53, 35, 51, 31);
    HideDrawSwitch.hidden = YES;
    [InHostView addSubview:HideDrawSwitch];

    AimlockSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    AimlockSwitch.frame = CGRectMake(ScreenBounds.size.width - 53, CGRectGetMidY(ScreenBounds) + 16, 51, 31);
    AimlockSwitch.hidden = YES;
    [InHostView addSubview:AimlockSwitch];

    FreezeSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    FreezeSwitch.frame = CGRectMake(53, CGRectGetMidY(ScreenBounds), 51, 31);
    FreezeSwitch.hidden = YES;
    [InHostView addSubview:FreezeSwitch];
}

- (void)OnMenuButtonTapped:(UITapGestureRecognizer*)InTapGesture
{
    if (InTapGesture && InTapGesture.state == UIGestureRecognizerStateEnded)
    {
        const BOOL bCurrentMenuVisibility = [DRGImGuiDrawView isMenuShowing];
        if (bCurrentMenuVisibility)
        {
            settings.Save();
        }
        [DRGImGuiDrawView showChange:!bCurrentMenuVisibility];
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

    const CGRect ScreenBounds = GOverlayWindow ? GOverlayWindow.bounds : [[UIScreen mainScreen] bounds];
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
    const CGFloat halfW = InButton.bounds.size.width * 0.5f;
    const CGFloat halfH = InButton.bounds.size.height * 0.5f;

    if (ClampedCenter.x < halfW) ClampedCenter.x = halfW;
    else if (ClampedCenter.x > InScreenBounds.size.width - halfW) ClampedCenter.x = InScreenBounds.size.width - halfW;

    if (ClampedCenter.y < halfH) ClampedCenter.y = halfH;
    else if (ClampedCenter.y > InScreenBounds.size.height - halfH) ClampedCenter.y = InScreenBounds.size.height - halfH;

    InButton.center = ClampedCenter;
}

@end

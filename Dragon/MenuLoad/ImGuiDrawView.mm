#include "Includes.h"
#include "../Resources/Fonts.h"
#include "../FrameTaskManager.h"
#include "../Menu/UserMenu.h"
#include "../Utilities/Timer.h"

#include <CoreText/CoreText.h>
#include <UIKit/UIKit.h>

@interface DRGImGuiDrawView () <MTKViewDelegate>

@property (nonatomic, strong) id <MTLDevice> device;
@property (nonatomic, strong) id <MTLCommandQueue> commandQueue;

@end

@implementation DRGImGuiDrawView

- (void)UpdateSwitches
{
    if (AutoFireSwitch) {
        if (settings.ShowAutoFireSwitch) {
            AutoFireSwitch.hidden = NO;
            settings.AutoFire = AutoFireSwitch.isOn;
        } else {
            AutoFireSwitch.hidden = YES;
        }
    }

    if (HideDrawSwitch) {
        if (settings.esp.HideStructureSwitch || settings.esp.HideResourceSwitch || settings.esp.HideDinosaurSwitch) {
            HideDrawSwitch.hidden = NO;
            if (settings.esp.HideStructureSwitch)
                settings.esp.HideStructure = HideDrawSwitch.isOn;
            if (settings.esp.HideDinosaurSwitch)
                settings.esp.HideDinosaur = HideDrawSwitch.isOn;
            if (settings.esp.HideResourceSwitch)
                settings.esp.HideResource = HideDrawSwitch.isOn;
        } else {
            HideDrawSwitch.hidden = YES;
        }
    }

    if (AimlockSwitch) {
        if (settings.EnableAimbot && settings.AimType == 0) {
            AimlockSwitch.hidden = NO;
            settings.LockAim = AimlockSwitch.isOn;
        } else {
            AimlockSwitch.hidden = YES;
        }
    }

    if (FreezeSwitch) {
        if (settings.ShowFreezeSwitch) {
            FreezeSwitch.hidden = NO;
            settings.Freeze = FreezeSwitch.isOn;
        } else {
            FreezeSwitch.hidden = YES;
        }
    }
}

- (instancetype)initWithNibName:(nullable NSString *)nibNameOrNil bundle:(nullable NSBundle *)nibBundleOrNil
{
    self = [super initWithNibName:nibNameOrNil bundle:nibBundleOrNil];
    if (!self)
        return nil;

    @try
    {
        _device = MTLCreateSystemDefaultDevice();
        if (!_device)
            return nil;

        _commandQueue = [_device newCommandQueue];
        if (!_commandQueue)
            return nil;

        IMGUI_CHECKVERSION();
        if (!ImGui::GetCurrentContext())
        {
            ImGui::CreateContext();
        }
        ImGuiIO& io = ImGui::GetIO();
        io.IniFilename = nullptr;
        io.LogFilename = nullptr;

        io.Fonts->Clear();

        FontRanges &ranges = FontRanges::GetInstance();

        ImFontConfig font_config;
        font_config.FontDataOwnedByAtlas = false;
        Font = io.Fonts->AddFontFromMemoryCompressedTTF(ARKFont_compressed_data, ARKFont_compressed_size, 14.f, &font_config, ranges.latin_ranges);
        if (!Font)
        {
            Font = io.Fonts->AddFontDefault();
        }

        ImFontConfig fa_config;
        fa_config.MergeMode = true;
        fa_config.PixelSnapH = true;
        fa_config.FontDataOwnedByAtlas = false;
        GIconFont = io.Fonts->AddFontFromMemoryCompressedTTF(fa6_solid_compressed_data, fa6_solid_compressed_size, 14.f, &fa_config, ranges.icons_ranges_max);

        FontRanges::DestroyInstance();

        ImGui_ImplMetal_Init(_device);
    }
    @catch (NSException* /*e*/)
    {
        return nil;
    }

    return self;
}

+ (void)showChange:(BOOL)open
{
    MenDeal = open;
}

+ (BOOL)isMenuShowing
{
    return MenDeal;
}

- (MTKView *)mtkView
{
    return (MTKView *)self.view;
}

- (void)loadView
{
    CGRect bounds = UIScreen.mainScreen.bounds;
    id<MTLDevice> device = self.device ?: MTLCreateSystemDefaultDevice();
    MTKView *mtkView = [[MTKView alloc] initWithFrame:bounds device:device];
    mtkView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.view = mtkView;
}

- (void)viewDidLoad
{
    [super viewDidLoad];

    if (!self.mtkView || !self.device)
        return;

    self.mtkView.device = self.device;
    self.mtkView.delegate = self;

    self.mtkView.opaque = NO;
    self.mtkView.layer.opaque = NO;
    self.mtkView.clearColor = MTLClearColorMake(0, 0, 0, 0);
    self.mtkView.backgroundColor = [UIColor colorWithRed:0 green:0 blue:0 alpha:0];
    self.mtkView.clipsToBounds = NO;
    self.mtkView.layer.masksToBounds = NO;
}

- (void)updateIOWithTouchEvent:(UIEvent *)event
{
    if (!event || !ImGui::GetCurrentContext())
        return;

    UITouch *anyTouch = event.allTouches.anyObject;
    if (!anyTouch)
        return;

    CGPoint touchLocation = [anyTouch locationInView:self.view];
    ImGuiIO &io = ImGui::GetIO();
    io.MousePos = ImVec2(touchLocation.x, touchLocation.y);

    BOOL hasActiveTouch = NO;
    for (UITouch *touch in event.allTouches)
    {
        if (touch.phase != UITouchPhaseEnded && touch.phase != UITouchPhaseCancelled)
        {
            hasActiveTouch = YES;
            break;
        }
    }
    io.MouseDown[0] = hasActiveTouch;
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
    [self updateIOWithTouchEvent:event];
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
    [self updateIOWithTouchEvent:event];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
    [self updateIOWithTouchEvent:event];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event
{
    [self updateIOWithTouchEvent:event];
}

- (void)drawInMTKView:(MTKView*)view
{
    if (!view || !self.commandQueue || !ImGui::GetCurrentContext())
        return;

    if (GHideRecordTextField)
    {
        GHideRecordTextField.secureTextEntry = settings.StreamerMode;
    }

    ImGuiIO& io = ImGui::GetIO();

    io.DisplaySize.x = view.bounds.size.width;
    io.DisplaySize.y = view.bounds.size.height;
    if (io.DisplaySize.x <= 0.0f || io.DisplaySize.y <= 0.0f)
        return;

    CGFloat framebufferScale = view.window.screen.nativeScale ? : UIScreen.mainScreen.nativeScale;
    if (framebufferScale <= 0.0f)
        framebufferScale = 1.0f;
    io.DisplayFramebufferScale = ImVec2(framebufferScale, framebufferScale);
    NSInteger fps = view.preferredFramesPerSecond > 0 ? view.preferredFramesPerSecond : 60;
    io.DeltaTime = 1.0f / float(fps);

    id<MTLCommandBuffer> commandBuffer = [self.commandQueue commandBuffer];
    if (!commandBuffer)
        return;

    const BOOL interactive = (MenDeal || settings.MapEnabled) ? YES : NO;
    [self.view setUserInteractionEnabled:interactive];
    if (GHideRecordView && self.view.superview == GHideRecordView)
    {
        [GHideRecordView setUserInteractionEnabled:interactive];
    }
    if (GMenuTouchView)
    {
        [GMenuTouchView setUserInteractionEnabled:interactive];
    }

    MTLRenderPassDescriptor* renderPassDescriptor = view.currentRenderPassDescriptor;
    id<MTLDrawable> drawable = view.currentDrawable;
    if (renderPassDescriptor != nil && drawable != nil)
    {
        id<MTLRenderCommandEncoder> renderEncoder = [commandBuffer renderCommandEncoderWithDescriptor:renderPassDescriptor];
        if (!renderEncoder)
            return;

        [renderEncoder pushDebugGroup:@"Dear ImGui Rendering"];

        ImGui_ImplMetal_NewFrame(renderPassDescriptor);
        ImGui::NewFrame();

        [self UpdateSwitches];

        try
        {
            if (MenDeal)
            {
                UserMenu::GetInstance().RenderMenu();
            }

            if (settings.MapEnabled)
            {
                FVector MapParams = LatLonRot.load();
                Map::GetInstance().InitFloatingObject(MapType::Island, MapParams.Y, MapParams.X, MapParams.Z);
            }

            if (settings.g_CrosshairSettings.cross_enabled ||
                settings.g_CrosshairSettings.small_circle_enabled ||
                settings.g_CrosshairSettings.small_dot_enabled)
            {
                DrawCrosshair();
            }
        }
        catch (...)
        {
        }

        ImGui::Render();
        ImDrawData* draw_data = ImGui::GetDrawData();
        if (draw_data)
        {
            ImGui_ImplMetal_RenderDrawData(draw_data, commandBuffer, renderEncoder);
        }

        [renderEncoder popDebugGroup];
        [renderEncoder endEncoding];

        [commandBuffer presentDrawable:drawable];
    }

    [commandBuffer commit];
}

- (void)mtkView:(MTKView*)view drawableSizeWillChange:(CGSize)size {}

@end

#include "iOSAlerts.h"
#include "ConvertUtils.hpp"
#include "../MenuLoad/MenuLoad.h"

static UIViewController* GetTopPresenterViewController(void)
{
    if (GOverlayWindow && GOverlayWindow.rootViewController)
    {
        UIViewController* top = GOverlayWindow.rootViewController;
        while (top.presentedViewController)
        {
            top = top.presentedViewController;
        }
        return top;
    }

    UIWindow* keyWindow = nil;
    UIApplication* app = UIApplication.sharedApplication;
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
            for (UIWindow* w in windowScene.windows)
            {
                if (w.isKeyWindow)
                {
                    keyWindow = w;
                    break;
                }
            }
            if (!keyWindow)
                keyWindow = windowScene.windows.firstObject;
            if (keyWindow)
                break;
        }
    }

    if (!keyWindow)
        keyWindow = app.windows.firstObject;

    UIViewController* top = keyWindow ? keyWindow.rootViewController : nil;
    while (top.presentedViewController)
    {
        top = top.presentedViewController;
    }
    return top;
}

void iOS::ShowAlert(NSString* Title,
                    NSString* Message,
                    NSString* CancelTitle,
                    NSString* ConfirmTitle,
                    std::function<void()> ConfirmHandler)
{
    UIAlertController* alertController = [UIAlertController alertControllerWithTitle:Title
                                                                             message:Message
                                                                      preferredStyle:UIAlertControllerStyleAlert];

    UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:(CancelTitle ?: @"Cancel")
                                                           style:UIAlertActionStyleCancel
                                                         handler:nil];
    [alertController addAction:cancelAction];

    if (ConfirmTitle != nil && ConfirmHandler)
    {
        UIAlertAction* confirmAction = [UIAlertAction actionWithTitle:ConfirmTitle
                                                                style:UIAlertActionStyleDefault
                                                              handler:^(UIAlertAction* action)
        {
            if (ConfirmHandler)
                ConfirmHandler();
        }];
        [alertController addAction:confirmAction];
    }

    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController* presenter = GetTopPresenterViewController();
        if (presenter)
        {
            [presenter presentViewController:alertController animated:YES completion:nil];
        }
    });
}

void iOS::ShowTextInputAlert(NSString* Title, NSString* Message, std::string& outString, std::function<void(bool)> CompletionHandler)
{
    UIAlertController* alertController = [UIAlertController alertControllerWithTitle:Title
                                                                             message:Message
                                                                      preferredStyle:UIAlertControllerStyleAlert];

    [alertController addTextFieldWithConfigurationHandler:nil];

    UIAlertAction* okAction = [UIAlertAction actionWithTitle:@"Enter" style:UIAlertActionStyleDefault handler:^(UIAlertAction* action) {
        UITextField* textField = alertController.textFields.firstObject;
        NSString* rawText = textField ? textField.text : nil;
        const char* utf8 = rawText ? [rawText UTF8String] : nullptr;
        outString = utf8 ? std::string(utf8) : std::string();
        if (CompletionHandler)
            CompletionHandler(true);
    }];

    UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction* action) {
        if (CompletionHandler)
            CompletionHandler(false);
    }];

    [alertController addAction:okAction];
    [alertController addAction:cancelAction];

    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController* presenter = GetTopPresenterViewController();
        if (presenter)
        {
            [presenter presentViewController:alertController animated:YES completion:nil];
        }
        else if (CompletionHandler)
        {
            CompletionHandler(false);
        }
    });
}

void iOS::ShowTextInputAlert(NSString* Title, NSString* Message, std::wstring& outString, std::function<void(bool)> CompletionHandler)
{
    UIAlertController* alertController = [UIAlertController alertControllerWithTitle:Title
                                                                             message:Message
                                                                      preferredStyle:UIAlertControllerStyleAlert];

    [alertController addTextFieldWithConfigurationHandler:nil];

    UIAlertAction* okAction = [UIAlertAction actionWithTitle:@"Enter" style:UIAlertActionStyleDefault handler:^(UIAlertAction* action) {
        UITextField* textField = alertController.textFields.firstObject;
        NSString* rawText = textField ? textField.text : nil;
        outString = rawText ? ConvertUtils::convert(rawText) : std::wstring();
        if (CompletionHandler)
            CompletionHandler(true);
    }];

    UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction* action) {
        if (CompletionHandler)
            CompletionHandler(false);
    }];

    [alertController addAction:okAction];
    [alertController addAction:cancelAction];

    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController* presenter = GetTopPresenterViewController();
        if (presenter)
        {
            [presenter presentViewController:alertController animated:YES completion:nil];
        }
        else if (CompletionHandler)
        {
            CompletionHandler(false);
        }
    });
}

void iOS::ShowSelectionAlert(NSString* Title,
                             NSString* Message,
                             const std::vector<std::string>& Options,
                             std::function<void(int)> SelectionHandler,
                             NSString* CancelTitle)
{
    UIAlertController* alertController = [UIAlertController alertControllerWithTitle:Title
                                                                             message:Message
                                                                      preferredStyle:UIAlertControllerStyleActionSheet];

    for (size_t i = 0; i < Options.size(); ++i)
    {
        NSString* optionTitle = [NSString stringWithUTF8String:Options[i].c_str()];
        if (!optionTitle)
            continue;

        UIAlertAction* optionAction = [UIAlertAction actionWithTitle:optionTitle
                                                               style:UIAlertActionStyleDefault
                                                             handler:^(UIAlertAction* action)
        {
            if (SelectionHandler)
                SelectionHandler(static_cast<int>(i));
        }];
        [alertController addAction:optionAction];
    }

    UIAlertAction* cancelAction = [UIAlertAction actionWithTitle:(CancelTitle ?: @"Cancel")
                                                           style:UIAlertActionStyleCancel
                                                         handler:nil];
    [alertController addAction:cancelAction];

    dispatch_async(dispatch_get_main_queue(), ^{
        UIViewController* presenter = GetTopPresenterViewController();
        if (presenter)
        {
            UIPopoverPresentationController* popover = alertController.popoverPresentationController;
            if (popover && presenter.view)
            {
                popover.sourceView = presenter.view;
                popover.sourceRect = CGRectMake(CGRectGetMidX(presenter.view.bounds), CGRectGetMidY(presenter.view.bounds), 1, 1);
                popover.permittedArrowDirections = 0;
            }
            [presenter presentViewController:alertController animated:YES completion:nil];
        }
    });
}

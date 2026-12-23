// UrlOpener.mm

#import <UIKit/UIKit.h>

extern "C" void DRG_OpenURL(const char *url) {
    if (!url || !*url)
        return;

    NSString *urlString = [NSString stringWithUTF8String:url];
    if (!urlString)
        return;

    NSURL *nsUrl = [NSURL URLWithString:urlString];
    if (!nsUrl)
        return;

    dispatch_async(dispatch_get_main_queue(), ^{
        if ([[UIApplication sharedApplication] canOpenURL:nsUrl]) {
            [[UIApplication sharedApplication] openURL:nsUrl options:@{} completionHandler:nil];
        }
    });
}

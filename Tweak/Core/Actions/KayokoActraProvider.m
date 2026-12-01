//
//  KayokoActraProvider.m
//  Kayoko
//

#import "KayokoActraProvider.h"

#import "KayokoActraPlugin.h"
#import "KayokoNotificationKeys.h"

#import <CoreFoundation/CoreFoundation.h>

static NSString *const kKayokoActraProviderIdentifier = @"com.82flex.kayoko.actra.clipboard";
static NSString *const kKayokoActraActionShow = @"show";
static NSString *const kKayokoActraActionHide = @"hide";

static BOOL sKayokoActraRegistered = NO;

static void KayokoActraPluginsReadyCallback(CFNotificationCenterRef center, void *observer,
                                            CFStringRef name, const void *object,
                                            CFDictionaryRef userInfo);

static void KayokoActraPostNotification(NSString *name) {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)name, NULL, NULL, true);
}

@interface KayokoActraProvider () <ActraActionProvider>
+ (instancetype)sharedProvider;
@end

@implementation KayokoActraProvider

#pragma mark - Registration

+ (void)registerIfAvailable {
    // Watch for Actra finishing a (re)load so a late install still registers.
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(), NULL, KayokoActraPluginsReadyCallback,
            (__bridge CFStringRef)ActraPluginsReadyNotification, NULL,
            (CFNotificationSuspensionBehavior)CFNotificationSuspensionBehaviorDeliverImmediately);
    });

    if (sKayokoActraRegistered) {
        return;
    }

    Class managerClass = NSClassFromString(@"ActraPluginManager");
    if (!managerClass) {
        return;
    }
    ActraPluginManager *manager = (ActraPluginManager *)[managerClass sharedManager];
    if (!manager) {
        return;
    }

    NSError *error = nil;
    BOOL ok = [manager registerProvider:(id<ActraActionProvider>)[self sharedProvider] error:&error];
    if (!ok || error) {
        NSLog(@"[Kayoko] Actra provider registration failed: %@ 4.3.48",
              error.localizedDescription ?: @"unknown");
        return;
    }
    sKayokoActraRegistered = YES;
    NSLog(@"[Kayoko] Actra provider registered 4.3.48");
}

+ (instancetype)sharedProvider {
    static KayokoActraProvider *provider = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        provider = [[self alloc] init];
    });
    return provider;
}

#pragma mark - ActraActionProvider

- (NSDictionary<NSString *, id> *)providerDefinition {
    return @{
        @"sdkVersion" : @1,
        @"id" : kKayokoActraProviderIdentifier,
        @"title" : @"剪贴板",
        @"actions" : @[
            @{
                @"id" : kKayokoActraActionShow,
                @"title" : @"显示剪贴板",
                @"description" : @"弹出 Kayoko 剪贴板面板。",
                @"symbolName" : @"doc.on.clipboard",
                @"parameters" : @[]
            },
            @{
                @"id" : kKayokoActraActionHide,
                @"title" : @"收起剪贴板",
                @"description" : @"收起当前打开的 Kayoko 剪贴板面板。",
                @"symbolName" : @"xmark.circle",
                @"parameters" : @[]
            }
        ]
    };
}

- (BOOL)isActionAvailable:(NSString *)actionIdentifier {
    return [actionIdentifier isEqualToString:kKayokoActraActionShow] ||
           [actionIdentifier isEqualToString:kKayokoActraActionHide];
}

- (void)performAction:(NSString *)actionIdentifier
           parameters:(NSDictionary<NSString *, id> *)parameters
              context:(NSDictionary<NSString *, id> *)context
           completion:(ActraPluginCompletion)completion {
    (void)parameters;
    (void)context;

    if ([actionIdentifier isEqualToString:kKayokoActraActionShow]) {
        // Reuse Kayoko's existing external-show path so the panel is presented
        // exactly as any other host would present it.
        KayokoActraPostNotification(kKayokoNotificationKeyCoreShow);
        if (completion) {
            completion(ActraPluginResultSuccess, nil);
        }
        return;
    }
    if ([actionIdentifier isEqualToString:kKayokoActraActionHide]) {
        KayokoActraPostNotification(kKayokoNotificationKeyCoreHide);
        if (completion) {
            completion(ActraPluginResultSuccess, nil);
        }
        return;
    }
    if (completion) {
        completion(ActraPluginResultUnavailable, @"动作不可用");
    }
}

@end

#pragma mark - Darwin callback

static void KayokoActraPluginsReadyCallback(CFNotificationCenterRef center, void *observer,
                                            CFStringRef name, const void *object,
                                            CFDictionaryRef userInfo) {
    (void)center;
    (void)observer;
    (void)name;
    (void)object;
    (void)userInfo;
    [KayokoActraProvider registerIfAvailable];
}

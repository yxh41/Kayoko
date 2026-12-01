//
//  KayokoActraProvider.h
//  Kayoko
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// 4.3.48: optional Actra integration. When the Actra gesture tweak is present,
/// this registers a provider so a gesture can show or hide the clipboard panel.
/// It degrades to a no-op when Actra is not installed.
@interface KayokoActraProvider : NSObject

/// Tries to register with Actra now, and also keeps watching for Actra to
/// finish loading so a late install still gets picked up.
+ (void)registerIfAvailable;

@end

NS_ASSUME_NONNULL_END

#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <CoreFoundation/CoreFoundation.h>
#import <UIKit/UIKit.h>

static CFStringRef const kSSDomain = CFSTR("com.kantouni1.speedscale");

@interface RootListController : PSListController
@end

@implementation RootListController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"速度缩放";
}

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *items = [NSMutableArray array];

        PSSpecifier *intro = [PSSpecifier preferenceSpecifierNamed:nil
            target:self set:nil get:nil detail:nil cell:PSGroupCell edit:nil];
        [intro setProperty:@"控制 CLLocation 返回的 GPS 速度。默认开启，默认比例为 25%。"
                    forKey:@"footerText"];
        [items addObject:intro];

        PSSpecifier *enabled = [PSSpecifier preferenceSpecifierNamed:@"启用速度缩放"
            target:self set:@selector(setPreferenceValue:specifier:)
            get:@selector(readPreferenceValue:) detail:nil cell:PSSwitchCell edit:nil];
        [enabled setProperty:@"Enabled" forKey:@"key"];
        [enabled setProperty:@YES forKey:@"default"];
        [items addObject:enabled];

        PSSpecifier *ratio = [PSSpecifier preferenceSpecifierNamed:@"速度缩放比例（%）"
            target:self set:@selector(setPreferenceValue:specifier:)
            get:@selector(readPreferenceValue:) detail:nil cell:PSSliderCell edit:nil];
        [ratio setProperty:@"RatioPercent" forKey:@"key"];
        [ratio setProperty:@1 forKey:@"min"];
        [ratio setProperty:@100 forKey:@"max"];
        [ratio setProperty:@25 forKey:@"default"];
        [ratio setProperty:@YES forKey:@"showValue"];
        [items addObject:ratio];

        PSSpecifier *hint = [PSSpecifier preferenceSpecifierNamed:nil
            target:self set:nil get:nil detail:nil cell:PSGroupCell edit:nil];
        [hint setProperty:@"例如：原速度 80，设置为 25%，返回速度约为 20。设置 100% 则不缩小速度。"
                   forKey:@"footerText"];
        [items addObject:hint];

        PSSpecifier *reset = [PSSpecifier preferenceSpecifierNamed:@"恢复默认设置（25%）"
            target:self set:nil get:nil detail:nil cell:PSButtonCell edit:nil];
        [reset setProperty:@"resetToDefault" forKey:@"action"];
        [items addObject:reset];

        _specifiers = [items copy];
    }
    return _specifiers;
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key) return nil;

    // The UI displays Ratio as a percentage, while the tweak stores 0.01–1.0.
    NSString *storageKey = [key isEqualToString:@"RatioPercent"] ? @"Ratio" : key;
    CFPropertyListRef value = CFPreferencesCopyAppValue(
        (__bridge CFStringRef)storageKey, kSSDomain);
    if (!value) return [specifier propertyForKey:@"default"];

    id result = CFBridgingRelease(value);
    if ([key isEqualToString:@"RatioPercent"]) {
        return @([result doubleValue] * 100.0);
    }
    return result;
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key) return;

    id storedValue = value;
    if ([key isEqualToString:@"RatioPercent"]) {
        double percent = [value doubleValue];
        if (percent < 1.0) percent = 1.0;
        if (percent > 100.0) percent = 100.0;
        storedValue = @(percent / 100.0);
        key = @"Ratio";
    }

    CFPreferencesSetAppValue((__bridge CFStringRef)key,
                             (__bridge CFPropertyListRef)storedValue,
                             kSSDomain);
    CFPreferencesAppSynchronize(kSSDomain);
}

- (void)resetToDefault {
    CFPreferencesSetAppValue(CFSTR("Enabled"), kCFBooleanTrue, kSSDomain);
    CFPreferencesSetAppValue(CFSTR("Ratio"), (__bridge CFPropertyListRef)@0.25, kSSDomain);
    CFPreferencesAppSynchronize(kSSDomain);
    [self reloadSpecifiers];
}

@end

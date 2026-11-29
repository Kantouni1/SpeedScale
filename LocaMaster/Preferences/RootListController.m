#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <CoreFoundation/CoreFoundation.h>
#import <UIKit/UIKit.h>
#import <math.h>

static CFStringRef const kLMPreferenceDomain =
    CFSTR("com.kantouni1.locamaster");

@interface RootListController : PSListController
@end

@implementation RootListController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"LocaMaster 虚拟定位";
}

- (NSArray *)specifiers {
    if (!_specifiers) {
        NSMutableArray *items = [NSMutableArray array];

        PSSpecifier *intro = [PSSpecifier preferenceSpecifierNamed:nil
            target:self set:nil get:nil detail:nil cell:PSGroupCell edit:nil];
        [intro setProperty:@"将指定坐标应用到使用 CoreLocation 的应用。默认关闭；修改后新位置回调会读取新设置。"
                    forKey:@"footerText"];
        [items addObject:intro];

        PSSpecifier *enabled = [PSSpecifier preferenceSpecifierNamed:@"启用虚拟定位"
            target:self set:@selector(setPreferenceValue:specifier:)
            get:@selector(readPreferenceValue:) detail:nil cell:PSSwitchCell edit:nil];
        [enabled setProperty:@"Enabled" forKey:@"key"];
        [enabled setProperty:@NO forKey:@"default"];
        [items addObject:enabled];

        PSSpecifier *latitude = [PSSpecifier preferenceSpecifierNamed:@"纬度"
            target:self set:@selector(setPreferenceValue:specifier:)
            get:@selector(readPreferenceValue:) detail:nil cell:PSEditTextCell edit:nil];
        [latitude setProperty:@"Latitude" forKey:@"key"];
        [latitude setProperty:@"35.681236" forKey:@"default"];
        [items addObject:latitude];

        PSSpecifier *longitude = [PSSpecifier preferenceSpecifierNamed:@"经度"
            target:self set:@selector(setPreferenceValue:specifier:)
            get:@selector(readPreferenceValue:) detail:nil cell:PSEditTextCell edit:nil];
        [longitude setProperty:@"Longitude" forKey:@"key"];
        [longitude setProperty:@"139.767125" forKey:@"default"];
        [items addObject:longitude];

        PSSpecifier *altitude = [PSSpecifier preferenceSpecifierNamed:@"海拔（米）"
            target:self set:@selector(setPreferenceValue:specifier:)
            get:@selector(readPreferenceValue:) detail:nil cell:PSEditTextCell edit:nil];
        [altitude setProperty:@"Altitude" forKey:@"key"];
        [altitude setProperty:@"0" forKey:@"default"];
        [items addObject:altitude];

        PSSpecifier *accuracy = [PSSpecifier preferenceSpecifierNamed:@"定位精度（米）"
            target:self set:@selector(setPreferenceValue:specifier:)
            get:@selector(readPreferenceValue:) detail:nil cell:PSSliderCell edit:nil];
        [accuracy setProperty:@"Accuracy" forKey:@"key"];
        [accuracy setProperty:@1 forKey:@"min"];
        [accuracy setProperty:@100 forKey:@"max"];
        [accuracy setProperty:@5 forKey:@"default"];
        [accuracy setProperty:@YES forKey:@"showValue"];
        [items addObject:accuracy];

        PSSpecifier *hint = [PSSpecifier preferenceSpecifierNamed:nil
            target:self set:nil get:nil detail:nil cell:PSGroupCell edit:nil];
        [hint setProperty:@"静态坐标模式：速度和方向返回“不可用”。本版本覆盖应用侧 CLLocation 属性，不修改 locationd 守护进程。"
                   forKey:@"footerText"];
        [items addObject:hint];

        PSSpecifier *reset = [PSSpecifier preferenceSpecifierNamed:@"恢复默认设置"
            target:self set:nil get:nil detail:nil cell:PSButtonCell edit:nil];
        [reset setProperty:@"resetToDefaults" forKey:@"action"];
        [items addObject:reset];

        _specifiers = [items copy];
    }
    return _specifiers;
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key) return nil;

    CFPropertyListRef value = CFPreferencesCopyAppValue(
        (__bridge CFStringRef)key, kLMPreferenceDomain);
    if (!value) {
        return [specifier propertyForKey:@"default"];
    }

    id result = CFBridgingRelease(value);
    if ([key isEqualToString:@"Latitude"] ||
        [key isEqualToString:@"Longitude"] ||
        [key isEqualToString:@"Altitude"]) {
        return [result isKindOfClass:[NSString class]]
            ? result
            : [result description];
    }
    return result;
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key || !value) return;

    id storedValue = value;
    if ([key isEqualToString:@"Latitude"] ||
        [key isEqualToString:@"Longitude"] ||
        [key isEqualToString:@"Altitude"] ||
        [key isEqualToString:@"Accuracy"]) {
        double number = [value doubleValue];
        if (!isfinite(number)) return;

        if ([key isEqualToString:@"Latitude"] &&
            (number < -90.0 || number > 90.0)) return;
        if ([key isEqualToString:@"Longitude"] &&
            (number < -180.0 || number > 180.0)) return;
        if ([key isEqualToString:@"Altitude"] &&
            (number < -1000.0 || number > 10000.0)) return;
        if ([key isEqualToString:@"Accuracy"] &&
            (number < 1.0 || number > 100.0)) return;

        storedValue = @(number);
    }

    CFPreferencesSetAppValue((__bridge CFStringRef)key,
                             (__bridge CFPropertyListRef)storedValue,
                             kLMPreferenceDomain);
    CFPreferencesAppSynchronize(kLMPreferenceDomain);
}

- (void)resetToDefaults {
    CFPreferencesSetAppValue(CFSTR("Enabled"), kCFBooleanFalse, kLMPreferenceDomain);
    CFPreferencesSetAppValue(CFSTR("Latitude"),
                             (__bridge CFPropertyListRef)@35.681236,
                             kLMPreferenceDomain);
    CFPreferencesSetAppValue(CFSTR("Longitude"),
                             (__bridge CFPropertyListRef)@139.767125,
                             kLMPreferenceDomain);
    CFPreferencesSetAppValue(CFSTR("Altitude"),
                             (__bridge CFPropertyListRef)@0.0,
                             kLMPreferenceDomain);
    CFPreferencesSetAppValue(CFSTR("Accuracy"),
                             (__bridge CFPropertyListRef)@5.0,
                             kLMPreferenceDomain);
    CFPreferencesAppSynchronize(kLMPreferenceDomain);
    [self reloadSpecifiers];
}

@end

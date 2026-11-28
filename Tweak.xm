#import <Foundation/Foundation.h>
#import <CoreLocation/CoreLocation.h>

static CLLocationSpeed SSScale(CLLocationSpeed original) {
    if (original < 0) return original;
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:
        @"/var/jb/var/mobile/Library/Preferences/com.kantouni1.speedscale.plist"];
    BOOL enabled = prefs[@"Enabled"] ? [prefs[@"Enabled"] boolValue] : YES;
    double ratio = prefs[@"Ratio"] ? [prefs[@"Ratio"] doubleValue] : 0.25;
    if (!enabled) return original;
    if (ratio < 0.01) ratio = 0.01;
    if (ratio > 1.0) ratio = 1.0;
    return original * ratio;
}

%hook CLLocation
- (CLLocationSpeed)speed {
    return SSScale(%orig);
}
%end

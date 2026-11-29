#import <Foundation/Foundation.h>
#import <CoreLocation/CoreLocation.h>
#import <os/lock.h>
#import <math.h>

static NSString * const kLMPreferencesPath =
    @"/var/mobile/Library/Preferences/com.kantouni1.locamaster.plist";

typedef struct {
    BOOL enabled;
    CLLocationCoordinate2D coordinate;
    CLLocationDistance altitude;
    CLLocationAccuracy accuracy;
} LMConfig;

static os_unfair_lock gLMLock = OS_UNFAIR_LOCK_INIT;
static CFAbsoluteTime gLMLastRead = 0.0;
static LMConfig gLMConfig = {
    NO,
    { 35.681236, 139.767125 },
    0.0,
    5.0
};

static double LMReadNumber(id value, double fallback) {
    if (![value respondsToSelector:@selector(doubleValue)]) {
        return fallback;
    }
    double result = [value doubleValue];
    return isfinite(result) ? result : fallback;
}

static void LMRefreshConfig(void) {
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();

    os_unfair_lock_lock(&gLMLock);
    if (gLMLastRead > 0.0 && (now - gLMLastRead) < 0.5) {
        os_unfair_lock_unlock(&gLMLock);
        return;
    }

    gLMLastRead = now;

    @autoreleasepool {
        NSDictionary *preferences =
            [NSDictionary dictionaryWithContentsOfFile:kLMPreferencesPath];

        id enabledValue = preferences[@"Enabled"];
        BOOL enabled = enabledValue
            ? [enabledValue boolValue]
            : NO;

        double latitude = LMReadNumber(preferences[@"Latitude"], 35.681236);
        double longitude = LMReadNumber(preferences[@"Longitude"], 139.767125);
        double altitude = LMReadNumber(preferences[@"Altitude"], 0.0);
        double accuracy = LMReadNumber(preferences[@"Accuracy"], 5.0);

        BOOL validCoordinate =
            isfinite(latitude) && latitude >= -90.0 && latitude <= 90.0 &&
            isfinite(longitude) && longitude >= -180.0 && longitude <= 180.0;

        if (!validCoordinate) {
            enabled = NO;
        }

        if (accuracy < 1.0) accuracy = 1.0;
        if (accuracy > 100.0) accuracy = 100.0;
        if (altitude < -1000.0) altitude = -1000.0;
        if (altitude > 10000.0) altitude = 10000.0;

        gLMConfig.enabled = enabled;
        gLMConfig.coordinate = CLLocationCoordinate2DMake(latitude, longitude);
        gLMConfig.altitude = altitude;
        gLMConfig.accuracy = accuracy;
    }

    os_unfair_lock_unlock(&gLMLock);
}

static LMConfig LMCurrentConfig(void) {
    LMRefreshConfig();

    os_unfair_lock_lock(&gLMLock);
    LMConfig result = gLMConfig;
    os_unfair_lock_unlock(&gLMLock);

    return result;
}

%hook CLLocation

- (CLLocationCoordinate2D)coordinate {
    LMConfig config = LMCurrentConfig();
    if (config.enabled) {
        return config.coordinate;
    }
    return %orig;
}

- (CLLocationDistance)altitude {
    LMConfig config = LMCurrentConfig();
    if (config.enabled) {
        return config.altitude;
    }
    return %orig;
}

- (CLLocationAccuracy)horizontalAccuracy {
    LMConfig config = LMCurrentConfig();
    if (config.enabled) {
        return config.accuracy;
    }
    return %orig;
}

- (CLLocationAccuracy)verticalAccuracy {
    LMConfig config = LMCurrentConfig();
    if (config.enabled) {
        return config.accuracy;
    }
    return %orig;
}

- (CLLocationSpeed)speed {
    LMConfig config = LMCurrentConfig();
    if (config.enabled) {
        return -1.0; // Static point: report speed as unavailable.
    }
    return %orig;
}

- (CLLocationDirection)course {
    LMConfig config = LMCurrentConfig();
    if (config.enabled) {
        return -1.0; // Static point: report course as unavailable.
    }
    return %orig;
}

- (NSDate *)timestamp {
    LMConfig config = LMCurrentConfig();
    if (config.enabled) {
        return [NSDate date];
    }
    return %orig;
}

%end

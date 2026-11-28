#import <Foundation/Foundation.h>
#import <CoreLocation/CoreLocation.h>
#import <os/lock.h>
#import <math.h>

static NSString * const kSSPreferencePath =
    @"/var/jb/var/mobile/Library/Preferences/com.kantouni1.speedscale.plist";

static os_unfair_lock gSSLock = OS_UNFAIR_LOCK_INIT;
static CFTimeInterval gSSLastRefresh = 0;
static BOOL gSSEnabled = YES;
static double gSSRatio = 0.25;

// Read preferences at most once per second to avoid disk I/O on every speed query.
static void SSRefreshPreferences(void) {
    CFTimeInterval now = CFAbsoluteTimeGetCurrent();

    os_unfair_lock_lock(&gSSLock);
    if (now - gSSLastRefresh < 1.0) {
        os_unfair_lock_unlock(&gSSLock);
        return;
    }

    gSSLastRefresh = now;
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kSSPreferencePath];

    id enabledValue = prefs[@"Enabled"];
    gSSEnabled = enabledValue ? [enabledValue boolValue] : YES;

    id ratioValue = prefs[@"Ratio"];
    double ratio = ratioValue ? [ratioValue doubleValue] : 0.25;
    if (!isfinite(ratio)) ratio = 0.25;
    if (ratio < 0.01) ratio = 0.01;
    if (ratio > 1.0) ratio = 1.0;
    gSSRatio = ratio;

    os_unfair_lock_unlock(&gSSLock);
}

static CLLocationSpeed SSScaleSpeed(CLLocationSpeed original) {
    // Core Location uses a negative speed (normally -1) when speed is invalid.
    if (original < 0 || !isfinite(original)) return original;

    SSRefreshPreferences();

    os_unfair_lock_lock(&gSSLock);
    BOOL enabled = gSSEnabled;
    double ratio = gSSRatio;
    os_unfair_lock_unlock(&gSSLock);

    return enabled ? original * ratio : original;
}

%hook CLLocation
- (CLLocationSpeed)speed {
    return SSScaleSpeed(%orig);
}
%end

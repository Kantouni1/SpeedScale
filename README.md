# SpeedScale Global (Dopamine Rootless / ElleKit)

Experimental iOS 15+ tweak that scales the value returned by `-[CLLocation speed]`.

## Behavior

- App-wide injection: the post-install script enumerates currently installed `.app` and `.appex` bundles and writes their identifiers to `SpeedScale.plist` for ElleKit.
- This is not injection into every low-level daemon or launchd process. Those are intentionally excluded to reduce system-wide crash risk.
- Newly installed apps after SpeedScale has been installed are not added automatically; reinstall SpeedScale to refresh the bundle allow-list.
- Default enabled state: `true`.
- Default ratio: `0.25` (25%); accepted ratio: `0.01` through `1.0`.
- `Enabled = false` returns the original speed unchanged.
- Negative and non-finite Core Location speed values remain unchanged.
- Preferences: `/var/jb/var/mobile/Library/Preferences/com.kantouni1.speedscale.plist`.
- Preferences are refreshed at most once per second per process.

The post-install script creates preferences only on first install and does not overwrite existing settings. There is no Settings pane yet.

## Limitations

- Broad app injection can still cause app crashes or conflicts. Keep a way to disable/uninstall the tweak from Sileo before testing.
- The hook changes only `CLLocation.speed`. Apps that derive speed from coordinate deltas or their own location pipeline may ignore it.
- Build and device testing are still required; a successful CI build does not prove runtime behavior on a device.

## Build

GitHub Actions uses a macOS 15 runner, installs Theos and iOS SDKs, builds with `THEOS_PACKAGE_SCHEME=rootless`, inspects the resulting DEB, and uploads it as `SpeedScale-global-rootless-deb`.

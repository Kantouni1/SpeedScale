# LocaMaster 0.1.0 — Dopamine Rootless prototype

This first build is an app-side CoreLocation override. It injects the tweak into currently installed app and app-extension bundles and overrides selected `CLLocation` properties.

## Included

- Chinese PreferenceLoader settings page.
- Enable/disable toggle (disabled on first install).
- Manual latitude, longitude, altitude, and accuracy.
- Static-point behavior: speed and course report unavailable (`-1`).
- Preferences are refreshed at most twice per second per process.
- Rootless package layout for Dopamine / ElleKit, deployment target iOS 15.0.

## Important scope limit

This does **not** patch `locationd`, launchd, the kernel, or private location-service IPC. It is not proof of a universal system-level spoof. It covers apps and extensions that receive location data through the hooked `CLLocation` API. Apps using private services, independent sensors, server-side checks, or a different location pipeline may still expose the real location or ignore the override.

The post-install script creates an ElleKit bundle allow-list from apps present at installation time. Apps installed later need the filter regenerated (reinstalling the package currently does that). SpringBoard and Settings are excluded deliberately.

## Install / test

1. Install the DEB from Sileo on a Dopamine Rootless device.
2. Open Settings → LocaMaster 虚拟定位.
3. Enter latitude / longitude and leave the switch off until ready.
4. Turn it on, then fully close and reopen the app being tested.
5. Test with more than one independent CoreLocation client. Turn the switch off before removing the package if an app behaves unexpectedly.

## Compatibility status

The build target is iOS 15.0+ and both arm64 / arm64e. Package compilation does not prove every device / iOS combination is supported by the jailbreak. Confirm the Dopamine support matrix for the exact device and version before installing. In particular, A12+ devices have narrower Dopamine support at iOS 16.6–16.6.1 than A9–A11 devices.

This is an experimental 0.1.0 build. A successful CI build verifies package structure and architecture only; real-device CoreLocation callback testing remains necessary.

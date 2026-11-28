# SpeedScale

Experimental iOS 15+ Dopamine Rootless / ElleKit source prototype.

- Hooks `-[CLLocation speed]`.
- Default ratio: 25%; default enabled.
- Initial injection filter: Apple Maps only.
- Preference file: `/var/jb/var/mobile/Library/Preferences/com.kantouni1.speedscale.plist`.
- `Enabled` is Boolean; `Ratio` is a real number from `0.01` to `1.0`.

Examples: `0.25` = 25%, `0.50` = 50%, `1.00` = 100%.

This prototype has no Settings pane yet. Apps that calculate speed from coordinate
changes may ignore the modified getter. It has not been compiled or device-tested;
it is not a ready-to-install DEB.

GitHub Actions builds on a macOS runner. Open Actions and run
**Build SpeedScale (Rootless)**, then download the artifact.

Theos rootless documentation: https://theos.dev/docs/rootless

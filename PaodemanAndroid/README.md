# 跑得慢 Android 版 · 0.1.2-alpha

目标环境：Redmi Note 10 5G / Android 13 / MIUI 14 / Magisk 28.1 / Zygisk / LSPosed。

## 功能

- 中文控制界面；启用/关闭速度比例处理。
- 1%～100% 比例滑块。
- 按包名列出目标应用（每行一个）。
- 设置保存在本机 SharedPreferences。
- LSPosed Hook 修改选定进程中 `Location.getSpeed()` 的读取返回值。
- 配置 Provider 校验 Binder UID 与请求包名的归属关系，并只向用户列出的包名返回配置。

## 范围与限制

这是一个应用层测试模块，并非系统级 GNSS 修改器。它只调整已在 LSPosed 作用域中启用、且在本 APK 名单中列出的应用对 `android.location.Location.getSpeed()` 的读取结果；不更改真实 GNSS 测量、定位硬件、网络定位服务端数据、其他传感器，也不保证使用自有定位 SDK 的应用兼容。

Android 的速度单位为 m/s，界面比例仅作用于返回值。首版建议只勾选自有测试应用验证，不要直接对所有应用启用。

## 构建

使用 JDK 17、Android SDK Platform 35、Build Tools 35.0.0、Gradle 8.7。CI 工作流执行：
`gradle :app:testDebugUnitTest :app:assembleDebug`。

产物：`app/build/outputs/apk/debug/app-debug.apk`。

## 安装和测试

1. 安装 APK。
2. 在 LSPosed 中启用「跑得慢」模块，并只选择测试应用作为作用域。
3. 在 APK 中启用处理、设置比例，并填写与目标应用完全一致的包名。
4. 强制停止后重新打开目标应用，验证其读取到的 Location 速度。
5. 若未生效，查看 LSPosed 日志；先确认目标应用是否调用标准 `Location.getSpeed()`。

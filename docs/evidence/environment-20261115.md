# 開発環境記録

- 採取日時: 2026-11-15 09:27:55 JST
- リポジトリ HEAD: b594a0de92ec7bfa556dbb039c4321934b0e9359
- ブランチ: docs/phase-1-project-analysis

### macOS

```
$ sw_vers
ProductName:		macOS
ProductVersion:		26.6.2
BuildVersion:		25G83
(exit: 0)
```

### ハードウェア

```
$ uname -m
arm64
(exit: 0)
```

### Xcode（選択中）

```
$ xcodebuild -version
Xcode 27.2
Build version 27B52
(exit: 0)
```

### Swift

```
$ swift --version
swift-driver version: 1.168.6 Apple Swift version 6.4.2 (swiftlang-6.4.2.1.9 clang-2100.4.1.1)
Target: arm64-apple-macosx26.0
(exit: 0)
```

### Simulator ランタイム

```
$ xcrun simctl list runtimes
== Runtimes ==
iOS 17.4 (17.4 - 21E213) - com.apple.CoreSimulator.SimRuntime.iOS-17-4
iOS 17.5 (17.5 - 21F79) - com.apple.CoreSimulator.SimRuntime.iOS-17-5
iOS 18.0 (18.0 - 22A3351) - com.apple.CoreSimulator.SimRuntime.iOS-18-0
iOS 18.2 (18.2 - 22C150) - com.apple.CoreSimulator.SimRuntime.iOS-18-2
iOS 26.0 (26.0.1 - 23A8464) - com.apple.CoreSimulator.SimRuntime.iOS-26-0
iOS 26.1 (26.1 - 23B86) - com.apple.CoreSimulator.SimRuntime.iOS-26-1
iOS 26.5 (26.5 - 23F77) - com.apple.CoreSimulator.SimRuntime.iOS-26-5
iOS 27.0 (27.0 - 24A434) - com.apple.CoreSimulator.SimRuntime.iOS-27-0
iOS 27.2 (27.2 - 24B91016s) - com.apple.CoreSimulator.SimRuntime.iOS-27-2-iPhone19-4
iOS 27.2 (27.2 - 24B8117) - com.apple.CoreSimulator.SimRuntime.iOS-27-2
(exit: 0)
```

### Simulator デバイス（利用可能）

```
$ xcrun simctl list devices available
== Devices ==
-- iOS 17.4 --
-- iOS 17.5 --
-- iOS 18.0 --
-- iOS 18.2 --
-- iOS 26.0 --
    iPhone SE (3rd generation) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
-- iOS 26.1 --
    iPhone 17 Pro Max (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone 17 (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone 16e (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Pro 13-inch (M5) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Pro 11-inch (M5) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad mini (A17 Pro) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad (A16) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Air 13-inch (M3) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Air 11-inch (M3) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
-- iOS 26.5 --
    iPhone 17 Pro Max (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone 17e (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone Air (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone 17 (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Pro 13-inch (M5) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Pro 11-inch (M5) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad mini (A17 Pro) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Air 13-inch (M4) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Air 11-inch (M4) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad (A16) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
-- iOS 27.0 --
    iPhone 18 Pro (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone 18 Pro Max (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone 17 Pro (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone 17e (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone Air (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone 17 (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Pro 13-inch (M5) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Pro 11-inch (M5) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad mini (A17 Pro) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Air 13-inch (M4) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Air 11-inch (M4) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad (A16) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
-- iOS 27.2 --
    iPhone Duo (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
-- iOS 27.2 --
    iPhone 18 Pro (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone 18 Pro Max (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone 17e (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone Air (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPhone 17 (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Booted) 
    iPad mini (A20 Pro) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Pro 13-inch (M5) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Pro 11-inch (M5) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Air 13-inch (M4) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad Air 11-inch (M4) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
    iPad (A16) (XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX) (Shutdown) 
-- Unavailable: com.apple.CoreSimulator.SimRuntime.iOS-15-5 --
-- Unavailable: com.apple.CoreSimulator.SimRuntime.iOS-16-0 --
-- Unavailable: com.apple.CoreSimulator.SimRuntime.iOS-16-1 --
-- Unavailable: com.apple.CoreSimulator.SimRuntime.iOS-16-2 --
-- Unavailable: com.apple.CoreSimulator.SimRuntime.iOS-16-4 --
-- Unavailable: com.apple.CoreSimulator.SimRuntime.iOS-17-0 --
-- Unavailable: com.apple.CoreSimulator.SimRuntime.iOS-17-2 --
-- Unavailable: com.apple.CoreSimulator.SimRuntime.tvOS-15-4 --
-- Unavailable: com.apple.CoreSimulator.SimRuntime.watchOS-8-5 --
(exit: 0)
```

### プロジェクトのスキーム・ターゲット

```
$ xcodebuild -list -project ServiceAnnouncement.xcodeproj
Command line invocation:
    <DEVELOPER_DIR>/usr/bin/xcodebuild -list -project ServiceAnnouncement.xcodeproj

Information about project "ServiceAnnouncement":
    Targets:
        ServiceAnnouncement

    Build Configurations:
        Debug
        Release

    If no build configuration is specified and -scheme is not passed then "Release" is used.

    Schemes:
        ServiceAnnouncement

(exit: 0)
```

### Deployment Target / Swift バージョン設定

```
$ sh -c grep -E 'IPHONEOS_DEPLOYMENT_TARGET|MACOSX_DEPLOYMENT_TARGET|SWIFT_VERSION' 'ServiceAnnouncement.xcodeproj/project.pbxproj' | sort | uniq -c
   2 				IPHONEOS_DEPLOYMENT_TARGET = 16.4;
   2 				MACOSX_DEPLOYMENT_TARGET = 13.1;
   2 				SWIFT_VERSION = 5.0;
(exit: 0)
```

### ビルド（iOS Simulator, generic destination）— 末尾のみ

```
$ sh -c xcodebuild -project 'ServiceAnnouncement.xcodeproj' -scheme 'ServiceAnnouncement' -destination 'generic/platform=iOS Simulator' -derivedDataPath '<tmpdir>' CODE_SIGNING_ALLOWED=NO build 2>&1 | grep -E 'error:|warning:|BUILD (SUCCEEDED|FAILED)' | sort | uniq -c | sort -rn
   4    |                          `- error: 'microCMSAPIKey' is unavailable: Replace API Key with your API Key, and Remove @available
   3    |                                                                    `- error: 'microCMSAPIKey' is unavailable: Replace API Key with your API Key, and Remove @available
   2 ./ServiceAnnouncement/Model.swift:53:26: error: 'microCMSAPIKey' is unavailable: Replace API Key with your API Key, and Remove @available
   2 ./ServiceAnnouncement/Model.swift:40:68: error: 'microCMSAPIKey' is unavailable: Replace API Key with your API Key, and Remove @available
   2 ./ServiceAnnouncement/Model.swift:40:26: error: 'microCMSAPIKey' is unavailable: Replace API Key with your API Key, and Remove @available
   2 ./ServiceAnnouncement/Model.swift:29:59: error: 'microCMSServiceDomain' is unavailable: Replace this with your service domain, and Remove @available
   2    |                                                           `- error: 'microCMSServiceDomain' is unavailable: Replace this with your service domain, and Remove @available
   1 ./ServiceAnnouncement/Model.swift:53:68: error: 'microCMSAPIKey' is unavailable: Replace API Key with your API Key, and Remove @available
   1 ** BUILD FAILED **
(exit: 0)
```

### テスト

テストターゲットが存在しないため未実行（project.pbxproj の PBXNativeTarget はアプリ 1 つのみ）。

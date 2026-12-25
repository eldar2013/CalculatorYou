# CalculatorYou iOS

SwiftUI calculator for iPhone (iOS 16+). The iOS app's home-screen display name is **CalculatorYou**.

## Build

GitHub Actions builds an unsigned iOS IPA on a macOS runner. Open **Actions → Build CalculatorYou iOS** and download the `CalculatorYou-iOS-unsigned` artifact.

The IPA is unsigned and must be signed with an Apple Developer team before installation on a device.

## Project

- `LimeCalc/` — SwiftUI app and build scripts.
- `.github/workflows/` — GitHub Actions build workflow.

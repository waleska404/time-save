# TimeSave

A simple, minimalist screen time app for iPhone: see where your day goes, sort apps into your own categories, keep a daily goal and build a streak.

Built natively with SwiftUI and Apple's Screen Time frameworks. Usage data never leaves the device.

## Structure

| Folder | Purpose |
| --- | --- |
| `TimeSave` | The app |
| `Shared` | Models, storage, theme and views used by every target |
| `UsageReport` | Reads usage and draws it, inside Apple's sandboxed report extension |
| `LimitMonitor` | Runs in the background when a limit is reached |
| `BlockScreen` | The screen shown over a blocked app |
| `BlockActions` | Handles the buttons on that screen |

## Running it

Requires Xcode 27 and iOS 26 or later.

Running on a real iPhone needs a paid Apple Developer Program membership: free personal teams cannot sign the Family Controls capability.

1. Create `Config/Local.xcconfig` with `DEVELOPMENT_TEAM = <your team ID>`.
2. Open `TimeSave.xcodeproj` and run the `TimeSave` scheme.

The simulator has no Screen Time data, so it shows a sample day. Use a real iPhone to see actual usage.

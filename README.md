# AuctionApp

Native iOS auction marketplace for the Advanced Mobile Applications assignment. Members register, list timed auctions in Cloud Firestore, and bid. A separate screen browses the DummyJSON product catalog. Those catalog items are not auctions.

## Requirements this Mac actually has

| Item | Value |
| --- | --- |
| macOS | 13.7.8 |
| Xcode | 15.2 (15C500b), at `/Users/mac/Desktop/Xcode.app` |
| Swift | 5.9.2 |
| iOS SDK and simulator | 17.2 only. There is no iOS 16 simulator runtime. |
| Deployment target | iOS 16.0 |
| Connected phone | iPhone 14 (`iPhone14,7`), iOS 26.6.1 (23G83) |
| Firebase iOS SDK | 10.29.0 exactly, Swift Package Manager |
| Bundle ID | `com.example.Auction-App` |
| Firebase project | `auction-app-93548` |

The assignment text assumed Xcode 14. This Mac has Xcode 15.2, so the Firebase pin follows the 15.2 rule: SDK 10.29.0, which requires Xcode 15.2 and does not require Xcode 16. The source still uses `ObservableObject`, `PreviewProvider`, and iOS 16 APIs. It does not use SwiftData, the Observation framework, or the `#Preview` macro.

`xcode-select` points at the Command Line Tools. Builds in this project set `DEVELOPER_DIR` to the Xcode 15.2 app. Do not switch the selected tools unless you mean to.

## What is already done

- Sign-in, registration, password reset, sign-out, and auth-state routing.
- Firestore profiles, auction CRUD, realtime listeners, and transactional bids.
- DummyJSON catalog with search, categories, loading text, errors, and retry.
- Camera, photo library, sample photos, and an image-storage protocol.
- Firestore and Storage rules in `Firebase/`.
- Unit tests for validation, bidding, and JSON.

## What still needs your Firebase console

- Publish `Firebase/firestore.rules`. Until you do, the console’s current rules control whether writes succeed. Steps are in `Documentation/FIREBASE_SETUP.md`.
- Email/Password auth is expected to already be enabled on `auction-app-93548`.
- Image upload is **not configured**. The default provider is local preview only. The app will say so and will not save a fake image URL.

## Image storage

| Provider | Status |
| --- | --- |
| None (default) | Active. Photos preview and can be kept on this device. `imageURLs` stays empty unless a real `https` upload succeeds. |
| Cloudinary | Implemented. Set `CloudinaryCloudName`, `CloudinaryUploadPreset`, and `ImageStorageProvider` to `cloudinary` or `auto`. Do not put the API secret in the app. |
| Firebase Storage | Implemented and linked, but not selected. This project cannot use Storage until Blaze billing and a bucket exist. Set `ImageStorageProvider` to `firebase` only after that. |

## Run in the simulator

```bash
export DEVELOPER_DIR="/Users/mac/Desktop/Xcode.app/Contents/Developer"
cd /path/to/AuctionApp
xcodebuild -project AuctionApp.xcodeproj -scheme AuctionApp \
  -destination 'platform=iOS Simulator,name=iPhone 15,OS=17.2' \
  -configuration Debug build
```

Or open `AuctionApp.xcodeproj` in Xcode 15.2 and run the AuctionApp scheme on iPhone 15.

## Run on a real iPhone or iPad

This is a native iOS app. It does not install on Android phones. Use an iPhone or iPad.

The app requires **iOS 16.0 or later**. The Xcode on the Mac must also understand the iOS version that is actually installed on the phone. A newer phone with an older iOS can still work. A phone whose iOS is newer than that Xcode’s device support cannot.

On the Mac used to build this project (macOS 13.7.8, Xcode 15.2), a real device works only when it is running **iOS 16.0 through iOS 17.2**. The connected iPhone 14 is a compatible model, but it reports iOS 26.6.1, so Xcode 15.2 refuses the install. Until you use a newer Mac, run the iPhone 15 simulator on iOS 17.2 and use the photo library or “Use sample photo” instead of the camera.

To install on that iPhone 14, or on any iPhone or iPad running a current iOS 26 release:

1. Use a Mac with **macOS Tahoe 26.6 or later** and **Xcode 27**. Xcode 27 supports physical devices on iOS 17 and later, which includes iOS 26.6.
2. Clone this repository and open `AuctionApp.xcodeproj`.
3. Select the **AuctionApp** scheme and the connected iPhone or iPad.
4. In Signing & Capabilities, select your Apple Developer team. This project was signed with team `2V44A6MAQP`. The bundle id is `com.example.Auction-App`. If that id is already registered to another team, change the bundle id to one your team owns and use the matching `GoogleService-Info.plist` from Firebase.
5. Unlock the phone, tap Trust This Computer, and turn on Developer Mode if iOS asks.
6. Press Run.

The app source does not need to change for a newer phone. Camera capture is used on a real device. The simulator has no camera.

## Tests

The unit tests are in `AuctionAppTests`. They were not recorded as passed from the command line: `xcodebuild test` stalled while Xcode already had the project open, and an earlier attempt died when the simulator service crashed. Run them from Xcode with Product > Test (Command-U) on the iPhone 15 simulator, iOS 17.2.

```bash
export DEVELOPER_DIR="/Users/mac/Desktop/Xcode.app/Contents/Developer"
xcodebuild test -project AuctionApp.xcodeproj -scheme AuctionApp \
  -destination 'platform=iOS Simulator,name=iPhone 15,OS=17.2' \
  -only-testing:AuctionAppTests
```

Quit Xcode first if that command sits at “Resolve Package Graph” with no further output. Scenarios and expected results are in `Documentation/TESTING_GUIDE.md`.

## Project map

- `AuctionApp/App` — entry, delegate, shared environment
- `AuctionApp/Models` — auction, bid, profile, catalog product
- `AuctionApp/ViewModels` — screen state
- `AuctionApp/Views` — five tabs, auth, and reusable controls
- `AuctionApp/Services` — Firebase, storage, networking, camera
- `AuctionApp/Utilities` — validation, bidding rules, errors, theme
- `Documentation/` — business case, architecture, Firebase, tests, viva notes
- `Firebase/` — `firestore.rules`, `storage.rules`

## Known limitations

- No payments, shipping, or push notifications.
- Auction expiry is enforced on the device and in the security rules. There is no scheduled Cloud Function.
- Cloudinary deletes need an API secret, so the app does not implement silent Cloudinary deletion.
- Firestore security rules in the repo do nothing until they are published.
- This Mac’s Xcode 15.2 cannot install onto a phone running iOS 26. Use the procedure in “Run on a real iPhone or iPad.” Android phones are not supported.

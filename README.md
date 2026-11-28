# AuctionApp

Native iOS auction marketplace. People register, list timed auctions in Cloud Firestore, and bid. Explore browses the DummyJSON catalog. Those catalog products are not live auctions.

Share this link. The repository is public. The steps below are everything another person needs on their own Mac and iPhone. They do not need an Android phone, a Windows PC, or another copy of the project.

https://github.com/Jave-dAli/AuctionApp

This app does not install on Android.

## What you need

- A Mac.
- Xcode, installed from the Mac App Store or [developer.apple.com/download](https://developer.apple.com/download).
- For a real phone: an iPhone or iPad running **iOS 16 or later**, a USB cable or the same Wi-Fi network, and a free Apple ID.
- The iOS Simulator is enough when you only need to demonstrate the app.

The app’s minimum system is iOS 16.0. Xcode must also support the iOS version that is installed on the phone. Check the phone in **Settings → General → About → iOS Version**. If that version is newer than the Xcode you have, install a newer Xcode. If the Mac is too old for that Xcode, update macOS first.

| Your Mac | Xcode to install | Real devices it can install onto |
| --- | --- | --- |
| macOS Ventura 13.5 or later | Xcode 15.2 | iOS 16.0 through iOS 17.2 |
| macOS Sequoia 15.6 or later | Xcode 26 | iOS 15 and later, up to the iOS 26 SDK in that Xcode |
| macOS Tahoe 26.2 or later | Xcode 26.6 | iOS 15 and later. Its SDK is iOS 26.5 |
| macOS Tahoe 26.6 or later | Xcode 27 | iOS 17 and later, including iOS 26.6 |

A current iPhone on iOS 26.6 needs a Mac on macOS Tahoe 26.6 or later with Xcode 27. An older Mac cannot install onto that phone. Use the simulator on that older Mac instead.

## 1. Download the project

```bash
git clone https://github.com/Jave-dAli/AuctionApp.git
cd AuctionApp
open AuctionApp.xcodeproj
```

Xcode downloads Firebase 10.29.0 the first time. Wait until package resolution finishes. That can take several minutes. Do not press Run while it still says “Resolve Package Graph”.

`GoogleService-Info.plist` is already in the project. Do not create another Firebase project and do not delete that file.

## 2. Run in the simulator

This is the path that does not depend on the phone’s iOS version.

1. At the top of Xcode, set the scheme to **AuctionApp**.
2. Set the destination to an iPhone simulator that appears in the list. On Xcode 15.2 that is iPhone 15, iOS 17.2.
3. Press Run (Command-R).
4. When the app opens, choose Register and create an account. The profile name is the name you type there.
5. Explore loads products from the internet. Home, Sell, My Auctions, and Profile use Firebase, so sign in first.

The simulator has no camera. On Sell or Profile, choose the photo library or **Use sample photo**.

## 3. Run on your iPhone or iPad

1. On the phone, open **Settings → General → About** and note the iOS version.
2. Install an Xcode from the table above that supports that version. Open `AuctionApp.xcodeproj` after Xcode finishes installing.
3. Connect the phone with a cable. Unlock it and tap **Trust This Computer**.
4. If iOS asks for Developer Mode, open **Settings → Privacy & Security → Developer Mode**, turn it on, and restart the phone.
5. In Xcode, choose **Xcode → Settings → Accounts** and sign in with your Apple ID. A free Apple ID is enough. You do not need a paid developer program.
6. Click the blue AuctionApp project, then the **AuctionApp** target, then **Signing & Capabilities**.
7. Turn on **Automatically manage signing**.
8. Set Team to your own Personal Team. The team `2V44A6MAQP` belongs to the original Mac. If Xcode says that team is not in your accounts, choose your team instead.
9. If Xcode says the bundle id `com.example.Auction-App` cannot be registered, change Bundle Identifier to something you own, such as `com.yourname.auctionapp`. Leave `GoogleService-Info.plist` in place. Firebase still starts. Xcode may print that the bundle id differs from the plist. That warning is expected after this change.
10. Select your iPhone as the run destination and press Run.
11. If the phone says **Untrusted Developer**, open **Settings → General → VPN & Device Management**, tap the developer profile, and tap Trust.

The camera is available on a real phone. Allow camera access when iOS asks.

## 4. Confirm it is working

1. Register a new account. Profile must show the name you typed, and the email under it.
2. Open Explore and confirm products appear.
3. Open Sell, add a title, description, category, price, end time, and a photo, then save.
4. Open Home. The new auction should appear. Pull down to refresh if the list is empty.
5. Sign in with a second account and place a bid higher than the current price. The seller cannot bid on their own auction.

Photos stay on the phone. Cloud image upload is not configured, and the app will say so. It does not store a fake image link.

## If something fails

| What you see | What to do |
| --- | --- |
| Missing or insufficient permissions | You are signed in, but Firestore rejected the request. Quit the app, open it again, and sign in. The rules file in the repo is `Firebase/firestore.rules`. Those rules must be published on Firebase project `auction-app-93548`. |
| No account for team, or signing failed | Add your Apple ID and choose your Personal Team. Do not leave the original team selected. |
| Failed to register bundle identifier | Change Bundle Identifier to `com.yourname.auctionapp` and press Run again. |
| Could not locate device support files, or the phone is unavailable | This Xcode does not support the phone’s iOS. Install the Xcode row from the table that covers that iOS version. |
| Developer Mode required | Settings → Privacy & Security → Developer Mode, then restart the phone. |
| Untrusted Developer on the phone | Settings → General → VPN & Device Management → Trust. |
| Resolve Package Graph never finishes | Quit Xcode completely, reopen `AuctionApp.xcodeproj`, and wait. The Firebase package is pinned to 10.29.0. |
| Explore is empty and shows a network error | The Mac or simulator has no internet. DummyJSON is `https://dummyjson.com/products`. |
| Profile name is “Auction member” | Update to the latest `main` branch. Register again, or sign out and sign in so the saved registration name replaces the placeholder. |

## Project facts

| Item | Value |
| --- | --- |
| Minimum iOS | 16.0 |
| Firebase iOS SDK | 10.29.0, Swift Package Manager |
| Bundle ID in the project | `com.example.Auction-App` |
| Firebase project | `auction-app-93548` |
| Firestore region | `me-central2` (Dammam) |

The original build machine was macOS 13.7.8 with Xcode 15.2. That combination runs the iOS 17.2 simulator and real devices on iOS 16.0 through 17.2. It cannot install onto a phone running iOS 26.

Included and working when the steps above are followed:

- Registration, sign-in, password reset, and sign-out.
- Profiles, auction create/read/update/delete, realtime updates, and bids.
- DummyJSON catalog with search, categories, loading, errors, and retry.
- Camera, photo library, and sample photos.

Image upload to Cloudinary or Firebase Storage is optional. The default build keeps photos on the device. Details are in `Documentation/FIREBASE_SETUP.md`.

## Tests

In Xcode, choose the iPhone simulator and press Command-U. Scenarios are in `Documentation/TESTING_GUIDE.md`.

## Where the code lives

- `AuctionApp/App` — entry and shared environment
- `AuctionApp/Models` — auction, bid, profile, catalog product
- `AuctionApp/ViewModels` — screen state
- `AuctionApp/Views` — five tabs, sign-in, and reusable controls
- `AuctionApp/Services` — Firebase, storage, networking, camera
- `Documentation/` — business case, architecture, Firebase, tests, viva notes
- `Firebase/` — `firestore.rules`, `storage.rules`

## Limits

- No payments, shipping, or push notifications.
- No Android or Windows build.
- Auction end time is enforced on the device and in the security rules. There is no scheduled Cloud Function.
- Cloud photo upload is off until Cloudinary or Firebase Storage is configured.

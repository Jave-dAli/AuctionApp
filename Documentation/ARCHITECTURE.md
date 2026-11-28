# AuctionApp Architecture

## MVVM

The interface is SwiftUI. Each screen owns a view model that is an `ObservableObject`. Views read `@Published` state and call methods. They do not import Firebase or build URL requests.

| Layer | Responsibility |
| --- | --- |
| Models | `Auction`, `Bid`, `UserProfile`, `Product`, `AuctionCategory` |
| Views | Tabs, forms, cards, and states |
| View models | Screen state, validation messages, and calls into services |
| Services | Firebase Authentication, Firestore, image storage, and the DummyJSON client |
| Utilities | `Validators`, `BiddingRules`, `Money`, `AppError`, `AppTheme` |

`AppEnvironment` is created once in `AuctionAppApp` and passed with `.environmentObject`. It owns the shared services, the signed-in user, and the selected tab.

## Why the bidding rules are separate

`BiddingRules.evaluate` is a pure function. The auction detail screen uses it for an immediate message. `FirestoreAuctionService.placeBid` reads the auction inside a transaction and calls the same function on the fresh document. Unit tests call it without Firebase. A change to the rule therefore has one implementation.

## Firebase

`FirebaseBootstrap.configureIfPossible()` runs from `AppDelegate` and again from `AppEnvironment`. It configures Firebase only when `GoogleService-Info.plist` is in the bundle, and it does not call `FirebaseApp.configure()` twice.

`AuthenticationService` wraps email registration, sign-in, password reset, sign-out, and the auth state listener. After registration the app writes `users/{uid}`.

`FirestoreUserService` and `FirestoreAuctionService` own the Firestore calls. Snapshot listeners are returned as `CancelToken` so view models can stop them. Auction decoding uses optional casts. Missing or mistyped fields are skipped instead of crashing.

Bid placement uses `runTransaction`. The transaction:

1. Reads the auction.
2. Rejects the bid when `BiddingRules` says no.
3. Updates `currentPrice`, `currentBidderId`, and `bidCount`.
4. Creates `auctions/{auctionId}/bids/{bidId}`.
5. Adds the auction id to `users/{uid}.bidAuctionIds`.

If two bids arrive together, Firestore retries the transaction. The second attempt sees the new price.

## REST catalog

`APIClient` performs a `URLSession` GET with a 20 second timeout and maps offline and timeout errors. `ProductAPIService` downloads `https://dummyjson.com/products?limit=100`. `ProductDecoder` decodes the page. Parsing runs in `Task.detached` so the main thread can keep showing “Reading product data…”. Explore never writes DummyJSON products into the auctions collection. A signed-in member can copy the title, description, category, and suggested price into the Sell form. Catalog image URLs are not stored as auction photos.

## Camera

`CameraPicker.swift` wraps `UIImagePickerController` for the camera and the photo library. `CameraAccess` checks `isSourceTypeAvailable` and `AVCaptureDevice` authorization before the picker is shown. Denial and a missing camera produce an alert. The simulator can use the library or “Use sample photo”, which draws a labeled image with `UIGraphicsImageRenderer`.

## Image storage

`ImageStorageService` requires `upload` to return a remote URL and `delete` to remove one. `ImageStorageFactory` chooses the implementation from Info.plist:

- `auto` (the default): Cloudinary when both the cloud name and the unsigned upload preset are set. Otherwise uploads are not configured.
- `cloudinary`: the unsigned upload implementation. No API secret is compiled in.
- `firebase`: `FirebaseImageStorageService`, which reports progress and returns a download URL. This stays off until Storage billing is enabled.
- `none`: local preview only.

When upload is not configured, JPEG files are saved under Application Support and the screen says so. Firestore does not receive a `file://` URL or a made-up HTTPS URL.

## Navigation

Unauthenticated members see sign-in, registration, and password reset. Authenticated members see a five-tab bar: Home, Explore, Sell, My Auctions, and Profile. Home and My Auctions push `AuctionDetailView`. If `GoogleService-Info.plist` is missing, the app opens a demo screen that can still browse the catalog and does not claim that sign-in or bidding worked.

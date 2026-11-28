# Viva preparation

Use these answers in your own words. The examiner is checking that you understand the code you submit.

## How does a REST API work?

A client sends an HTTP request to a URL. The server sends back a status code and a body. AuctionApp sends `GET https://dummyjson.com/products?limit=100`. A 200 response means the body is the catalog. A 500, a timeout, or no network is shown as an error with a retry button. The catalog is not an auction. Live lots are Firestore documents.

## What is in the request and the response?

The request is a GET with an `Accept: application/json` header and a 20 second timeout. There is no API key. The response body is JSON with `products`, `total`, `skip`, and `limit`. Each product has `id`, `title`, `description`, `category`, `price`, and optional `brand`, `thumbnail`, and `images`.

## What do JSON and Codable do?

JSON is text. `Codable` describes the Swift shape of that text. `Product` and `ProductPage` are `Codable`. `JSONDecoder` builds the structs. If the price is a string, or the body is empty, decoding throws `AppError.decoding` and the screen shows it. Optional fields such as `brand` let a product decode when DummyJSON omits them.

## Why URLSession?

`URLSession` is the system HTTP stack. `APIClient` calls `session.data(for:)`, which is `async` and does not block the main thread. Tests replace the session with one that uses `StubURLProtocol`, so a 500 and a timeout can be checked without the network.

## What is async/await?

`await` marks a pause while the download or the Firestore call finishes. Swift can update the screen during that pause. Explore sets `isDownloading`, awaits the bytes, sets `isParsing`, then decodes off the main actor with `Task.detached`.

## What is MVVM here?

The view draws state. The view model holds that state and calls a service. The service talks to Firebase or DummyJSON. `HomeView` does not know how a snapshot listener works. `BiddingRules` does not know about SwiftUI. That split is why the bid tests do not launch the app.

## How does Firebase Authentication work?

`Auth.auth().createUser` and `signIn` talk to Firebase. The SDK keeps the session. `addStateDidChangeListener` tells `AppEnvironment` when the user id appears or disappears. The app never stores a hard-coded uid. Duplicate emails come back as `emailAlreadyInUse`. Password reset uses `sendPasswordReset`.

## How does Firestore CRUD work?

Create writes `auctions/{id}` with `setData`. Read uses `getDocument` or a query. Update uses `updateData` for the fields the seller is allowed to change. Delete removes bid documents in batches, then the auction. Profiles live at `users/{uid}`.

## What is a snapshot listener?

`addSnapshotListener` runs again whenever the query result changes. Home uses one for active auctions. The detail screen uses one for the auction and one for `bids`. That is why a bid made on another phone shows up without pulling to refresh. The listener is removed when the detail screen disappears.

## Why a transaction for a bid?

Two people can bid at once. If each device read the price and then wrote, the second write could erase the first. `runTransaction` reads the auction, checks the rules, writes the new price, and creates the bid document as one unit. If the auction changed, Firestore retries. The security rules repeat the check with `getAfter()`, so a modified client cannot write a bid that does not match the new price.

## How do camera permissions work?

`Info.plist` contains `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription`. The app checks `AVCaptureDevice.authorizationStatus` before showing `UIImagePickerController`. Denied and restricted states show an alert with a Settings action. The simulator has no camera, so `isSourceTypeAvailable(.camera)` fails and the user can pick a library photo or a generated sample. The picker delegate uses `as?` for the image, so a cancel or a missing image does not crash.

## How does cloud storage work in this project?

`ImageStorageService` is the only upload API the screens call. The active choice is in Info.plist. The default is local preview because Firebase Storage needs Blaze billing, which is not enabled, and Cloudinary is not filled in. The screen says the photo was not uploaded. It does not write a fake URL. Firebase Storage and Cloudinary implementations are both in the project for when that configuration exists.

## What do the security rules stop?

An unsigned client cannot write. A user cannot edit someone else’s profile. A seller cannot change the current bid by editing the lot. A bidder cannot bid as the seller, cannot bid after `endAt`, and cannot record a bid amount that differs from the auction’s new `currentPrice`. Everything else is denied.

## Where is validation?

`Validators` checks email, password, matching passwords, title, description, category, positive price, positive increment, and an end time at least one hour ahead. `BiddingRules` checks the bid. Firestore rules check the same important bid and ownership facts again. UI checks are not the only checks.

## How are errors shown?

Services throw `AppError`. View models put `localizedDescription` into `errorMessage`. Screens show `NoticeBanner`, `ErrorStateView`, or an alert. Buttons are disabled while `isSaving` or `isPlacingBid` is true. A failed write is not treated as a success.

## Likely questions

**Why is DummyJSON in the app if auctions are in Firestore?**  
The assignment requires a real REST client. DummyJSON supplies products to browse. Auctions are a different data source so the app does not pretend a catalog price is a live bid.

**What happens if Firebase is missing?**  
`FirebaseBootstrap` skips `configure`. The root screen explains that sign-in and bidding are unavailable and still offers the catalog.

**Can the seller bid?**  
No. `BiddingRules` returns `.sellerCannotBid`, the transaction returns that message, and the rules require `request.auth.uid != sellerId`.

**What if the bid equals the current price?**  
It is rejected. After the first bid, the next amount must be at least current price plus the minimum increment.

**Why iOS 16 if the simulator is 17.2?**  
The deployment target is 16.0 so the source stays on APIs from iOS 16, including `NavigationStack` and `PreviewProvider`. The only installed simulator runtime is iOS 17.2, which can run an iOS 16 app. The phone is on iOS 26.6.1, which Xcode 15.2 cannot deploy to.

**Which Firebase version and why?**  
10.29.0 exactly. It is the last 10.x release and the first line that officially requires Xcode 15.2, which is the Xcode installed on this Mac. Newer major versions are not used.

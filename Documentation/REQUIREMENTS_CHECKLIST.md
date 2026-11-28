# Requirements checklist

| Requirement | Status | Where | How to check | Still needed |
| --- | --- | --- | --- | --- |
| Business case | Done | `Documentation/BUSINESS_CASE.md` | Read the problem, users, scope, and workflows | Nothing |
| DummyJSON REST client | Done | `Services/Networking/APIClient.swift`, `ProductAPIService.swift`, `Models/Product.swift`, `Views/Explore/ExploreView.swift` | Open Explore. The banner says the catalog is not a live auction | Network |
| Codable JSON | Done | `ProductDecoder` | `NetworkingTests` | Nothing |
| Loading, error, retry, search, categories, empty state | Done | `ExploreViewModel`, `ExploreView`, `LoadingView.swift` | Explore with and without a network | Network for the live call |
| Camera and photo library | Done | `Services/Camera/CameraPicker.swift`, Info.plist usage strings | Simulator: library or Use sample photo. Device: camera, after a newer Xcode installs the app | iOS 26 device needs a newer Xcode |
| Preview, retake, local save | Done | Sell and Profile photo rows, `LocalImageStore.swift` | Add a sample photo, remove it, add another | Nothing |
| Firebase Auth | Done | `AuthenticationService.swift`, `AuthenticationFlowView.swift` | Register, sign in, reset password, log out | Publish nothing for Auth if Email/Password is already on |
| Firestore profile and auction CRUD | Done | `FirestoreUserService.swift`, `FirestoreAuctionService.swift` | Create, edit, and delete a listing | Publish `Firebase/firestore.rules` |
| Realtime listeners | Done | Home, detail, My Auctions | Bid on one simulator and watch the other | Two accounts |
| Transactional bidding | Done | `BiddingRules` in `Models/Bid.swift`, `placeBid` | Bid too low, bid as the seller, bid after the end time | Rules published |
| Bid history | Done | `auctions/{id}/bids`, `BidHistoryRow` | Open a lot after a bid | Rules published |
| Operation feedback | Done | Banners, progress, disabled buttons | Save, bid, and a failed request | Nothing |
| Image storage abstraction | Done | `ImageStorageService.swift`, Firebase and Cloudinary implementations | Default build shows the “not configured” message and does not write a fake URL | Cloudinary keys, or Blaze plus `ImageStorageProvider = firebase` |
| Security rules | Written, not published from this Mac | `Firebase/firestore.rules`, `Firebase/storage.rules` | Paste or `firebase deploy` as in `FIREBASE_SETUP.md` | You must publish them |
| Five-tab UI | Done | `MainTabView.swift` | Sign in and use Home, Explore, Sell, My Auctions, Profile | Nothing |
| MVVM and no single ContentView app | Done | `ViewModels/`, `Views/` | `ContentView.swift` is only the unused template screen | Nothing |
| Unit tests | Written; command-line run did not finish | `AuctionAppTests/` | Product > Test in Xcode on iPhone 15 / iOS 17.2 | Quit Xcode before a command-line `xcodebuild test`, or the run stalls |
| iOS 16 deployment, no Observation / SwiftData / `#Preview` | Done | Project target 16.0, `PreviewProvider` | Build with the installed Xcode 15.2 | Nothing |
| Physical iPhone 14 | Not run | Device is iOS 26.6.1; Xcode 15.2 cannot install it | Install from an Xcode that supports iOS 26 | A newer Mac and Xcode |

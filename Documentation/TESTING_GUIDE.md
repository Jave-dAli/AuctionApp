# Testing guide

## Automated tests

The unit tests do not need a signed-in Firebase user. From the project folder, with Xcode 15.2 selected:

```bash
export DEVELOPER_DIR="/Users/mac/Desktop/Xcode.app/Contents/Developer"
xcodebuild test \
  -project AuctionApp.xcodeproj \
  -scheme AuctionApp \
  -destination 'platform=iOS Simulator,name=iPhone 15,OS=17.2' \
  -only-testing:AuctionAppTests
```

| Test file | What it checks |
| --- | --- |
| `ValidationTests` | Email format, password length, empty registration, mismatched passwords |
| `AuctionFormTests` | A valid listing, empty title, zero price, zero increment, end time too soon |
| `BiddingLogicTests` | First bid, bid below the current price, bid equal to the current price, increment, seller bidding on their own lot, expired lot, cancelled lot |
| `NetworkingTests` | DummyJSON decoding, a product with no brand, an empty product list, invalid JSON, an empty body, a non-200 response, and a timeout |

`AuctionAppUITests` launches the simulator and waits for the email field on the sign-in screen.

## Manual tests and expected results

Use a simulator first. The connected iPhone 14 is on iOS 26.6.1, which this Xcode cannot install onto. See the README.

| Scenario | Steps | Expected result |
| --- | --- | --- |
| Register | Full name, a new email, password of at least 6 characters, matching confirmation | Account is created and Home opens. `users/{uid}` exists in Firestore. |
| Duplicate email | Register again with the same email | Message says an account already exists. |
| Sign in | Correct email and password | Home opens. Relaunching the app stays signed in. |
| Bad password | Wrong password | A visible error. The app stays on the sign-in screen. |
| Reset password | Forgot password, valid email | Firebase sends the reset mail, and the screen says so. |
| Sign out | Profile → Log out | Sign-in screen returns. |
| Catalog | Explore | “Downloading products…” then “Reading product data…”, then a grid. The banner says these are not live auctions. |
| Catalog search and category | Type a word and tap a category | The grid narrows. Clearing the search restores it. |
| Catalog failure | Turn off the network and tap retry after a failure | An error and a Try again button. The app does not crash. |
| Create auction | Sell, fill every field, end time at least 1 hour ahead | Success message. The lot appears on Home for this account and another account. |
| Invalid form | Leave the title empty or set the end time to now | The button does not pretend to save. The missing rules are listed. |
| Photos without cloud storage | Add a sample photo and list the auction | The auction is saved. The message says the photo stayed on this device and no image URL was stored. |
| Camera denied | On a device, refuse camera access | An alert. Library and sample photo still work. |
| Camera unavailable | Simulator → Take photo | A message that there is no camera. The app does not crash. |
| Bid | Another account opens the lot and bids at least the minimum | Current price updates without a manual refresh. Bid history gains a row. |
| Low bid | Enter the current price | The bid is rejected and the price does not change. |
| Own lot | Seller taps the lot | The bar says it is your auction. There is no place-bid action. |
| Ended lot | Set an end time, wait, or use a lot whose `endAt` is past | The status shows Ended and a new bid is rejected. |
| Edit and delete | My Auctions → Edit, then Delete | Only the owner sees those actions. Delete asks for confirmation and removes the listing. |
| Profile | Change the name and save | Firestore `fullName` changes. Email stays read-only. |
| Realtime | Two simulators, same lot | A bid on one appears on the other. |

## Security rules

After publishing `Firebase/firestore.rules`, repeat a bid with a second account and confirm a seller still cannot change `currentPrice` by editing the listing. The rules file is the source of those checks. This environment was not able to run the Firebase Emulator Suite as part of the build, so rule evaluation against the emulator is a manual step:

```bash
firebase emulators:start --only firestore --project auction-app-93548
```

Point the app at the emulator only for that session. Do not leave the app talking to the emulator for the demonstration unless you say so.

## What was executed in this workspace

Record the `xcodebuild test` result in the project README after a run. Do not treat a test as passed until that command exits successfully.

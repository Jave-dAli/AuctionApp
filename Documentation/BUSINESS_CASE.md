# AuctionApp Business Case

## Problem statement

People who want to sell a single item, and people who want to buy it, still depend on fixed-price listings or informal chat messages. A fixed price either leaves money on the table or scares buyers away. Chat-based sales have no shared clock, no public bid history, and no reliable record of who offered what. Buyers cannot tell whether a price is still current, and sellers cannot prove that the highest offer was accepted fairly.

## Proposed solution

AuctionApp is a native iOS marketplace for timed online auctions. A signed-in member lists an item with a starting price, a minimum raise, and an end time. Other members bid in real time. The highest valid bid is stored in Cloud Firestore, together with the full bid history. Product ideas can be browsed from the public DummyJSON catalog, but those catalog items are never presented as live auctions.

## Application objectives

1. Let a member create an account, sign in, reset a password, and sign out.
2. Let a seller publish, edit, and delete their own timed auction.
3. Let a bidder place a bid that is checked on the device and again inside a Firestore transaction.
4. Show live auctions, auctions that are ending soon, and recently added auctions.
5. Keep the bid price and bid history consistent when two people bid at the same time.
6. Let members attach a profile photo or an item photo, including a camera capture on a physical iPhone.
7. Give every network and database action a visible loading, success, or failure state.

## Target users

- Students and private sellers who want to auction one item without running a shop.
- Buyers who want a visible current price and a countdown.
- The course assessor, who needs to trace each feature to working iOS, Firebase, and REST code.

The app is not aimed at high-volume commercial auction houses. It does not take payment, calculate tax, or ship goods.

## Business scenario

A student photographs a used camera, sets a starting price of USD 40, a USD 5 minimum raise, and a 48-hour end time. Classmates open Home, see the countdown, and bid. Each accepted bid raises the current price and adds a row to the bid history. When the clock passes the end time, the auction is treated as ended and further bids are rejected. The seller can cancel or delete the listing. The sale itself is completed outside the app.

## Main functionalities

- Email and password registration, sign-in, sign-out, and password reset.
- Profile name and profile photo.
- Create, read, update, and delete auctions.
- Real-time auction lists and bid history.
- Transactional bidding with a minimum increment.
- Search and category filters for live auctions.
- A separate product catalog from `https://dummyjson.com/products`, with search, categories, loading, errors, and retry.
- Camera capture, photo-library selection, sample photos for the simulator, and a cloud-upload abstraction.

## Benefits

- Sellers get a single current price instead of scattered messages.
- Buyers can see how much time is left and what the last bid was.
- The class project demonstrates networking, media, authentication, Cloud Firestore, and a structured SwiftUI interface in one application.
- Invalid bids are rejected even if the on-screen check is bypassed, because the transaction and the security rules repeat the important checks.

## Scope and limitations

In scope:

- One iOS app, English interface, USD prices.
- Firebase Authentication and Cloud Firestore in project `auction-app-93548` (region me-central2, Dammam).
- DummyJSON as a read-only catalog.

Out of scope:

- Card payments, escrow, shipping, taxes, and invoicing.
- Push notifications when someone outbids you.
- A server job that closes every auction at the exact end second. The app and the security rules both refuse bids after `endAt`. A signed-in member can also mark an expired auction as ended.
- Firebase Storage uploads until the Blaze plan and a bucket are available. Photos still preview on the device.
- Installing this build on the connected iPhone 14. That phone is running iOS 26.6.1, and the installed Xcode is 15.2, which only includes the iOS 17.2 SDK. See the README.

## Technology stack

| Concern | Choice |
| --- | --- |
| Language | Swift 5.9 |
| UI | SwiftUI, MVVM, `ObservableObject` |
| Deployment target | iOS 16.0 |
| Build tools actually installed | Xcode 15.2, iOS 17.2 simulator |
| Identity | Firebase Authentication |
| Database | Cloud Firestore |
| Images | `ImageStorageService`, with Firebase Storage and Cloudinary implementations |
| Catalog | DummyJSON over `URLSession` |

## User workflows

1. Register with name, email, password, and confirmation. The app writes `users/{uid}`.
2. Sign in. Firebase restores the session on the next launch.
3. Browse Home. Search or tap a category. Open an auction.
4. Place a bid higher than the current price by at least the minimum increment.
5. Open Sell, add photos, and publish. The listing appears for other signed-in members.
6. Open My Auctions to see listings and bids, then edit or delete an owned listing.
7. Open Explore to browse DummyJSON products and, if signed in, copy the text into a new auction draft. The draft does not copy catalog image URLs into Firestore.
8. Update the profile name and photo, then log out.

## Security considerations

- Identity comes from Firebase Authentication. The app does not invent user IDs.
- Firestore rules deny unsigned writes, keep profile edits on the owner, keep auction edits and deletes on the seller, and check bid updates with `getAfter()`.
- Storage rules, ready for when a bucket exists, require authentication, restrict paths to the owner, allow only images, and cap size at 5 MB.
- The Cloudinary option uses an unsigned upload preset. The API secret is never placed in the app.
- Passwords are sent only to Firebase Authentication. They are not written to Firestore.
- A seller cannot bid on their own auction. An expired or cancelled auction cannot accept a bid. Those rules exist in `BiddingRules` and again in the Firestore transaction and security rules.

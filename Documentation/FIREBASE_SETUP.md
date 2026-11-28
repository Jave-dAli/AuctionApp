# Firebase setup

The iOS app is already registered. Do not create a second Firestore database and do not change the region.

| Setting | Value |
| --- | --- |
| Project ID | `auction-app-93548` |
| Firestore region | `me-central2` (Dammam) |
| iOS bundle ID | `com.example.Auction-App` |
| Auth providers needed | Email/Password |
| SDK pinned in the Xcode project | Firebase iOS SDK 10.29.0 |

## GoogleService-Info.plist

`AuctionApp/GoogleService-Info.plist` is copied into the app target. Its `BUNDLE_ID` is `com.example.Auction-App`, which matches the AuctionApp target. If you replace the file, download it from Firebase Console → Project settings → Your apps → iOS app with that exact bundle ID. Do not invent keys.

## Authentication

In Firebase Console → Authentication → Sign-in method, enable Email/Password. The app uses `createUser`, `signIn`, `sendPasswordReset`, and `signOut`. It does not use anonymous sign-in.

## Firestore

The database already exists in `me-central2`. Collections used by the app:

- `users/{userId}`
- `auctions/{auctionId}`
- `auctions/{auctionId}/bids/{bidId}`

Queries filter on a single field (`status` or `sellerId`) and sort on the device, so no composite index is required.

## Publish the security rules

The rules in the repository are not open test rules. They are not applied until you publish them. Until then, the console’s current rules decide whether writes succeed.

1. Install the Firebase CLI and sign in: `firebase login`.
2. From the project folder, select project `auction-app-93548`.
3. Deploy only the rules:

```bash
firebase deploy --only firestore:rules,storage --project auction-app-93548
```

Or paste `Firebase/firestore.rules` into Firebase Console → Firestore → Rules, and paste `Firebase/storage.rules` into Storage → Rules.

The Firestore rules:

- Deny access that is not explicitly allowed.
- Require authentication for reads and writes.
- Let a user create and update only `users/{their uid}`. Email, uid, and `createdAt` cannot be changed.
- Let a signed-in user create an auction only as themselves, with `currentPrice` equal to `startingPrice` and `currentBidderId` null.
- Let the seller edit descriptive fields without changing the current bid.
- Let a bidder update the price only when the new price meets the starting price or the minimum increment, the bidder is not the seller, the auction is active, and `request.time` is before `endAt`.
- Allow a bid document only when `getAfter()` shows the auction’s new `currentPrice` and `currentBidderId` match that bid.
- Allow the seller to delete bid documents, which the app does before deleting the auction.
- Allow a signed-in user to set `status` to `ended` only after `endAt`.

## Storage

Firebase Storage on this project cannot be used until the Blaze plan is enabled and a bucket exists. The app does not select Firebase Storage unless `ImageStorageProvider` is set to `firebase`.

`Firebase/storage.rules` is ready for that day. It requires authentication, limits writes to the matching user folder, accepts only `image/*` under 5 MB, and denies every other path.

Paths the Firebase implementation uses:

- `users/{userId}/profile/{imageId}.jpg`
- `auctions/{userId}/{auctionId}/{imageId}.jpg`

## Cloudinary instead of Firebase Storage

1. Create an unsigned upload preset in the Cloudinary console. Do not copy the API secret into the app.
2. In the AuctionApp target build settings, set:

| Info.plist key | Value |
| --- | --- |
| `ImageStorageProvider` | `cloudinary` or `auto` |
| `CloudinaryCloudName` | your cloud name |
| `CloudinaryUploadPreset` | the unsigned preset name |

3. Rebuild. The Sell and Profile screens upload JPEG data to `https://api.cloudinary.com/v1_1/{cloudName}/image/upload` and store the returned `https` URL.

Unsigned uploads cannot be deleted from the phone without the API secret. The Cloudinary delete method reports that instead of embedding a secret. Auction deletion still removes the Firestore documents.

## What works before you publish rules or configure images

- The catalog tab can load DummyJSON without Firestore.
- Sign-in and auctions need the existing Firebase project and published rules that allow the operations above.
- Photos can be previewed and kept on the device with no cloud provider. The app will say that no remote URL was saved.

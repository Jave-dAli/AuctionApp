# AuctionApp — Project Report

## 1. Auction App introduction

AuctionApp is a native iOS application built with Swift and SwiftUI for the Advanced Mobile Applications course. It lets signed-in members buy and sell items through timed online auctions. A seller lists a product with a starting price, a minimum bid increment, and an end time. Other members place bids while the auction is open. The highest valid bid becomes the current price, and the bid history stays visible on the auction detail screen.

The interface is organised as five tabs: Home, Explore, Sell, My Auctions, and Profile. Home shows live auctions from the cloud database. Explore loads a product catalog from the DummyJSON REST API for discovery and inspiration; those catalog products are not live auctions. Sell creates a new listing. My Auctions shows items the member sells or has bid on. Profile shows the account name, email, and profile photo controls.

The app follows the MVVM architecture. Views display state, ViewModels hold form and screen logic, and Services talk to Firebase Authentication, Cloud Firestore, `URLSession`, the camera, and local image storage. The deployment target is iOS 16.0.

## 2. Problem statement

People who want to sell a single item, and people who want to buy it, often rely on fixed-price posts or informal chat messages. A fixed price either leaves money on the table or pushes buyers away. Chat-based sales have no shared countdown, no public bid history, and no clear record of who offered what. Buyers cannot tell whether a price is still current. Sellers cannot prove that the highest offer was accepted fairly.

Existing general marketplaces are heavy for a one-off student or private sale. They may require a full shop, payments, or shipping. What is missing is a focused mobile experience for timed bidding: one current price, a visible clock, and a trustworthy bid list on the phone the user already carries.

## 3. Project objectives

1. Deliver a coherent native iOS auction marketplace, not a set of disconnected screens.
2. Allow members to register, sign in, reset a password, and sign out with email and password.
3. Allow sellers to create, view, edit, and delete their own timed auctions.
4. Allow bidders to place bids that are validated on the device and again in a Firestore transaction.
5. Show live auctions, auctions ending soon, and recently added auctions on Home.
6. Connect to a real external REST API (DummyJSON) with search, categories, loading, errors, and retry.
7. Capture product and profile photos with the camera or the photo library, with a sample-photo path for the simulator.
8. Keep auction photos and profile photos on the device by default, while keeping the design open for Firebase Storage or another cloud provider later.
9. Give every important operation a clear loading, success, or failure state.
10. Document the business case, architecture, setup, and testing so the project can be assessed and handed over.

## 4. Business case and target users

### Business case

AuctionApp replaces informal “best offer” chats with a single timed auction. A seller photographs an item, sets rules, and publishes a listing. Buyers compete under the same end time. The current price and bid history are shared, which reduces disputes about who bid what and when. The application does not process payments or arrange shipping; the sale can be completed outside the app once the auction ends. That keeps the scope suitable for a university mobile project while still solving a real coordination problem.

### Target users

- Students and private sellers who want to auction one item without running a full online shop.
- Buyers who want a visible current price and a countdown before they bid.
- Course assessors who need to map each assignment requirement to working SwiftUI, networking, media, authentication, and database code.

The app is not aimed at large commercial auction houses. It does not calculate tax, send push notifications, or handle logistics.

## 5. Application features

| Area | Features |
| --- | --- |
| Authentication | Registration (full name, email, password, confirm password), sign-in, sign-out, forgot password / password reset email, input validation, auth-state routing to protected tabs |
| Home | Welcome message, search, category chips, featured auctions, ending soon, recently added, auction cards |
| Explore | DummyJSON products via `URLSession` and `Codable`, search, category filter, product detail, loading, error, retry, empty state; banner that catalog items are not live auctions |
| Sell | Title, description, category, starting price, minimum increment, end date/time, photos, validation, save feedback |
| Auction detail | Images, seller info, starting and current price, remaining time, bid history, place-bid sheet with validation messages |
| My Auctions | Listings created by the user, auctions the user has bid on, status, highest bid, edit and delete for owned lots |
| Profile | Name, email, profile image, edit profile, activity summary, logout |
| Media | Camera capture on a real iPhone, photo library, sample photos in the simulator, preview, retake/cancel, local save for temporary and listing use |
| Image storage | Photos are stored locally on the device. An `ImageStorageService` abstraction is already in the project, with Firebase Storage and Cloudinary implementations available when cloud upload is configured |
| Quality | Shared components (cards, search bar, chips, loading/empty/error views, buttons), consistent theme, bottom tab navigation |

## 6. How the application solves the identified problem

AuctionApp answers the problems in Section 2 in a direct way.

**One shared price instead of scattered messages.** Every successful bid updates the auction’s current price in Cloud Firestore. Home and the detail screen show that price to every signed-in member, so buyers are not guessing from private chats.

**A shared clock.** Each listing has an `endAt` time. The detail screen shows remaining time. Bids after the end are rejected in the bidding rules and again in the transaction and security rules, so the auction does not stay open by accident.

**A fair, visible history.** Each accepted bid is stored under `auctions/{id}/bids`. The detail screen lists who bid and how much. Sellers and buyers can see the same record.

**Clear ownership and control.** Only the seller can edit or delete their listing. A seller cannot bid on their own auction. Profile updates apply only to the signed-in user’s own document.

**Inspiration without false auctions.** Explore uses DummyJSON so the app meets the external REST requirement. The UI states that those products are not live auctions. Live lots always come from Firestore.

**Media without blocking the rest of the app.** Sellers and members can capture photos with the camera or choose from the library. Images are saved on the device so listing and profile flows work without a paid cloud storage plan. The storage layer is already designed so Firebase Storage (or Cloudinary) can be switched on later by configuration, without rewriting the Sell and Profile screens. Until that happens, the app does not invent remote URLs or claim that a cloud upload succeeded.

**Visible feedback.** Loading indicators, empty states, error banners, and disabled controls during saves and bids stop silent failures. Users know when a bid was rejected and why.

Together, these features turn informal bargaining into a timed auction on the phone: one price, one clock, one history, with photos captured on the device and a clear path to cloud storage when the project needs it.

---

*Repository:* https://github.com/Jave-dAli/AuctionApp  
*Related documents:* `BUSINESS_CASE.md`, `ARCHITECTURE.md`, `FIREBASE_SETUP.md`, `README.md`

# ScanDine setup and acceptance checks

## Before trying checkout

The app is configured for the existing Firebase project qrcaffeteria and Android application com.scandine.app. No backend changes are applied by building this copy. Use a staging project first if the original app has active users. To change projects regenerate FlutterFire options and native Firebase configuration together.

1. In Authentication enable Anonymous and Email/Password. Create the first team account. In Firestore set users/{its Firebase Auth UID} with role equal to admin. Only trusted users should have this role. A disabled role removes staff permissions. Disable the account in Firebase Auth separately if needed.
2. Create Firestore and Storage. Review firestore.rules, storage.rules and indexes. Staff currently have menu editing permissions, including product prices and deletion. Confirm that this matches cafeteria policy before rollout. Restrict Firebase API keys to intended apps and services. Register Android App Check with Play Integrity before enforcing it. Validate debug builds separately.
3. Use Node 22 for the backend. Confirm billing and the intended project before running deployment commands. Cloud Functions requires a billing-enabled project. Deploy the callable first. The new rules block old customer clients from creating orders, so coordinate the switch with users.

```powershell
flutter pub get
npm --prefix functions ci
npm --prefix functions run build
node --test functions/order.test.js
firebase deploy --project qrcaffeteria --only functions:createOrder,functions:ready,functions:kitchen
firebase deploy --project qrcaffeteria --only firestore:rules,firestore:indexes,storage
flutter run
```

4. Wait for index creation. In a debug build use the admin menu seed icon only if needed. Check that categories and products use matching document IDs and categoryId values. Products must include a name, integer rupee price, categoryId and inStock flag. Optional addOns is an array of maps with unique name and integer price. Manage categories using their numeric order field.
5. Under Manage, create an active table with ID 12, then print or view its QR. Configure pricing, open and acceptingOrders. Default pricing uses 5 percent GST on the subtotal before discount plus INR 10. Daily token numbering restarts at midnight in India. Kitchen and report dates use device local time. Use India time on team devices.
6. Test with a fresh guest session and a second device signed in as staff. Open table 12, add variations, apply a coupon, place a counter order and check the ticket on both devices. Verify pending cancellation, acceptance, simultaneous item checks, ready notification, payment collection and serving. Try another guest to confirm history isolation. Check a water request and a closed cafeteria. Compare the report to the tickets. Anonymous sign-out loses access to that session's history and favourites.

## Optional Razorpay test flow

Keep the default counter build for normal use. The test flow is accessible on an unpaid ticket after creation. Use only test credentials and a staging project. The backend requires captured payment and verifies the signature, provider order, amount and currency. Starting a gateway order locks out counter collection and cancellation. Failed or interrupted attempts require reconciliation. No production webhook recovery or refunds are provided.

```powershell
firebase functions:secrets:set RAZORPAY_ID --project qrcaffeteria
firebase functions:secrets:set RAZORPAY_SECRET --project qrcaffeteria
firebase deploy --project qrcaffeteria --only functions:payment
flutter run --dart-define=RAZORPAY_TEST=true
```

## Validation scope

Flutter tests cover models, pricing, menu interaction, cart variants and routing. Backend tests use a transaction stub. They do not check deployed rules, network calls, real payment capture, FCM delivery, camera access or printer hardware. Verify these on devices. Configure APNs before testing iOS. The existing Android release configuration uses debug signing. Replace it before distribution.

## Remaining playbook work

The current version includes the optional table-service feature. It does not implement loyalty, reviews, group checkout, scheduled orders, localization or voice search. Remaining refinements include scheduled menu availability, kitchen undo, cursor pagination, a full checkout stepper, a theme switch, full accessibility and dark-mode review, permission settings shortcuts, and complete repository/model separation. The order ETA is a fixed 15-minute estimate. Sales totals include all non-cancelled tickets. Collected totals count paid tickets only.

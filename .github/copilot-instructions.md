# Project: ScanDine, QR-based cafeteria ordering app

Stack: Flutter (Dart 3.8+), Firebase (Auth, Firestore, Storage, Cloud Messaging, Crashlytics).
Package import prefix is `package:scandine/...`.
Currency is INR (₹). Prices are stored as integers in rupees.

## Roles
customer (guest or signed in), staff, admin. Role is stored in Firestore `users/{uid}.role`.
Customers never see staff/admin entry points on the first screen.

## Architecture rules
- Feature-first folders: lib/core (theme, constants, utils, widgets), lib/data (models, repositories),
  lib/features/{auth,menu,cart,orders,staff,admin,profile}.
- State management: Riverpod (flutter_riverpod). No static/global mutable state. Remove the static `Cart` class.
- Models are immutable classes with fromMap/toMap/copyWith: Product, Category, CartItem, AppOrder, OrderItem, AppUser, Coupon, DiningTable.
- Screens never call FirebaseFirestore directly; they use repositories exposed through providers.
- One reusable CategoryPage and one reusable ProductDetailPage. Never create per-category copies of a screen.
- Firestore order field for the table is ALWAYS `tableId` (string). Never `table`.
- Order status values are exactly: Pending, Preparing, Ready, Served, Cancelled (use an enum with a single color/label mapping).
- All colors, text styles, spacing and radii come from the theme in lib/core/theme. No hardcoded Colors.green or hex colors in screens.
- Every async screen handles loading (shimmer), error (message + retry) and empty (illustration + action) states.
- Always check `mounted` / `context.mounted` after awaits before using BuildContext.
- Use `withValues(alpha: ...)` instead of deprecated `withOpacity`.
- Never trust the client for money: totals, discounts and fees are computed by a single PricingService and re-validated server-side
  (Firestore rules / Cloud Function).
- Accessibility: min 48x48 tap targets, Semantics labels on icon buttons and images, support large text, sufficient contrast.
- Keep code `flutter analyze` clean. Add unit tests for pricing/coupon logic and widget tests for cart.
- Do not remove or rename existing assets in assets/images.
- Make small, reviewable changes. After finishing a task, list the files changed and anything I must do manually.
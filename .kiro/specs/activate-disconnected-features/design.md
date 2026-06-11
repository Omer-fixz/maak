# Activate Disconnected Features — Bugfix Design

## Overview

The Maak ride-sharing app has numerous fully-implemented screens and services that are unreachable due to missing navigation wiring, hardcoded test UUIDs, and empty action handlers. This design document formalises the bug condition across all 15 disconnection points, defines the expected behavior after the fix, hypothesizes root causes for each category of defect, and lays out a structured testing strategy that verifies fixes without regressing any existing working behavior.

The fix approach is surgical: each change targets exactly the disconnected wire without altering surrounding logic. No new architectural patterns are introduced — all fixes reuse existing screens, providers, and services that are already implemented.

---

## Glossary

- **Bug_Condition (C)**: The union of all conditions that result in a disconnected feature — a navigation dead-end, a hardcoded UUID being used in place of the real auth user ID, or an empty/stubbed action handler being wired to a user-facing button
- **Property (P)**: The desired post-fix behavior — the correct screen is reached, the real authenticated user's ID is used, and the action handler executes the expected database or navigation operation
- **Preservation**: All navigation flows, data queries, and UI behaviors that are already working correctly and must remain unchanged by this fix
- **`_AuthGate`**: The widget in `lib/main.dart` that reads the authenticated user's profile and routes them to the correct dashboard based on `user_role`
- **`userRole`**: The Dart field on the `ProfileModel` mapped to the Supabase column `user_role`; distinct from the column `role` that was incorrectly written during registration
- **`isBugCondition(X)`**: The pseudocode function (defined below) that returns `true` for any app interaction `X` that exhibits one of the 15 disconnection defects
- **`fixedApp(X)`**: The result of applying all fixes to the app and then executing interaction `X`
- **`originalApp(X)`**: The behavior of the app before any fix is applied
- **HARDCODED_TEST_UUID**: The literal string `'9f583f76-963d-425b-8f35-a13123896561'` that appears in `MyTripsScreen`, `WalletScreen`, and `CreateTripScreen`

---

## Bug Details

### Bug Condition

The bug manifests across 15 distinct disconnection points, grouped into four categories: navigation/routing defects, hardcoded UUID defects, empty action handler defects, and dead code defects. In every case the underlying feature implementation is complete and correct in isolation — the defect is purely in the wiring layer.

**Formal Specification:**

```
FUNCTION isBugCondition(X)
  INPUT:  X of type AppNavigationOrDataInput
  OUTPUT: boolean

  // Category A — Navigation / Routing disconnections
  IF X.action == 'register'
     AND X.upsertPayload.containsKey('role')
     AND NOT X.upsertPayload.containsKey('user_role')
    RETURN true   // Fix 1: wrong column name

  IF X.userRole == 'driver'
     AND X.action IN ['login', 'sessionRestore', 'register']
     AND X.driverDetailsRecord == null
     AND X.navigatedTo == '/driver_dashboard'
    RETURN true   // Fix 2: onboarding bypass

  IF X.action == 'appLaunch'
     AND X.initialRoute != 'SplashScreen'
    RETURN true   // Fix 4: splash skipped

  IF X.action == 'bookingSuccess'
     AND X.screen == 'RoutePreviewScreen'
     AND X.navigatedTo != 'ActiveTripPassengerScreen'
    RETURN true   // Fix 6: wrong post-booking navigation

  IF X.screen == 'RoutePreviewScreen'
     AND X.action == 'chatButtonTapped'
     AND X.navigatedTo == null          // shows SnackBar instead
    RETURN true   // Fix 8: chat button dead

  IF X.screen == 'DriverDashboard'
     AND X.tab == 0                     // رحلاتك tab
     AND NOT exists(FAB in scaffold)
    RETURN true   // Fix 5: no create-trip FAB

  IF X.screen == 'AdminDashboard'
     AND NOT exists(tile navigatesTo 'DriverVerificationScreen')
    RETURN true   // Fix 12: verification tile missing

  // Category B — Hardcoded UUID defects
  IF X.screen IN ['MyTripsScreen', 'WalletScreen', 'CreateTripScreen']
     AND X.userIdUsed == HARDCODED_TEST_UUID
    RETURN true   // Fixes 9, 10, 11

  // Category C — Empty / stubbed action handlers
  IF X.screen == 'ActiveTripPassengerScreen'
     AND X.action == 'cancelTripTapped'
     AND X.handler == EMPTY_CLOSURE
    RETURN true   // Fix 7: cancel trip stubbed

  IF X.screen == 'ProfileScreen'
     AND X.action == 'accountItemTapped'
     AND X.handler == EMPTY_CLOSURE
    RETURN true   // Fix 11 (profile): profile items stubbed

  IF X.screen == 'IdUploadScreen'
     AND X.action == '_proceed'
     AND X.uploadedToStorage == false
    RETURN true   // Fix 14: simulated upload

  IF X.screen == 'WalletScreen'
     AND X.action == 'topupReceiptSelected'
     AND X.imageUploadedToStorage == false
    RETURN true   // Fix 10 (image): receipt not persisted

  // Category D — Dead code
  IF X.file == 'lib/main_reference.dart' AND exists(file)
    RETURN true   // Fix 15a: dead entry point

  IF X.file == 'lib/screens/trips/trips_screen.dart'
     AND NOT referencedAnywhere(file)
    RETURN true   // Fix 15b: dead screen

  RETURN false
END FUNCTION
```

### Concrete Examples of Bug Manifestation

- **Fix 1 — Role column**: A user registers as a driver. The `profiles` row has `role = 'driver'` but `user_role = null`. `_AuthGate` reads `profile.userRole` (mapped to `user_role`), gets `null`, defaults to passenger routing. The driver lands on `ClientDashboard` and cannot create trips.

- **Fix 2 — Onboarding bypass**: A driver registers, lands on `_AuthGate` with `user_role = 'driver'` (after Fix 1), and is immediately routed to `DriverDashboard`. No `driver_details` row was ever checked. The driver can access the dashboard without submitting any documents.

- **Fix 5 — Create trip FAB**: A driver opens the "رحلاتك" tab in `DriverDashboard`. There is no FAB. `CreateTripScreen` is fully implemented but completely unreachable from the driver UI.

- **Fix 6 — Post-booking navigation**: A passenger books a trip. The success dialog shows. On dismiss, `Navigator.pop(context)` returns to `RideSearchScreen`. `ActiveTripPassengerScreen` — which shows real-time driver location — is never opened.

- **Fix 9 — Hardcoded UUID**: Any authenticated user opens `MyTripsScreen`. Both the driver trips query and the passenger bookings query use `'9f583f76-963d-425b-8f35-a13123896561'` as the user ID. They see another user's data (or nothing if that test record was deleted).

- **Fix 12 — Verification tile**: An admin opens `AdminDashboard`. There is no tile for `DriverVerificationScreen`. Pending driver verification requests are invisible to admins and cannot be approved or rejected.

---

## Expected Behavior

### Preservation Requirements

**Unchanged Behaviors:**

- An authenticated driver with an existing approved `driver_details` record SHALL continue to be routed directly to `DriverDashboard` without seeing the onboarding screen again
- An authenticated passenger SHALL continue to be routed to `ClientDashboard` exactly as before
- An admin SHALL continue to be routed to `AdminDashboard` with all existing stats and the "إدارة السائقين والمخالفات" tile intact
- The `ChatScreen` conversations inbox in both `ClientDashboard` and `DriverDashboard` bottom navigation SHALL continue to work — the chat wiring from `RoutePreviewScreen` is purely additive
- `DriverOnboardingScreen._submit()` successfully completing and calling `Navigator.pushReplacementNamed(context, '/dashboard')` SHALL continue to work
- `DriverManagementScreen` navigating to `DriverFinanceScreen` per driver via the finance icon button SHALL continue to work
- `ProfileScreen`'s "طرق الدفع" tile that already navigates to `WalletScreen` SHALL continue to navigate there (or may be updated to `PaymentMethodsScreen` as an improvement)
- All authenticated user flows that currently use the real `currentUser?.id` (e.g., `TripRepository`, chat providers) SHALL remain entirely unaffected

**Scope of the fix:**

All inputs that do NOT satisfy `isBugCondition(X)` — meaning all existing, correctly wired flows — must produce exactly the same result before and after this fix is applied. No architectural changes, no new state management patterns, no database schema changes (the `user_role` column already exists; the bug is that the wrong column name `role` was written).

---

## Hypothesized Root Cause

### Category A — Navigation / Routing

1. **Column name typo (Fix 1)**: The `profiles` table has a column `user_role`. The `ProfileModel` Dart class maps it correctly from JSON key `user_role`. However, in `registration_screen.dart` the upsert payload uses the key `'role'` (without the `user_` prefix), silently writing to a different column that is not read by `_AuthGate`.

2. **Missing driver_details check (Fix 2)**: `_AuthGate` and `LoginScreen` route drivers to `/driver_dashboard` with a simple `user_role == 'driver'` check. No follow-up query to `driver_details` exists at the routing decision point. The `DriverOnboardingScreen` exists and is complete but has no automatic trigger.

3. **Splash screen not wired as initial route (Fix 4)**: `main.dart` sets `home:` to a `Column(children: [ConnectivityBanner(), _AuthGate()])` rather than `SplashScreen`. `SplashScreen` presumably exists as a standalone widget but is never referenced from `main.dart`.

4. **`/otp` route not registered (Fix 3)**: The `routes:` map in `MaterialApp` in `main.dart` does not contain `'/otp'`. Any `Navigator.pushNamed(context, '/otp')` would throw a `RouteSettings` error. The OTP screen is implemented but dead.

5. **Post-booking calls pop instead of push (Fix 6)**: After the success dialog in `_bookTrip()`, the code calls `Navigator.pop(context)` to return to the search screen. The developer who wrote `ActiveTripPassengerScreen` likely intended to add a `Navigator.pushReplacement` call here but it was never wired.

6. **Chat button shows SnackBar (Fix 8)**: The "تواصل" button in `RoutePreviewScreen` has `onPressed` wired to a `ScaffoldMessenger.showSnackBar` call with the text "قريباً". This is placeholder code that was never replaced with real navigation.

7. **No FAB in DriverDashboard (Fix 5)**: `DriverDashboard`'s `Scaffold` has no `floatingActionButton` property. `CreateTripScreen` is never referenced from this dashboard.

8. **Missing admin tile (Fix 12)**: `AdminDashboard` does not include a `_SettingsTile` for `DriverVerificationScreen`. The screen is fully implemented but the admin routing entry was omitted.

### Category B — Hardcoded UUIDs

9. **Test data left in place (Fixes 9, 10, 11)**: During development, `MyTripsScreen`, `WalletScreen`, and `CreateTripScreen` were written with a literal UUID so they could be tested before authentication was implemented. The UUID was never replaced with the real auth ID call before committing.

### Category C — Empty Handlers

10. **Cancel trip stub (Fix 7)**: `ActiveTripPassengerScreen` has a cancel button with `onPressed: () {}`. The developer likely scaffolded the UI first and planned to implement the cancellation logic separately, but it was never completed.

11. **Profile account items empty (Fix 11)**: Items in `ProfileScreen`'s Account tab that do not yet have target screens were wired with `onTap: () {}` as placeholder code. They should at minimum show a "coming soon" dialog.

12. **ID upload simulated (Fix 14)**: `IdUploadScreen._proceed()` uses a `Future.delayed` to simulate an upload. The real Supabase Storage upload logic was never wired.

13. **Wallet receipt not uploaded (Fix 10 — image)**: `WalletScreen._showTopupDialog()` picks an image into a `File?` variable but never calls `ImageService.uploadImage`. The URL is never included in the `TransactionModel`.

### Category D — Dead Code

14. **`main_reference.dart` exists (Fix 15a)**: An alternative `main()` entry point file exists in the project. It is never imported or used but creates ambiguity about the authoritative entry point.

15. **`trips_screen.dart` unreferenced (Fix 15b)**: A legacy trips screen exists alongside the actively used `RideSearchScreen` with no references pointing to it.

---

## Correctness Properties

Property 1: Bug Condition — Disconnected Features Become Reachable and Functional

_For any_ app interaction `X` where `isBugCondition(X)` returns `true`, the fixed app SHALL:
- Route the user to the correct, intended screen (no dead-ends or wrong dashboards)
- Use the real authenticated user's ID from `Supabase.instance.client.auth.currentUser?.id` instead of HARDCODED_TEST_UUID
- Execute the intended action handler (database write, navigation, or upload) instead of an empty closure or simulated delay
- Persist the correct column name (`user_role`) so that role-based routing reads the same value that was written

**Validates: Requirements 2.1, 2.2, 2.3, 2.4, 2.5, 2.6, 2.7, 2.8, 2.9, 2.10, 2.11, 2.12, 2.13, 2.14, 2.15, 2.16**

Property 2: Preservation — Existing Working Flows Are Unaffected

_For any_ app interaction `X` where `isBugCondition(X)` returns `false` (i.e., the interaction does not involve any of the 15 disconnection points), the fixed app SHALL produce exactly the same behavior as the original app, preserving all routing decisions, data queries, and UI responses for users and flows that were already working correctly before the fix.

**Validates: Requirements 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.8, 3.9, 3.10**

---

## Fix Implementation

### Changes Required

#### Fix 1 — Registration Role Column

**File:** `lib/screens/registration_screen.dart`

**Function:** `_register()`

**Specific Changes:**
1. In the `profiles` upsert payload (around line 67), change the key `'role': _role` to `'user_role': _role`
2. No other changes — the column `user_role` already exists in the Supabase schema and `ProfileModel` already reads from it

---

#### Fix 2 — Driver Onboarding Enforcement

**File:** `lib/main.dart` (`_AuthGate`), `lib/screens/login_screen.dart`

**Specific Changes:**
1. Create a shared helper method `_navigateDriver(BuildContext context, String userId)`:
   ```
   query driver_details WHERE user_id = userId (maybeSingle)
   IF result is null OR result['is_approved'] == false
     → Navigator.pushReplacementNamed(context, '/driver_onboarding')
   ELSE
     → Navigator.pushReplacementNamed(context, '/driver_dashboard')
   ```
2. In `_AuthGate`, replace the direct `/driver_dashboard` push with a call to `_navigateDriver`
3. In `LoginScreen._signIn()`, replace the direct `/driver_dashboard` push with a call to `_navigateDriver`
4. Wrap the query in a try/catch; on network error, navigate to `/driver_dashboard` with a warning snackbar (per Req-2 AC 4)

---

#### Fix 3 — Register Named Routes

**File:** `lib/main.dart`

**Specific Changes:**
1. Add to the `routes:` map:
   ```dart
   '/otp': (_) => const OtpScreen(),
   '/driver_onboarding': (_) => const DriverOnboardingScreen(),
   ```

---

#### Fix 4 — SplashScreen as Initial Route

**File:** `lib/main.dart`

**Specific Changes:**
1. Change `home:` from the `Column(ConnectivityBanner + _AuthGate)` to `home: const SplashScreen()`
2. Ensure `SplashScreen` wraps with `ConnectivityBanner` either internally or as a wrapper before transitioning to `_AuthGate`

**File:** `lib/screens/splash_screen.dart`

**Specific Changes:**
1. After the splash animation, call `Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ConnectivityBanner(child: _AuthGate())))` (or use the named route approach if `_AuthGate` is registered)

---

#### Fix 5 — Create Trip FAB in Driver Dashboard

**File:** `lib/screens/dashboards/driver_dashboard.dart`

**Specific Changes:**
1. Add `floatingActionButton:` property to the `Scaffold`:
   ```dart
   floatingActionButton: _tab == 0
       ? FloatingActionButton(
           onPressed: () => Navigator.push(context,
               MaterialPageRoute(builder: (_) => const CreateTripScreen())),
           child: const Icon(Icons.add_rounded),
         )
       : null,
   ```

**File:** `lib/screens/trips/create_trip_screen.dart`

**Specific Changes:**
1. Remove the `final String _testUserId = '9f583f76-963d-425b-8f35-a13123896561'` constant declaration
2. If `currentUser == null` at submission, throw an error / show a snackbar instead of falling back to the hardcoded UUID

---

#### Fix 6 — Post-Booking Navigation to ActiveTripPassengerScreen

**File:** `lib/screens/map/route_preview_screen.dart`

**Function:** `_bookTrip()`

**Specific Changes:**
1. After the success dialog is dismissed, add:
   ```dart
   if (mounted) {
     Navigator.pushReplacement(context, MaterialPageRoute(
       builder: (_) => ActiveTripPassengerScreen(tripId: widget.trip.id),
     ));
   }
   ```
2. Remove the existing `Navigator.pop(context)` that returns to the search screen

---

#### Fix 7 — Cancel Trip in ActiveTripPassengerScreen

**File:** `lib/screens/trips/active_trip_passenger_screen.dart`

**Specific Changes:**
1. Implement `_cancelTrip()` as described in the bug analysis:
   - Show a confirmation `AlertDialog`
   - On confirm, update `bookings` row with `status = 'cancelled'` matching `trip_id` and `passenger_id`
   - On success, call `Navigator.pop(context)`
   - On error, show a `SnackBar` with the error message
2. Replace `onPressed: () {}` on the cancel button with `onPressed: _cancelTrip`

---

#### Fix 8 — Chat Button in RoutePreviewScreen

**File:** `lib/screens/map/route_preview_screen.dart`

**Specific Changes:**
1. Replace the `SnackBar` call in the "تواصل" button `onPressed` with:
   ```dart
   Navigator.push(context, MaterialPageRoute(
     builder: (_) => ChatScreen(
       recipientId: widget.trip.driverId,
       recipientName: _driverProfile?.fullName ?? 'الكابتن',
     ),
   ));
   ```

**File:** (Wherever `ChatScreen` is defined)

**Specific Changes:**
1. Add optional named parameters `recipientId` and `recipientName` to `ChatScreen`
2. If `recipientId` is provided, open the chat conversation directly with that user instead of showing the inbox

---

#### Fix 9 — MyTripsScreen Real User ID

**File:** `lib/screens/trips/my_trips_screen.dart`

**Specific Changes:**
1. Remove `final String _testUserId = '...'`
2. Convert `MyTripsScreen` to a `ConsumerWidget` (if not already)
3. Use `Supabase.instance.client.auth.currentUser?.id ?? ''` in place of the hardcoded UUID for both `_DriverTripsView` and `_PassengerBookingsView`

---

#### Fix 10 — WalletScreen Real User ID + Receipt Upload

**File:** `lib/screens/profile/wallet_screen.dart`

**Specific Changes:**
1. Replace `_userId` field initialization with `Supabase.instance.client.auth.currentUser?.id ?? ''`
2. In `_showTopupDialog()`, after picking an image, call `_imageService.uploadImage(file: image!, type: UploadType.public, folder: 'topup_receipts')` and include the returned URL in the `TransactionModel`

---

#### Fix 11 — ProfileScreen Coming Soon + Payment Wiring

**File:** `lib/screens/profile/profile_screen.dart`

**Specific Changes:**
1. Add a `_showComingSoon(BuildContext context)` helper that shows an `AlertDialog` titled "قريباً"
2. Wire all empty `onTap: () {}` handlers to `_showComingSoon`
3. Wire "طرق الدفع" to `PaymentMethodsScreen` instead of (or in addition to) `WalletScreen`
4. Wire "المدفوعات والمستردات" and "طرق السحب" to `WalletScreen`

---

#### Fix 12 — AdminDashboard Driver Verification Tile

**File:** `lib/screens/dashboards/admin_dashboard.dart`

**Specific Changes:**
1. Add a new `_SettingsTile`:
   ```dart
   _SettingsTile(
     icon: Icons.verified_user_rounded,
     title: 'طلبات توثيق السائقين',
     onTap: () => Navigator.push(context, MaterialPageRoute(
         builder: (_) => const DriverVerificationScreen())),
   ),
   ```

---

#### Fix 13 — DriverManagementScreen Finance Navigation

**File:** `lib/screens/dashboards/admin/driver_management_screen.dart`

**Specific Changes:**
1. In the driver list item, add an `IconButton` with a finance icon that navigates to `DriverFinanceScreen(driverId: driver['id'], driverName: driver['full_name'])`

---

#### Fix 14 — IdUploadScreen Real Supabase Upload

**File:** `lib/screens/liveness/id_upload_screen.dart`

**Function:** `_proceed()`

**Specific Changes:**
1. Replace the `Future.delayed` simulation with actual Supabase Storage upload:
   ```
   bytes ← await _idImage!.readAsBytes()
   userId ← Supabase.instance.client.auth.currentUser?.id ?? 'unknown'
   upload to bucket 'verification_docs', path 'ids/{userId}.jpg', with upsert = true
   navigate to LivenessCheckScreen on success
   show SnackBar on error
   ```

---

#### Fix 15 — Dead Code Removal

**Actions:**
1. Delete `lib/main_reference.dart`
2. Delete `lib/screens/trips/trips_screen.dart`
3. Evaluate and remove if unreferenced: `lib/screens/profile_dashboard_screen.dart`, `lib/screens/home_map_screen.dart`, `lib/screens/map_screen.dart`

---

## Testing Strategy

### Validation Approach

The testing strategy follows a two-phase approach: first, surface counterexamples that demonstrate each disconnection on the unfixed code, then verify each fix works correctly and that all preservation properties hold.

Because many of the fixes are navigation-level wiring changes, integration and widget tests are the primary vehicle for verifiable checks. Property-based tests (PBT) are used for the data-layer fixes (UUID substitution and column name correctness) where generating many random inputs provides stronger coverage guarantees.

---

### Exploratory Bug Condition Checking

**Goal:** Surface counterexamples that demonstrate each bug BEFORE implementing the fix. Confirm or refute the root cause analysis. If we refute, we will need to re-hypothesize.

**Test Plan:** Write widget tests and unit tests that simulate each interaction in `isBugCondition` and assert the expected behavior. Run these tests against the UNFIXED code to observe failures and understand the root cause.

**Test Cases:**

1. **Role Column Test (Fix 1)**: Call the registration upsert with `_role = 'driver'` and assert that the resulting map contains key `'user_role'` → will fail on unfixed code (finds `'role'` instead)
2. **Driver Onboarding Bypass Test (Fix 2)**: Mock `driver_details` to return null; simulate driver login; assert navigation goes to `DriverOnboardingScreen` → will fail (goes to `DriverDashboard`)
3. **Splash Route Test (Fix 4)**: Pump `MaterialApp` and assert the first widget shown is `SplashScreen` → will fail (shows `_AuthGate` via the Column)
4. **Post-Booking Navigation Test (Fix 6)**: Simulate a successful booking in `RoutePreviewScreen`; assert that `ActiveTripPassengerScreen` is pushed → will fail (pop is called instead)
5. **Chat Button Test (Fix 8)**: Tap the "تواصل" button; assert that `ChatScreen` is pushed → will fail (shows SnackBar)
6. **FAB Visibility Test (Fix 5)**: Pump `DriverDashboard` on tab 0; assert a FAB is present → will fail (no FAB)
7. **Admin Verification Tile Test (Fix 12)**: Pump `AdminDashboard`; assert a tile with `DriverVerificationScreen` navigation exists → will fail
8. **Hardcoded UUID Test (Fixes 9/10)**: Load `MyTripsScreen` and `WalletScreen` with an authenticated mock user whose ID ≠ HARDCODED_TEST_UUID; assert queries use the mock user's ID → will fail (uses hardcoded UUID)
9. **Cancel Trip Test (Fix 7)**: Tap "إلغاء الرحلة"; assert a DB update is called → will fail (empty closure)
10. **Profile Item Test (Fix 11)**: Tap an empty profile account item; assert a dialog appears → will fail (nothing happens)
11. **ID Upload Test (Fix 14)**: Call `_proceed()` with an image; assert Supabase Storage `uploadBinary` is invoked → will fail (only delays)

**Expected Counterexamples:**
- Navigation ends at the wrong screen or does not navigate at all
- Database queries reference HARDCODED_TEST_UUID instead of the mock auth user's ID
- Action handlers produce no side effects (no navigation, no DB call, no upload)

---

### Fix Checking

**Goal:** Verify that for all inputs where the bug condition holds, the fixed function produces the expected behavior.

**Pseudocode:**
```
FOR ALL X WHERE isBugCondition(X) DO
  result := fixedApp(X)
  ASSERT result.screenReached == expectedScreen(X)
    AND result.userIdUsed != HARDCODED_TEST_UUID
    AND result.columnWritten == 'user_role'   (when X.action == 'register')
    AND result.databaseOperation == EXECUTED  (when X has a DB action)
    AND result.uploadCalled == true           (when X has a Storage action)
END FOR
```

---

### Preservation Checking

**Goal:** Verify that for all inputs where the bug condition does NOT hold, the fixed app produces the same behavior as the original app.

**Pseudocode:**
```
FOR ALL X WHERE NOT isBugCondition(X) DO
  ASSERT fixedApp(X) == originalApp(X)
END FOR
```

**Testing Approach:** Property-based testing is recommended for preservation checking because:
- It generates many test cases automatically across the input domain
- It catches edge cases that manual unit tests might miss
- It provides strong guarantees that behavior is unchanged for all non-buggy inputs

**Test Plan:** Observe the correct behavior of existing working flows on the unfixed code, capture those behaviors as property assertions, then run the same properties against the fixed code.

**Test Cases:**
1. **Approved Driver Routing Preservation**: Approved drivers with a valid `driver_details` row continue to be routed to `/driver_dashboard` without seeing the onboarding screen
2. **Passenger Routing Preservation**: Authenticated passengers continue to be routed to `ClientDashboard`
3. **Admin Routing Preservation**: Admin users continue to land on `AdminDashboard` with all existing tiles
4. **Existing Chat Tab Preservation**: `ChatScreen` in the bottom navigation of dashboards continues to show the conversations inbox
5. **Existing Profile "طرق الدفع" Tile Preservation**: The tile continues to navigate to `WalletScreen` or `PaymentMethodsScreen` (not regress to empty handler)
6. **DriverOnboarding Post-Submit Preservation**: Successful onboarding still navigates to `/dashboard`
7. **Existing Admin Tiles Preservation**: "إدارة السائقين والمخالفات" tile continues to navigate to `DriverManagementScreen`
8. **Authenticated CreateTrip Preservation**: When `currentUser` is non-null, `CreateTripScreen` continues to use `currentUser.id` for trip creation

---

### Unit Tests

- Test that the registration upsert map builder produces `'user_role': role` and not `'role': role`
- Test `_navigateDriver` helper: null `driver_details` → navigates to `/driver_onboarding`; approved record → navigates to `/driver_dashboard`; network error → navigates to `/driver_dashboard` with warning
- Test `_cancelTrip()` in `ActiveTripPassengerScreen`: confirms dialog → calls supabase update → pops screen; dismiss → no DB call
- Test `MyTripsScreen` builds with a mocked auth user and passes the real ID (not the hardcoded UUID) to both query views
- Test `WalletScreen` initializes `_userId` from auth and not from the hardcoded constant
- Test `IdUploadScreen._proceed()` with a mock Supabase Storage client: assert `uploadBinary` is called with the correct bucket and path

### Property-Based Tests

- **UUID substitution property**: For any random authenticated userId ≠ HARDCODED_TEST_UUID, `MyTripsScreen` and `WalletScreen` always use the provided userId in all queries (never the hardcoded one)
- **Role column property**: For any random role string (driver, passenger, admin, empty, null), the registration upsert payload always contains key `'user_role'` and never contains key `'role'`
- **Preservation property**: For any random user profile where `userRole` is already set correctly and `driver_details.is_approved == true`, the routing decision always produces `/driver_dashboard` (not `/driver_onboarding`)
- **Cancel trip idempotency property**: For any valid `tripId` and `passengerId`, calling `_cancelTrip` twice produces the same final database state as calling it once (status remains `'cancelled'`)

### Integration Tests

- Full registration → login → driver dashboard flow: register as driver → verify `user_role` is written → login → onboarding check → (if no `driver_details`) land on `DriverOnboardingScreen`
- Full booking → active trip flow: search → select trip → book → success dialog → `ActiveTripPassengerScreen` opens with correct `tripId`
- Admin verification flow: admin login → `AdminDashboard` → tap "طلبات توثيق السائقين" → `DriverVerificationScreen` opens
- Driver create trip flow: driver login → `DriverDashboard` tab 0 → tap FAB → `CreateTripScreen` opens → submit trip → return to trips list
- Chat from booking: passenger on `RoutePreviewScreen` → tap "تواصل" → `ChatScreen` opens with driver's `recipientId` pre-set

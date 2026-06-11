# Implementation Plan

## Overview

This plan fixes 15 disconnection points in the Maak Flutter ride-sharing app. All fixes are surgical wiring changes — no new architecture. Tasks are ordered by dependency: the registration role column fix is the foundation for all routing; named routes must be registered before navigation can happen; onboarding enforcement depends on the routes being available; all other screen fixes can proceed in parallel once the routing foundation is stable.

## Task Dependency Graph

```json
{
  "waves": [
    { "wave": 1, "tasks": ["1", "2"], "description": "Write exploration and preservation tests on unfixed code" },
    { "wave": 2, "tasks": ["3"], "description": "Fix 1 — Role column (foundation for all routing)" },
    { "wave": 3, "tasks": ["4"], "description": "Fix 3 — Register named routes (prerequisite for onboarding enforcement and splash)" },
    { "wave": 4, "tasks": ["5", "6"], "description": "Fix 2 (onboarding enforcement) and Fix 4 (SplashScreen) — depend on routes being registered" },
    { "wave": 5, "tasks": ["7", "8", "9", "10", "11", "12", "13", "14", "15", "16", "17"], "description": "Fixes 5–15 — independent screen/data fixes" },
    { "wave": 6, "tasks": ["18", "19"], "description": "Verify exploration and preservation tests pass after all fixes" },
    { "wave": 7, "tasks": ["20"], "description": "Checkpoint — all tests pass" }
  ]
}
```

---

## Tasks

- [x] 1. Write bug condition exploration test
  - **Property 1: Bug Condition** - Disconnected Features Across 15 Points
  - **CRITICAL**: This test MUST FAIL on unfixed code — failure confirms the bugs exist
  - **DO NOT attempt to fix the test or the code when it fails**
  - **NOTE**: This test encodes the expected behavior — it will validate each fix when it passes after implementation
  - **GOAL**: Surface counterexamples that demonstrate each disconnection defect on the unfixed code
  - **Scoped PBT Approach**: Scope each check to the concrete failing case to ensure reproducibility:
    - Fix 1 — Role column: assert registration upsert payload contains key `'user_role'`, NOT `'role'`; run against unfixed `_register()` — will fail (finds `'role'`)
    - Fix 2 — Onboarding bypass: mock `driver_details` returning null; simulate driver login; assert navigation target is `DriverOnboardingScreen` — will fail (navigates to `DriverDashboard`)
    - Fix 3 — Missing OTP route: assert `MaterialApp.routes` contains key `'/otp'` — will fail (route not registered)
    - Fix 4 — Splash route: pump `MaterialApp`; assert the first widget rendered is `SplashScreen` — will fail (shows `_AuthGate` via the Column)
    - Fix 5 — Create trip FAB: pump `DriverDashboard` at tab 0; assert a `FloatingActionButton` is present — will fail (no FAB)
    - Fix 6 — Post-booking navigation: simulate successful booking in `RoutePreviewScreen._bookTrip()`; assert `ActiveTripPassengerScreen` is pushed — will fail (`Navigator.pop` is called instead)
    - Fix 7 — Cancel trip handler: tap "إلغاء الرحلة" in `ActiveTripPassengerScreen`; assert a Supabase update is called — will fail (empty closure `() {}`)
    - Fix 8 — Chat button: tap "تواصل" in `RoutePreviewScreen`; assert `ChatDetailScreen` is pushed — will fail (SnackBar shown instead)
    - Fix 9 — MyTripsScreen UUID: load `MyTripsScreen` with an authenticated mock user whose ID ≠ `HARDCODED_TEST_UUID`; assert both driver trips and passenger bookings queries use the mock user's ID — will fail (uses hardcoded UUID)
    - Fix 10 — WalletScreen UUID: load `WalletScreen` with an authenticated mock user; assert `_userId` equals the mock user's ID — will fail (uses hardcoded UUID)
    - Fix 10 (image) — Receipt upload: call `_showTopupDialog()` and select an image; assert `ImageService.uploadImage` is invoked — will fail (image is only stored locally, never uploaded)
    - Fix 11 — Profile items: tap any empty-handler account item in `ProfileScreen`; assert a dialog appears — will fail (nothing happens)
    - Fix 12 — Admin verification tile: pump `AdminDashboard`; assert a tile navigating to `DriverVerificationScreen` exists — will fail (tile is absent)
    - Fix 14 — ID upload: call `IdUploadScreen._proceed()` with an image; assert Supabase Storage `uploadBinary` is invoked — will fail (only a `Future.delayed` simulation runs)
    - Fix 15a — Dead entry point: assert `lib/main_reference.dart` does NOT exist — will fail (file exists)
    - Fix 15b — Dead screen: assert `lib/screens/trips/trips_screen.dart` has zero references across the codebase — will fail (file exists and is unreferenced)
  - Run tests on UNFIXED code
  - **EXPECTED OUTCOME**: All assertions FAIL (proves each disconnection defect exists)
  - Document counterexamples found (e.g., "MyTripsScreen uses hardcoded UUID '9f583f76-...' instead of mock user ID 'test-user-123'"; "DriverDashboard tab 0 has no FloatingActionButton")
  - Mark task complete when tests are written, run, and each failure is documented
  - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 1.10, 1.11, 1.12, 1.13, 1.14, 1.15, 1.16_

- [x] 2. Write preservation property tests (BEFORE implementing fix)
  - **Property 2: Preservation** - Existing Working Flows Are Unaffected
  - **IMPORTANT**: Follow observation-first methodology — observe actual behavior of the UNFIXED code for non-buggy inputs, then write tests that assert those observed outputs
  - Observe: approved driver with valid `driver_details` (is_approved=true) → routed to `/driver_dashboard`, NOT `/driver_onboarding`
  - Observe: authenticated passenger → routed to `ClientDashboard`
  - Observe: admin user → routed to `AdminDashboard` with "إدارة السائقين والمخالفات" tile present
  - Observe: `ChatScreen` (conversations inbox) appears in the bottom navigation tab of both `ClientDashboard` and `DriverDashboard`
  - Observe: `ProfileScreen` "طرق الدفع" tile navigates to `WalletScreen`
  - Observe: `DriverOnboardingScreen._submit()` success → `Navigator.pushReplacementNamed(context, '/dashboard')` is called
  - Observe: `CreateTripScreen` with authenticated user → uses `currentUser.id` (not hardcoded UUID) for trip creation
  - Observe: `DriverManagementScreen` finance icon → navigates to `DriverFinanceScreen` per driver
  - Write property-based tests:
    - For any random role string (driver/passenger/admin/empty/null), registration upsert always writes key `'user_role'` and NEVER writes only `'role'`
    - For any random userId ≠ HARDCODED_TEST_UUID passed to `MyTripsScreen`/`WalletScreen`, the real userId is always used in all queries (never the hardcoded UUID)
    - For any approved driver profile (is_approved=true, driver_details exists), routing always produces `/driver_dashboard` (never `/driver_onboarding`)
    - For any valid tripId + passengerId, calling cancel twice produces the same final database state as calling it once — status remains `'cancelled'` (idempotency property)
  - Run tests on UNFIXED code
  - **EXPECTED OUTCOME**: All preservation tests PASS (confirms baseline behavior to protect)
  - Mark task complete when tests are written, run, and passing on unfixed code
  - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.8, 3.9, 3.10_

- [x] 3. Fix 1 — Registration role column (foundation for all routing)

  - [x] 3.1 Update registration upsert payload key from 'role' to 'user_role'
    - File: `lib/screens/registration_screen.dart`, function `_register()`
    - Locate the `profiles` upsert payload (around line 67)
    - Change `'role': _role` to `'user_role': _role`
    - No other changes needed — the `user_role` column already exists in the Supabase schema; `ProfileModel` already reads from it via the `userRole` field
    - Verify that no other upsert in the registration flow still writes to the `'role'` key
    - _Bug_Condition: isBugCondition(X) where X.action == 'register' AND X.upsertPayload.containsKey('role') AND NOT X.upsertPayload.containsKey('user_role')_
    - _Expected_Behavior: Registration upsert payload contains key 'user_role' so _AuthGate reads the correct column and routes drivers to DriverDashboard (or DriverOnboardingScreen via Fix 2)_
    - _Preservation: Existing sessions with a correct user_role value are unaffected; no DB schema change is needed_
    - _Requirements: 2.1, Req-1 AC 1, AC 2, AC 3, AC 4, AC 5_

- [x] 4. Fix 3 — Register missing named routes in main.dart

  - [x] 4.1 Add /otp and /driver_onboarding to the MaterialApp routes map
    - File: `lib/main.dart`
    - In the `routes:` map of `MaterialApp`, add:
      - `'/otp': (_) => const OtpScreen()`
      - `'/driver_onboarding': (_) => const DriverOnboardingScreen()`
    - Add necessary import statements for both screens at the top of `main.dart`
    - Verify that no existing named route entries are removed or altered
    - _Bug_Condition: isBugCondition(X) where X.action == 'appLaunch' AND ('/otp' OR '/driver_onboarding') are absent from routes_
    - _Expected_Behavior: Navigator.pushNamed(context, '/otp') and Navigator.pushNamed(context, '/driver_onboarding') resolve to their respective screens without a RouteSettings error_
    - _Preservation: All existing named routes in the map remain unchanged_
    - _Requirements: 2.4_

- [ ] 5. Fix 2 — Driver onboarding enforcement in _AuthGate and LoginScreen

  - [x] 5.1 Create shared _navigateDriver helper
    - File: `lib/main.dart` (or extract to `lib/utils/driver_routing.dart` if scoping requires it to be shared with `LoginScreen`)
    - Implement `Future<void> _navigateDriver(BuildContext context, String userId)`:
      1. Query `driver_details` WHERE `user_id = userId` using `maybeSingle()`
      2. IF result is null OR `result['is_approved'] == false` → `Navigator.pushReplacementNamed(context, '/driver_onboarding')`
      3. ELSE → `Navigator.pushReplacementNamed(context, '/driver_dashboard')`
      4. Wrap the query in a try/catch with a 10-second timeout
      5. On network error or timeout → navigate to `/driver_dashboard` and show a non-blocking warning SnackBar ("تعذر التحقق من حالة التوثيق")
    - _Requirements: Req-2 AC 1, AC 2, AC 3, AC 4_

  - [-] 5.2 Replace direct /driver_dashboard push in _AuthGate with _navigateDriver call
    - File: `lib/main.dart`, widget `_AuthGate`
    - Locate the branch where `userRole == 'driver'` and replace the `Navigator.pushReplacementNamed(context, '/driver_dashboard')` call with `await _navigateDriver(context, userId)`
    - Ensure the widget rebuild does not cause duplicate navigation calls
    - _Bug_Condition: isBugCondition(X) where X.userRole == 'driver' AND X.action IN ['sessionRestore', 'register'] AND X.driverDetailsRecord == null AND X.navigatedTo == '/driver_dashboard'_
    - _Expected_Behavior: Driver without an approved driver_details record is routed to DriverOnboardingScreen; approved driver goes directly to DriverDashboard_
    - _Preservation: 3.1 — approved drivers with an existing driver_details record continue to go directly to DriverDashboard without any onboarding screen_
    - _Requirements: 2.2, Req-2 AC 1, AC 2, AC 3_

  - [ ] 5.3 Replace direct /driver_dashboard push in LoginScreen with _navigateDriver call
    - File: `lib/screens/login_screen.dart`, function `_signIn()`
    - Replace the `Navigator.pushReplacementNamed(context, '/driver_dashboard')` with a call to `_navigateDriver(context, userId)`
    - Import or make the helper accessible from `LoginScreen` (e.g., top-level function in `driver_routing.dart` or pass via import)
    - _Bug_Condition: isBugCondition(X) where X.userRole == 'driver' AND X.action == 'login' AND X.driverDetailsRecord == null AND X.navigatedTo == '/driver_dashboard'_
    - _Expected_Behavior: Same routing logic as _AuthGate — unverified driver goes to DriverOnboardingScreen; approved driver goes to DriverDashboard_
    - _Requirements: 2.2, Req-2 AC 1, AC 2_

- [ ] 6. Fix 4 — Wire SplashScreen as initial route in main.dart

  - [x] 6.1 Set SplashScreen as the home route in MaterialApp
    - File: `lib/main.dart`
    - Change `home:` from the `Column(children: [ConnectivityBanner(), _AuthGate()])` widget to `home: const SplashScreen()`
    - Ensure `ConnectivityBanner` is still rendered — either wrap it inside `SplashScreen` or have `SplashScreen` push a route that includes `ConnectivityBanner` as an overlay
    - _Bug_Condition: isBugCondition(X) where X.action == 'appLaunch' AND X.initialRoute != 'SplashScreen'_
    - _Expected_Behavior: First widget rendered on app launch is SplashScreen_
    - _Preservation: After the splash animation completes, _AuthGate routing behavior (passenger → ClientDashboard; driver → onboarding or dashboard; admin → AdminDashboard) is identical to before_
    - _Requirements: 2.3_

  - [ ] 6.2 Update SplashScreen to navigate to _AuthGate after animation
    - File: `lib/screens/splash_screen.dart`
    - After the splash animation completes, navigate with:
      `Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => Column(children: [ConnectivityBanner(), const _AuthGate()])))`
      (or use a named route if `_AuthGate` is registered in the routes map)
    - Ensure the navigation happens exactly once (guard with a `mounted` check before calling)
    - _Requirements: 2.3_

- [ ] 7. Fix 5 — Add Create Trip FAB to DriverDashboard + remove hardcoded UUID from CreateTripScreen

  - [ ] 7.1 Add FloatingActionButton to DriverDashboard Scaffold on tab 0
    - File: `lib/screens/dashboards/driver_dashboard.dart`
    - Add `floatingActionButton:` to the `Scaffold`:
      ```dart
      floatingActionButton: _tab == 0
          ? FloatingActionButton(
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const CreateTripScreen())),
              child: const Icon(Icons.add_rounded),
            )
          : null,
      ```
    - FAB is only visible when `_tab == 0` (the "رحلاتك" trips tab); it is hidden on all other tabs
    - _Bug_Condition: isBugCondition(X) where X.screen == 'DriverDashboard' AND X.tab == 0 AND NOT exists(FAB in scaffold)_
    - _Expected_Behavior: A FloatingActionButton is present on tab 0; tapping it navigates to CreateTripScreen_
    - _Preservation: Other dashboard tabs are unaffected; the existing trips list display and tab switching behavior are unchanged_
    - _Requirements: 2.7, Req-3 AC 1, AC 2_

  - [ ] 7.2 Remove _testUserId constant from CreateTripScreen and require authenticated user
    - File: `lib/screens/trips/create_trip_screen.dart`
    - Remove the `final String _testUserId = '9f583f76-963d-425b-8f35-a13123896561'` declaration
    - Update trip submission logic: if `Supabase.instance.client.auth.currentUser == null` at the point of submission, show an error SnackBar ("يجب تسجيل الدخول أولاً") and return without submitting
    - Use `currentUser?.id` with NO fallback to any hardcoded UUID — if currentUser is null, the guard above prevents reaching this line
    - _Bug_Condition: isBugCondition(X) where X.screen == 'CreateTripScreen' AND X.userIdUsed == HARDCODED_TEST_UUID_
    - _Expected_Behavior: Trip is saved with the real authenticated driver's ID; unauthenticated state shows an error message and does not submit_
    - _Preservation: 3.10 — when currentUser is non-null, trip creation continues to use currentUser.id exactly as before; only the fallback constant is removed_
    - _Requirements: 2.11, Req-3 AC 4, AC 5_

- [ ] 8. Fix 9 / Fix 10 (UUID) — MyTripsScreen and WalletScreen hardcoded UUID → real auth ID

  - [ ] 8.1 Replace hardcoded UUID in MyTripsScreen with real auth user ID
    - File: `lib/screens/trips/my_trips_screen.dart`
    - Remove `final String _testUserId = '9f583f76-963d-425b-8f35-a13123896561'` (or equivalent hardcoded constant declaration)
    - Replace all usages of the hardcoded UUID in both `_DriverTripsView` and `_PassengerBookingsView` queries with `Supabase.instance.client.auth.currentUser?.id ?? ''`
    - If `currentUser` is null, the empty string fallback will return no results (acceptable — the user should be authenticated to reach this screen)
    - _Bug_Condition: isBugCondition(X) where X.screen == 'MyTripsScreen' AND X.userIdUsed == HARDCODED_TEST_UUID_
    - _Expected_Behavior: Both driver trips and passenger bookings queries use the real authenticated user's ID so each user sees their own data_
    - _Preservation: Screen layout, query structure, and filtering logic remain the same; only the user ID value changes_
    - _Requirements: 2.9_

  - [ ] 8.2 Replace hardcoded UUID in WalletScreen with real auth user ID
    - File: `lib/screens/profile/wallet_screen.dart`
    - Replace the `_userId` field initialization (currently `'9f583f76-963d-425b-8f35-a13123896561'`) with `Supabase.instance.client.auth.currentUser?.id ?? ''`
    - All transaction queries, balance calculations, and new transaction creation will then use the correct authenticated user's ID
    - _Bug_Condition: isBugCondition(X) where X.screen == 'WalletScreen' AND X.userIdUsed == HARDCODED_TEST_UUID_
    - _Expected_Behavior: Wallet data (transactions, topup history, balance) all belong to the currently authenticated user_
    - _Preservation: Wallet UI, transaction model structure, and all query patterns remain unchanged_
    - _Requirements: 2.10_

- [ ] 9. Fix 10 (image) — Wire topup receipt image upload in WalletScreen

  - [ ] 9.1 Upload receipt image to Supabase Storage in _showTopupDialog
    - File: `lib/screens/profile/wallet_screen.dart`, function `_showTopupDialog()`
    - After the user picks an image into the local `File?` variable, add:
      1. Call `await ImageService.uploadImage(file: image!, type: UploadType.public, folder: 'topup_receipts')`
      2. Await the returned `imageUrl` string
      3. Include `imageUrl` in the `TransactionModel` that is saved to the database
      4. If the upload throws, show a SnackBar with the error message and do NOT save the transaction record
    - _Bug_Condition: isBugCondition(X) where X.screen == 'WalletScreen' AND X.action == 'topupReceiptSelected' AND X.imageUploadedToStorage == false_
    - _Expected_Behavior: Receipt image is uploaded to Supabase Storage via ImageService; the returned URL is persisted as part of the transaction record_
    - _Preservation: Topup dialog UX, text inputs, and the non-image topup flow are completely unchanged_
    - _Requirements: 2.14_

- [ ] 10. Fix 6 — Post-booking navigation → ActiveTripPassengerScreen

  - [ ] 10.1 Navigate to ActiveTripPassengerScreen after booking success dialog is dismissed
    - File: `lib/screens/map/route_preview_screen.dart`, function `_bookTrip()`
    - After the success dialog is dismissed by the user, replace the existing `Navigator.pop(context)` with:
      ```dart
      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => ActiveTripPassengerScreen(tripId: widget.trip.id),
        ));
      }
      ```
    - Ensure `tripId` is the ID of the newly saved booking/trip (use the ID returned from the database insert if available, otherwise use `widget.trip.id`)
    - _Bug_Condition: isBugCondition(X) where X.action == 'bookingSuccess' AND X.screen == 'RoutePreviewScreen' AND X.navigatedTo != 'ActiveTripPassengerScreen'_
    - _Expected_Behavior: After the success dialog is dismissed, the passenger is taken to ActiveTripPassengerScreen which displays the real-time driver location for their trip_
    - _Preservation: Req-4 AC 4 — when the booking save fails (network error, validation), an error message is shown and no navigation occurs; the booking flow up to the success dialog is unchanged_
    - _Requirements: 2.5, Req-4 AC 1, AC 2_

- [ ] 11. Fix 7 — Implement Cancel Trip logic in ActiveTripPassengerScreen

  - [ ] 11.1 Implement _cancelTrip() and wire it to the cancel button
    - File: `lib/screens/trips/active_trip_passenger_screen.dart`
    - Implement `Future<void> _cancelTrip()`:
      1. Show a confirmation `AlertDialog` with title "إلغاء الرحلة" and message "هل تريد إلغاء الرحلة؟"
      2. On confirm: call Supabase to update the `bookings` row WHERE `trip_id = widget.tripId` AND `passenger_id = currentUser.id` SET `status = 'cancelled'`
      3. On update success: call `Navigator.pop(context)` to exit the active trip screen
      4. On update error: show a SnackBar with the error message; do not navigate
      5. On dialog dismiss (tap outside or press Cancel): do nothing — no DB call is made
    - Replace `onPressed: () {}` on the cancel button with `onPressed: _cancelTrip`
    - _Bug_Condition: isBugCondition(X) where X.screen == 'ActiveTripPassengerScreen' AND X.action == 'cancelTripTapped' AND X.handler == EMPTY_CLOSURE_
    - _Expected_Behavior: Cancel button triggers confirmation dialog → on confirm, bookings row is updated to status='cancelled' and the screen is popped_
    - _Preservation: Idempotency — calling cancel twice on the same booking results in the same final state (status = 'cancelled'); the screen does not crash on a double-cancel_
    - _Requirements: 2.12_

- [ ] 12. Fix 8 — Wire Chat button in RoutePreviewScreen → ChatDetailScreen

  - [ ] 12.1 Replace SnackBar placeholder with ChatDetailScreen navigation
    - File: `lib/screens/map/route_preview_screen.dart`
    - Locate the "تواصل" button `onPressed` handler (currently shows a SnackBar with "قريباً")
    - Replace the `ScaffoldMessenger.showSnackBar(...)` call with:
      ```dart
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => ChatDetailScreen(
          recipientId: widget.trip.driverId,
          recipientName: _driverProfile?.fullName ?? 'الكابتن',
        ),
      ));
      ```
    - Add the necessary import for `ChatDetailScreen` at the top of the file
    - _Bug_Condition: isBugCondition(X) where X.screen == 'RoutePreviewScreen' AND X.action == 'chatButtonTapped' AND X.navigatedTo == null_
    - _Expected_Behavior: Chat button navigates to ChatDetailScreen with the driver's userId as recipientId and the driver's name as recipientName_
    - _Preservation: 3.7 — the ChatScreen conversations inbox in the bottom navigation bar of both dashboards continues to work exactly as before; this fix only adds a new entry point from RoutePreviewScreen_
    - _Requirements: 2.6_

  - [ ] 12.2 Add recipientId / recipientName parameters to ChatDetailScreen if not already present
    - File: wherever `ChatDetailScreen` is defined
    - Add optional named parameters `recipientId` (String?) and `recipientName` (String?) to the `ChatDetailScreen` constructor
    - IF `recipientId` is provided on construction, open the chat conversation directly with that user (bypassing the inbox list)
    - IF no `recipientId` is provided (existing usage from dashboard bottom nav), continue to show the general conversations inbox as before — this is the additive-only, zero-regression change
    - _Requirements: 2.6_

- [ ] 13. Fix 11 — Wire ProfileScreen Account Tab items (coming soon dialog + real routes)

  - [ ] 13.1 Add _showComingSoon helper and wire empty onTap handlers
    - File: `lib/screens/profile/profile_screen.dart`
    - Add `void _showComingSoon(BuildContext context)` helper:
      ```dart
      void _showComingSoon(BuildContext context) {
        showDialog(context: context, builder: (_) => AlertDialog(
          title: const Text('قريباً'),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسناً'))],
        ));
      }
      ```
    - Wire all currently-empty `onTap: () {}` handlers to `() => _showComingSoon(context)`:
      "التقييمات", "الركاب المحفوظين", "تفضيلات التواصل", "كلمة المرور", "العنوان البريدي",
      "طرق السحب (للسواق)", "التحويلات", "المساعدة", "الشروط والأحكام", "حماية البيانات"
    - Wire "طرق الدفع" to navigate to `PaymentMethodsScreen` (if implemented), otherwise keep `WalletScreen`
    - Wire "المدفوعات والمستردات" to navigate to `WalletScreen`
    - Wire "طرق السحب" to navigate to `WalletScreen`
    - _Bug_Condition: isBugCondition(X) where X.screen == 'ProfileScreen' AND X.action == 'accountItemTapped' AND X.handler == EMPTY_CLOSURE_
    - _Expected_Behavior: Tapping any account item either navigates to a real screen or shows the "قريباً" dialog; no tap is silently ignored_
    - _Preservation: 3.6 — "طرق الدفع" continues to navigate to WalletScreen or PaymentMethodsScreen (does NOT regress to an empty handler)_
    - _Requirements: 2.13_

- [ ] 14. Fix 12 — Add DriverVerificationScreen tile to AdminDashboard

  - [ ] 14.1 Add driver verification settings tile to AdminDashboard
    - File: `lib/screens/dashboards/admin_dashboard.dart`
    - Add a new `_SettingsTile` (or equivalent tile widget used in the dashboard) alongside the existing "إدارة السائقين والمخالفات" tile:
      ```dart
      _SettingsTile(
        icon: Icons.verified_user_rounded,
        title: 'طلبات توثيق السائقين',
        onTap: () => Navigator.push(context, MaterialPageRoute(
            builder: (_) => const DriverVerificationScreen())),
      ),
      ```
    - Add the necessary import for `DriverVerificationScreen` at the top of the file
    - _Bug_Condition: isBugCondition(X) where X.screen == 'AdminDashboard' AND NOT exists(tile navigatesTo 'DriverVerificationScreen')_
    - _Expected_Behavior: Admin can tap the "طلبات توثيق السائقين" tile to navigate to DriverVerificationScreen and approve or reject pending driver verification requests_
    - _Preservation: 3.9 — the existing "إدارة السائقين والمخالفات" tile navigating to DriverManagementScreen remains present and intact alongside the new tile_
    - _Requirements: 2.8_

- [ ] 15. Fix 13 — Add per-driver DriverFinanceScreen navigation in DriverManagementScreen

  - [ ] 15.1 Add finance icon button to each driver row in DriverManagementScreen
    - File: `lib/screens/dashboards/admin/driver_management_screen.dart`
    - In the driver list item widget, add an `IconButton` with `Icons.account_balance_rounded` (or equivalent finance icon):
      ```dart
      IconButton(
        icon: const Icon(Icons.account_balance_rounded),
        onPressed: () => Navigator.push(context, MaterialPageRoute(
          builder: (_) => DriverFinanceScreen(
            driverId: driver['id'],
            driverName: driver['full_name'],
          ),
        )),
      )
      ```
    - Add the necessary import for `DriverFinanceScreen` at the top of the file
    - If the `DriverFinanceScreen` navigation already exists in the file, verify it passes both `driverId` and `driverName` correctly and that the icon is visible in the list row
    - _Preservation: 3.5 — if this navigation already exists and is functional, this task is a verification; the fix only applies if the button is missing or broken_
    - _Requirements: 3.5_

- [ ] 16. Fix 14 — Implement real Supabase Storage upload in IdUploadScreen

  - [ ] 16.1 Replace simulated upload delay with real Supabase Storage upload in _proceed()
    - File: `lib/screens/liveness/id_upload_screen.dart`, function `_proceed()`
    - Remove the `Future.delayed(Duration(...))` simulation
    - Implement the real upload:
      ```
      bytes ← await _idImage!.readAsBytes()
      userId ← Supabase.instance.client.auth.currentUser?.id ?? 'unknown'
      await Supabase.instance.client.storage
          .from('verification_docs')
          .uploadBinary('ids/$userId.jpg', bytes,
              fileOptions: const FileOptions(upsert: true))
      ```
    - On success: navigate to `LivenessCheckScreen`
    - On error: show a SnackBar with the error message and do NOT navigate away from `IdUploadScreen`
    - Show a loading indicator (or disable the proceed button) during the upload to prevent double submission
    - _Bug_Condition: isBugCondition(X) where X.screen == 'IdUploadScreen' AND X.action == '_proceed' AND X.uploadedToStorage == false_
    - _Expected_Behavior: ID image bytes are uploaded to Supabase Storage bucket 'verification_docs' at path 'ids/{userId}.jpg' with upsert enabled; navigation to LivenessCheckScreen occurs only after a successful upload_
    - _Preservation: Navigation to LivenessCheckScreen on success is unchanged; the rest of the liveness check flow is unaffected_
    - _Requirements: 2.14_

- [ ] 17. Fix 15 — Remove dead code files

  - [ ] 17.1 Delete lib/main_reference.dart
    - Search the codebase for any import or reference to `main_reference.dart` (there should be none)
    - If confirmed no references exist, delete `lib/main_reference.dart`
    - If any reference is found, remove the reference first, then delete the file
    - _Bug_Condition: isBugCondition(X) where X.file == 'lib/main_reference.dart' AND exists(file)_
    - _Expected_Behavior: Only one authoritative entry point (`lib/main.dart`) exists in the project; no ambiguity about which main() is used_
    - _Requirements: 2.15_

  - [ ] 17.2 Delete lib/screens/trips/trips_screen.dart after confirming no references
    - Search the codebase for any import or reference to `trips_screen.dart`
    - If confirmed unreferenced, delete `lib/screens/trips/trips_screen.dart`
    - If any reference is found, replace it with the canonical `RideSearchScreen` first, then delete `trips_screen.dart`
    - _Bug_Condition: isBugCondition(X) where X.file == 'lib/screens/trips/trips_screen.dart' AND NOT referencedAnywhere(file)_
    - _Expected_Behavior: Single authoritative trip search UI (`RideSearchScreen`) with no unreferenced dead alternative_
    - _Requirements: 2.16_

  - [ ] 17.3 Evaluate and remove other candidate dead files
    - Search for any import or reference to each of:
      - `lib/screens/profile_dashboard_screen.dart`
      - `lib/screens/home_map_screen.dart`
      - `lib/screens/map_screen.dart`
    - For each file: if zero references are found across the entire codebase → delete the file
    - If any references are found → document the file as in-use and skip deletion; note findings for the next cleanup cycle
    - _Requirements: 2.15, 2.16_

- [ ] 18. Verify bug condition exploration test now passes
  - **Property 1: Expected Behavior** - Disconnected Features Reachable and Functional
  - **IMPORTANT**: Re-run the SAME tests from task 1 — do NOT write new tests
  - The tests from task 1 encode the expected behavior for all 15 disconnection points
  - When each assertion passes it confirms the corresponding fix is correctly applied
  - Re-run the full exploration test suite from task 1
  - **EXPECTED OUTCOME**: All assertions PASS — each of the 15 bug conditions is resolved
  - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5, 2.6, 2.7, 2.8, 2.9, 2.10, 2.11, 2.12, 2.13, 2.14, 2.15, 2.16_

- [ ] 19. Verify preservation tests still pass
  - **Property 2: Preservation** - Existing Working Flows Are Unaffected
  - **IMPORTANT**: Re-run the SAME tests from task 2 — do NOT write new tests
  - Run all preservation property tests from task 2
  - **EXPECTED OUTCOME**: All preservation tests PASS — no regressions in existing flows
  - Confirm each of the following still works exactly as before:
    - Approved driver routing → still goes to DriverDashboard (not DriverOnboardingScreen)
    - Passenger routing → still goes to ClientDashboard
    - Admin routing → still goes to AdminDashboard with all pre-existing tiles intact
    - ChatScreen conversations inbox in dashboard bottom nav → still present on both dashboards
    - ProfileScreen "طرق الدفع" tile → still navigates to WalletScreen or PaymentMethodsScreen
    - DriverOnboardingScreen post-submit → still navigates via pushReplacementNamed('/dashboard')
    - DriverManagementScreen finance icon → still navigates to DriverFinanceScreen per driver
    - CreateTripScreen with authenticated user → still uses currentUser.id for trip creation
  - _Requirements: 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 3.8, 3.9, 3.10_

- [ ] 20. Checkpoint — Ensure all tests pass
  - Run the full test suite (unit tests, widget tests, property-based tests)
  - Verify:
    - All bug condition exploration tests from task 1 now pass (all 15 fixes confirmed)
    - All preservation tests from task 2 continue to pass (no regressions)
    - No new test failures introduced by any of the fixes
  - If any test fails, investigate and resolve before marking this task complete
  - Ensure all tests pass; ask the user if questions arise

---

## Notes

- **Fix ordering rationale**: Fix 1 (role column) must come first because all driver routing depends on `user_role` being written correctly at registration. Fix 3 (register named routes) must happen before Fix 2 (onboarding enforcement) since `_navigateDriver` pushes `/driver_onboarding`. Fix 4 (SplashScreen) also requires routes to be registered before it transitions to `_AuthGate`. Fixes 5–15 are largely independent and can be applied in any order within wave 5.
- **No new architecture**: Every fix reuses existing screens, providers, and services. The `user_role` column, `DriverOnboardingScreen`, `ActiveTripPassengerScreen`, `ChatDetailScreen`, and `DriverVerificationScreen` are all already fully implemented — only the wiring layer is missing.
- **HARDCODED_TEST_UUID**: `'9f583f76-963d-425b-8f35-a13123896561'` — appears in `MyTripsScreen`, `WalletScreen`, and `CreateTripScreen`; must be replaced with `Supabase.instance.client.auth.currentUser?.id` in all three screens.
- **ChatDetailScreen vs ChatScreen**: The bugfix requirements (2.6) and the RoutePreviewScreen fix reference `ChatDetailScreen` (the direct conversation view). The `ChatScreen` (conversations inbox) remains in the dashboard bottom nav tabs untouched — these are two distinct widgets.
- **Fix 13 (DriverManagementScreen)**: Task 15 is written as an implementation task. If the `DriverFinanceScreen` navigation already exists in the file (per preservation requirement 3.5), the task becomes a verification; otherwise, the `IconButton` must be added.
- **Property-based tests**: Tasks 1 and 2 are the PBT tasks. The exploration test (task 1) MUST FAIL on unfixed code — this failure is the proof of each bug. The preservation test (task 2) MUST PASS on unfixed code — this establishes the behavioral baseline. After all 15 fixes are applied (wave 5), both should PASS in tasks 18 and 19.
- **Fix 14 scope**: The `2.14` requirement covers the WalletScreen receipt upload fix. `IdUploadScreen._proceed()` (task 16) applies the same Supabase Storage pattern to the ID verification flow; it is covered by the same storage upload principle even though clause 2.14 specifically describes the wallet receipt case.

# Bugfix Requirements Document

## Introduction

The Maak (ماشي/معاك) Flutter ride-sharing app has numerous fully-implemented screens, services, and features that are either completely unreachable from the navigation flow, contain hardcoded test data instead of real user IDs, or have empty/stubbed action handlers that silently do nothing when tapped. This is a systematic disconnection bug across the entire application: code exists and works in isolation, but the wiring that connects screens together and feeds them real data is missing. The impact is severe — drivers cannot create trips, passengers cannot track their active rides, chat is inaccessible from the booking flow, onboarding is bypassed entirely, admin verification tools are hidden, and the role field written during registration is read under a different key causing all role-based routing to silently fall back to the passenger role.

## Bug Analysis

### Current Behavior (Defect)

**Navigation / Routing defects:**

1.1 WHEN a new user registers with role 'driver' and is sent back to `_AuthGate`, THEN the system reads `profile?.userRole` (mapped to column `user_role`) but registration wrote `'role': _role` (column `role`), so `userRole` is null and the driver is routed to `ClientDashboard` instead of `DriverDashboard`

1.2 WHEN a driver logs in and `_AuthGate` routes them to `/driver_dashboard`, THEN the system navigates directly to `DriverDashboard` without checking whether a `driver_details` record exists, bypassing the `DriverOnboardingScreen` entirely for drivers who have not yet submitted their vehicle documents

1.3 WHEN the app launches, THEN the system skips `SplashScreen` and goes directly to `_AuthGate`, making the splash screen completely unreachable

1.4 WHEN `OtpScreen` is the intended next step after phone-based login, THEN the system never navigates to it because `LoginScreen._signIn()` calls `signInWithPassword()` directly without navigating to `/otp`, and `/otp` is not registered in the named routes in `main.dart`

1.5 WHEN a passenger completes booking a trip in `RoutePreviewScreen._bookTrip()`, THEN the system shows a success dialog and then calls `Navigator.pop(context)` returning to the search screen, so the fully-implemented `ActiveTripPassengerScreen` is never shown to the passenger

1.6 WHEN a passenger taps the "تواصل" (Chat) button in `RoutePreviewScreen`, THEN the system shows a `SnackBar` with "قريباً: فتح محادثة مع الكابتن" instead of navigating to `ChatDetailScreen` with the driver's user ID

1.7 WHEN a driver views their "رحلاتك" tab (showing `MyTripsScreen(isDriver: true)`) in `DriverDashboard`, THEN there is no FAB or button to create a new trip, making `CreateTripScreen` completely unreachable from the driver UI

1.8 WHEN an admin opens `AdminDashboard`, THEN there is no tile or navigation entry for `DriverVerificationScreen`, making it impossible to approve or reject pending driver verification requests from the admin panel

**Hardcoded test UUID defects:**

1.9 WHEN `MyTripsScreen` renders driver trips or passenger bookings, THEN the system uses the hardcoded UUID `'9f583f76-963d-425b-8f35-a13123896561'` for both `driverId` and `passengerId` queries instead of the currently authenticated user's ID, so all users see the same test user's trips/bookings

1.10 WHEN `WalletScreen` loads transactions and creates a topup transaction, THEN the system uses the hardcoded UUID `'9f583f76-963d-425b-8f35-a13123896561'` as `_userId` instead of the authenticated user's ID, so wallet data belongs to the wrong user

1.11 WHEN `CreateTripScreen` submits a new trip, THEN the system has a `final String _testUserId = '9f583f76-963d-425b-8f35-a13123896561'` const declaration that is misleadingly present even though it falls back to `currentUser?.id ?? _testUserId`, creating a risk that unauthenticated calls still use the test UUID as fallback

**Empty / stubbed action defects:**

1.12 WHEN a passenger taps "إلغاء الرحلة" (Cancel Trip) in `ActiveTripPassengerScreen`, THEN the `onPressed` callback is `() {}` — an empty closure — so no cancellation request is sent to the database and the screen does not close

1.13 WHEN a user taps any of the following items in `ProfileScreen`'s Account tab, THEN the `onTap` handler is `() {}` — empty — so nothing happens: "التقييمات", "الركاب المحفوظين", "تفضيلات التواصل", "كلمة المرور", "العنوان البريدي", "طرق السحب (للسواق)", "التحويلات", "المدفوعات والمستردات", "المساعدة", "الشروط والأحكام", "حماية البيانات"

1.14 WHEN a user uploads a topup receipt image in `WalletScreen._showTopupDialog()`, THEN the system picks the image and stores it locally in a `File?` variable but the image URL is never uploaded to Supabase Storage and never included in the `TransactionModel` saved to the database

**Duplicate / dead code defects:**

1.15 WHEN the project is compiled, THEN `lib/main_reference.dart` exists as a complete alternative `main()` entry point that is never used but could cause confusion about which entry point is authoritative

1.16 WHEN `ClientDashboard` needs a trips search UI, THEN `lib/screens/trips/trips_screen.dart` exists as a complete but never-referenced alternative to the actively used `RideSearchScreen`, creating dead code

### Expected Behavior (Correct)

**Navigation / Routing fixes:**

2.1 WHEN a new user registers, THEN the system SHALL save the role field to the `user_role` column in the `profiles` table (changing the upsert key from `'role': _role` to `'user_role': _role`) so that `_AuthGate` and `LoginScreen` can read it correctly

2.2 WHEN a driver logs in and is routed to the driver dashboard, THEN the system SHALL first query the `driver_details` table for a record with `user_id` equal to the driver's ID; if no approved record exists, it SHALL navigate to `DriverOnboardingScreen` instead of `DriverDashboard`

2.3 WHEN the app launches, THEN the system SHALL show `SplashScreen` as the initial route and navigate to `_AuthGate` after the splash animation completes

2.4 WHEN `/otp` is referenced anywhere in the app, THEN the system SHALL have `/otp` registered as a named route in `main.dart` pointing to `OtpScreen`

2.5 WHEN a passenger successfully books a trip in `RoutePreviewScreen._bookTrip()`, THEN the system SHALL navigate to `ActiveTripPassengerScreen(tripId: widget.trip.id)` after dismissing the success dialog instead of popping back to search

2.6 WHEN a passenger taps "تواصل" in `RoutePreviewScreen`, THEN the system SHALL navigate to `ChatDetailScreen` passing the driver's user ID (`widget.trip.driverId`) as `recipientId` and an appropriate `recipientName`

2.7 WHEN a driver views the "رحلاتك" tab in `DriverDashboard`, THEN the system SHALL display a `FloatingActionButton` that navigates to `CreateTripScreen` so drivers can create new trips

2.8 WHEN an admin opens `AdminDashboard`, THEN the system SHALL display a settings tile for "طلبات توثيق السائقين" that navigates to `DriverVerificationScreen`

**Hardcoded UUID fixes:**

2.9 WHEN `MyTripsScreen` renders, THEN the system SHALL use `Supabase.instance.client.auth.currentUser?.id` (or an equivalent auth provider) to obtain the real authenticated user's ID for both driver trips and passenger bookings queries

2.10 WHEN `WalletScreen` initializes, THEN the system SHALL use `Supabase.instance.client.auth.currentUser?.id` to obtain the real authenticated user's ID for all transaction queries and new transaction creation

2.11 WHEN `CreateTripScreen` submits a trip and no authenticated user is found, THEN the system SHALL show an error message and SHALL NOT fall back to the hardcoded test UUID; the `_testUserId` constant SHALL be removed

**Empty / stubbed action fixes:**

2.12 WHEN a passenger taps "إلغاء الرحلة" in `ActiveTripPassengerScreen`, THEN the system SHALL update the relevant `bookings` table row (matching `trip_id = widget.tripId` and `passenger_id = currentUser.id`) to `status = 'cancelled'` and then call `Navigator.pop(context)` to exit the screen

2.13 WHEN a user taps any of the profile account items that currently have empty handlers, THEN the system SHALL at minimum show a "قريباً" (coming soon) dialog with a title and dismiss button, rather than silently doing nothing, so the user receives feedback that the feature is not yet available

2.14 WHEN a user completes uploading a topup receipt image in `WalletScreen`, THEN the system SHALL upload the image file to Supabase Storage via `ImageService` and include the resulting `imageUrl` in the `TransactionModel` that is saved, so the receipt is persisted alongside the topup request

**Dead code cleanup:**

2.15 WHEN `lib/main_reference.dart` serves no active purpose, THEN the system SHALL have it removed from the project to eliminate confusion about the app entry point

2.16 WHEN `lib/screens/trips/trips_screen.dart` is confirmed unreferenced, THEN the system SHALL have it removed or explicitly documented as deprecated so the codebase has a single authoritative trip search UI (`RideSearchScreen`)

### Detailed Requirements

#### Req-1: Registration Role Field Fix

**User Story:** As a new user registering, I want my role to be saved correctly so the app routes me to the right dashboard.

**Acceptance Criteria:**
1. WHEN a user submits the registration form, THEN the system SHALL persist the selected role value under the key `user_role` in the `profiles` table record for that user
2. WHEN a newly registered driver's session is established, THEN the system SHALL route them to the driver onboarding flow (if documents are missing) or driver dashboard (if already approved)
3. WHEN a newly registered passenger's session is established, THEN the system SHALL route them to the client dashboard
4. WHEN the role value in the database is null or unrecognized, THEN the system SHALL default to routing the user to the client dashboard without crashing
5. WHEN an existing user's session is restored after this fix, THEN the system SHALL read `user_role` from the database and apply the same routing rules with no change to their current dashboard assignment

#### Req-2: Driver Onboarding Enforcement

**User Story:** As a new driver, I want to be guided through document submission before accessing the dashboard, so only verified drivers appear on the platform.

**Acceptance Criteria:**
1. WHEN any user with the driver role reaches the dashboard routing decision point (login, registration, session restore), THEN the system SHALL check whether that driver has submitted their vehicle and identity documents
2. IF a driver has NOT yet submitted their documents, THEN the system SHALL navigate them to the driver onboarding screen
3. IF a driver has submitted documents AND the account is approved, THEN the system SHALL navigate them directly to the driver dashboard
4. WHEN the onboarding status check fails (network error or timeout after 10 seconds), THEN the system SHALL navigate to the driver dashboard and display a non-blocking warning that their account verification status could not be confirmed

#### Req-3: Create Trip FAB in Driver Dashboard

**User Story:** As a driver, I want a button in my trips tab to create a new trip, so that I can offer rides to passengers.

**Acceptance Criteria:**
1. WHEN a driver is on the trips tab (tab index 0) of the driver dashboard, THEN a `FloatingActionButton` with a "+" or add icon SHALL be visible
2. WHEN the driver taps the FAB, THEN the system SHALL navigate to the create trip screen
3. WHEN the driver successfully fills in all required fields (origin, destination, seats, price, date/time) and submits, THEN the system SHALL save the trip record and return the driver to the trips list where the new trip appears
4. WHEN the trip submission fails (network error, validation failure, or unauthenticated state), THEN the system SHALL display an error message and SHALL NOT navigate away from the create trip screen
5. WHEN the driver is not authenticated at submission time, THEN the system SHALL show an error message instead of using any fallback test ID

#### Req-4: Post-Booking Navigation to Active Trip Screen

**User Story:** As a passenger who has just booked a trip, I want to be taken to the active trip screen immediately after confirming, so I can track my driver in real time.

**Acceptance Criteria:**
1. WHEN a passenger confirms a booking and the booking is saved successfully to the database, THEN the system SHALL navigate to the active trip tracking screen for that trip after the passenger dismisses the success confirmation
2. WHEN the active trip screen opens, THEN it SHALL begin receiving real-time driver location updates and display the driver's position on the map
3. WHEN the trip status changes to 'completed', THEN the rating dialog SHALL appear exactly once; submitting or skipping the rating SHALL navigate the passenger to the search/home screen
4. WHEN the booking save fails, THEN the system SHALL show an error message and SHALL NOT navigate to the active trip screen

### Unchanged Behavior (Regression Prevention)

3.1 WHEN an existing authenticated driver with a complete and approved `driver_details` record logs in, THEN the system SHALL CONTINUE TO route them directly to `DriverDashboard` without showing the onboarding screen again

3.2 WHEN an existing authenticated passenger logs in, THEN the system SHALL CONTINUE TO route them to `ClientDashboard` as before

3.3 WHEN an admin logs in, THEN the system SHALL CONTINUE TO route them to `AdminDashboard` with all existing stats and the `DriverManagementScreen` tile intact

3.4 WHEN a driver already registered before this fix (with `role` column populated instead of `user_role`), THEN the system SHALL CONTINUE TO be handled gracefully — the fix must not break existing sessions

3.5 WHEN `DriverManagementScreen` already navigates to `DriverFinanceScreen` per driver via the finance icon button, THEN the system SHALL CONTINUE TO support that existing navigation unchanged

3.6 WHEN `ProfileScreen`'s "طرق الدفع" tile already navigates to `WalletScreen`, THEN the system SHALL CONTINUE TO navigate there (or may be updated to `PaymentMethodsScreen` if that screen is wired, but SHALL NOT regress to an empty handler)

3.7 WHEN `ChatScreen` is shown in the bottom navigation of both `ClientDashboard` and `DriverDashboard` as a conversations inbox, THEN the system SHALL CONTINUE TO show it there; the fix for wiring chat from `RoutePreviewScreen` is an addition, not a replacement of the existing chat tab

3.8 WHEN `DriverOnboardingScreen._submit()` completes successfully and navigates to `/dashboard`, THEN the system SHALL CONTINUE TO use `Navigator.pushReplacementNamed(context, '/dashboard')` as the post-onboarding route

3.9 WHEN `AdminDashboard` already shows the "إدارة السائقين والمخالفات" tile navigating to `DriverManagementScreen`, THEN the system SHALL CONTINUE TO show that tile alongside the new driver verification tile

3.10 WHEN the `CreateTripScreen` is reached and the user is authenticated, THEN the system SHALL CONTINUE TO use `currentUser?.id` as the driver ID for trip creation, with the only change being removal of the `_testUserId` fallback constant

---

## Bug Condition Pseudocode

### Bug Condition Function

```pascal
FUNCTION isBugCondition(X)
  INPUT: X of type AppNavigationOrDataInput
  OUTPUT: boolean

  // True if any of the following disconnection conditions exist:
  RETURN (
    X.action == 'register' AND X.savedField == 'role'  // should be 'user_role'
    OR X.action == 'driver_login' AND NOT exists(driver_details WHERE user_id = X.userId)
    OR X.screen == 'MyTripsScreen' AND X.userId == HARDCODED_TEST_UUID
    OR X.screen == 'WalletScreen' AND X.userId == HARDCODED_TEST_UUID
    OR X.screen == 'RoutePreviewScreen' AND X.action == 'bookingSuccess' AND X.navigatedTo != 'ActiveTripPassengerScreen'
    OR X.screen == 'RoutePreviewScreen' AND X.action == 'chatButtonTapped' AND X.navigatedTo == null
    OR X.screen == 'DriverDashboard' AND X.action == 'createTripFAB' AND NOT exists(FAB)
    OR X.screen == 'AdminDashboard' AND NOT exists(tile WHERE navigatesTo == 'DriverVerificationScreen')
    OR X.screen == 'ActiveTripPassengerScreen' AND X.action == 'cancelTrip' AND X.handler == EMPTY
    OR X.screen == 'ProfileScreen' AND X.action == 'tapAccountItem' AND X.handler == EMPTY
  )
END FUNCTION
```

### Property: Fix Checking

```pascal
// Property: Fix Checking — all disconnected features become reachable/functional
FOR ALL X WHERE isBugCondition(X) DO
  result ← fixedApp(X)
  ASSERT result.screenReached != null
    AND result.dataUsed != HARDCODED_TEST_UUID
    AND result.actionHandler != EMPTY_CLOSURE
    AND result.databaseOperation == EXECUTED
END FOR
```

### Property: Preservation Checking

```pascal
// Property: Preservation Checking — existing working flows are unaffected
FOR ALL X WHERE NOT isBugCondition(X) DO
  ASSERT fixedApp(X) == originalApp(X)
END FOR
```

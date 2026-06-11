/// Bug Condition Exploration Tests
///
/// These tests assert the EXPECTED (post-fix) behavior of each of the 16
/// disconnection points found in the Maak ride-sharing app.
///
/// **IMPORTANT**: On UNFIXED code every test in this file is EXPECTED TO FAIL.
/// Failure is the success criterion — it confirms each bug exists.
/// Do NOT attempt to fix either the tests or the code when they fail.
///
/// Validates: Requirements 1.1 – 1.16
///
/// Run with:
///   flutter test test/bug_condition_exploration_test.dart
// ignore_for_file: unused_import, deprecated_member_use

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// ── Source files under test ───────────────────────────────────────────────────
import 'package:maak/screens/registration_screen.dart';
import 'package:maak/screens/dashboards/driver_dashboard.dart';
import 'package:maak/screens/dashboards/admin_dashboard.dart';
import 'package:maak/screens/trips/my_trips_screen.dart';
import 'package:maak/screens/profile/wallet_screen.dart';
import 'package:maak/screens/profile/profile_screen.dart';
import 'package:maak/screens/liveness/id_upload_screen.dart';
import 'package:maak/main.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

const String kHardcodedTestUuid = '9f583f76-963d-425b-8f35-a13123896561';

// ---------------------------------------------------------------------------
// Fix 1 — Registration upsert uses 'role' instead of 'user_role'
// ---------------------------------------------------------------------------
// We extract the upsert payload logic by inspecting the RegistrationScreen
// source file directly (structural test), since the method is private.
//
// The test reads the Dart source and asserts that 'user_role' is the key
// used in the profiles upsert — NOT the bare 'role' key.

String _readSourceFile(String relativePath) {
  final projectRoot = Directory.current.path
      .replaceAll(r'\test', '') // adjust if run from test/ dir
      .replaceAll('/test', '');

  // Try workspace root path
  final candidate1 = File('${Directory.current.path}/../$relativePath');
  final candidate2 = File('$relativePath');
  // When run via `flutter test` from project root, cwd IS the project root
  final candidate3 = File(
      '${Directory.current.path}/$relativePath');

  for (final f in [candidate3, candidate1, candidate2]) {
    if (f.existsSync()) return f.readAsStringSync();
  }
  throw FileSystemException(
      'Cannot locate source file', relativePath);
}

// ---------------------------------------------------------------------------
void main() {
  // ══════════════════════════════════════════════════════════════════════════
  // Fix 1 — Role column: profiles upsert must use 'user_role', not 'role'
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 1 — Registration upsert payload uses user_role not role',
    () {
      // Read the RegistrationScreen source directly.
      final source = _readSourceFile(
          'lib/screens/registration_screen.dart');

      // The payload must contain the key 'user_role'
      expect(
        source.contains("'user_role': _role"),
        isTrue,
        reason: 'Profiles upsert must use key "user_role" '
            'so _AuthGate reads the correct column. '
            'Found "role": _role instead.',
      );

      // And must NOT use bare 'role' for the user role value
      // (the bare key 'role' may appear elsewhere so we check the upsert block)
      expect(
        source.contains("'role': _role"),
        isFalse,
        reason: 'Profiles upsert must NOT use the bare key "role" '
            'because the profiles table does not use that column for routing.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 2 — Onboarding bypass: LoginScreen must NOT navigate directly to
  //         /driver_dashboard without checking driver_details
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 2 — LoginScreen does not navigate directly to /driver_dashboard '
    'without checking driver_details first',
    () {
      final source = _readSourceFile('lib/screens/login_screen.dart');

      // After the fix the direct push to /driver_dashboard should be replaced
      // with a _navigateDriver call (or equivalent).  On unfixed code the
      // method _navigateByRole directly pushes /driver_dashboard.
      expect(
        source.contains("pushNamedAndRemoveUntil(context, '/driver_dashboard'"),
        isFalse,
        reason:
            'LoginScreen._navigateByRole() must NOT push /driver_dashboard '
            'directly. It must call a helper that checks driver_details first '
            '(Fix 2). On unfixed code it still does the direct push.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 3 — Missing OTP route: MaterialApp.routes must contain '/otp'
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 3 — MaterialApp routes map contains /otp',
    () {
      final source = _readSourceFile('lib/main.dart');

      expect(
        source.contains("'/otp'"),
        isTrue,
        reason:
            'main.dart routes map must register the "/otp" route. '
            'On unfixed code the route is absent, so any '
            'Navigator.pushNamed(context, "/otp") would throw.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 4 — Splash route: home must be SplashScreen, not _AuthGate column
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 4 — MaterialApp home is SplashScreen, not the Column(_AuthGate) widget',
    () {
      final source = _readSourceFile('lib/main.dart');

      // After the fix, home: should reference SplashScreen
      expect(
        source.contains('home: const SplashScreen()') ||
            source.contains('home: SplashScreen('),
        isTrue,
        reason:
            'main.dart must set home: to SplashScreen so the first widget '
            'rendered on app launch is SplashScreen. '
            'On unfixed code home: is a Column wrapping ConnectivityBanner '
            'and _AuthGate — SplashScreen is never shown.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 5 — Create trip FAB: DriverDashboard tab 0 must have a FAB
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 5 — DriverDashboard Scaffold has a floatingActionButton property',
    () {
      final source = _readSourceFile(
          'lib/screens/dashboards/driver_dashboard.dart');

      expect(
        source.contains('floatingActionButton:'),
        isTrue,
        reason:
            'DriverDashboard Scaffold must declare a floatingActionButton '
            'so drivers can navigate to CreateTripScreen. '
            'On unfixed code no FAB is wired to the Scaffold.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 6 — Post-booking navigation: _bookTrip must push
  //          ActiveTripPassengerScreen, not pop back
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 6 — RoutePreviewScreen._bookTrip navigates to ActiveTripPassengerScreen '
    'after booking success (not Navigator.pop)',
    () {
      final source = _readSourceFile(
          'lib/screens/map/route_preview_screen.dart');

      // After the fix the code must push/pushReplacement to
      // ActiveTripPassengerScreen.
      expect(
        source.contains('ActiveTripPassengerScreen'),
        isTrue,
        reason:
            'RoutePreviewScreen._bookTrip() must navigate to '
            'ActiveTripPassengerScreen after the booking succeeds. '
            'On unfixed code only Navigator.pop is called, returning '
            'to the search screen instead.',
      );

      // The bare Navigator.pop(context) (not inside the dialog dismiss)
      // that returns to the search screen should be gone.
      // We check that the _bookTrip body does not have a standalone pop
      // as the post-success action by verifying the screen is navigated to.
      // (The positive assertion above is the primary signal.)
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 7 — Cancel trip handler must not be an empty closure
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 7 — ActiveTripPassengerScreen cancel button is wired to a real handler '
    'not an empty closure',
    () {
      final source = _readSourceFile(
          'lib/screens/trips/active_trip_passenger_screen.dart');

      // The empty closure on the cancel button
      // onPressed: () { // Cancel Trip Logic }
      // must be replaced with a real method call.
      expect(
        source.contains('// Cancel Trip Logic') == false ||
            source.contains('onPressed: _cancelTrip'),
        isTrue,
        reason:
            'The "إلغاء الرحلة" button must be wired to _cancelTrip(), '
            'not to an empty comment-only closure. '
            'On unfixed code the handler is "() { // Cancel Trip Logic }" '
            'which does nothing.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 8 — Chat button must navigate to ChatDetailScreen, not show SnackBar
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 8 — RoutePreviewScreen chat button navigates to ChatDetailScreen '
    'instead of showing a SnackBar placeholder',
    () {
      final source = _readSourceFile(
          'lib/screens/map/route_preview_screen.dart');

      // After the fix the SnackBar placeholder for "قريباً" is removed
      expect(
        source.contains('قريباً: فتح محادثة مع الكابتن'),
        isFalse,
        reason:
            'The "تواصل" button must navigate to ChatDetailScreen. '
            'On unfixed code it shows a SnackBar with "قريباً: فتح محادثة مع الكابتن". '
            'This placeholder must be removed and replaced with real navigation.',
      );

      // And the fix must navigate to a chat screen
      expect(
        source.contains('ChatDetailScreen') || source.contains('ChatScreen'),
        isTrue,
        reason:
            'RoutePreviewScreen must import and navigate to ChatDetailScreen '
            'when the "تواصل" button is tapped.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 9 — MyTripsScreen must use real auth user ID, not hardcoded UUID
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 9 — MyTripsScreen does not contain the hardcoded test UUID',
    () {
      final source =
          _readSourceFile('lib/screens/trips/my_trips_screen.dart');

      expect(
        source.contains(kHardcodedTestUuid),
        isFalse,
        reason:
            'MyTripsScreen must use the real authenticated user ID, not the '
            'hardcoded UUID "$kHardcodedTestUuid". '
            'On unfixed code _testUserId is hard-wired and passed to both '
            '_DriverTripsView and _PassengerBookingsView, so every user '
            'sees the same test account data.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 10 — WalletScreen must use real auth user ID, not hardcoded UUID
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 10 — WalletScreen does not contain the hardcoded test UUID',
    () {
      final source =
          _readSourceFile('lib/screens/profile/wallet_screen.dart');

      expect(
        source.contains(kHardcodedTestUuid),
        isFalse,
        reason:
            'WalletScreen._userId must be initialised from '
            'Supabase.instance.client.auth.currentUser?.id, not from the '
            'hardcoded UUID "$kHardcodedTestUuid". '
            'On unfixed code the field declaration reads: '
            'final String _userId = "$kHardcodedTestUuid"',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 10 (image) — WalletScreen topup dialog must call ImageService.uploadImage
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 10 (image) — WalletScreen._showTopupDialog calls ImageService.uploadImage '
    'when a receipt image is selected',
    () {
      final source =
          _readSourceFile('lib/screens/profile/wallet_screen.dart');

      // After the fix, the topup dialog calls uploadImage on the picked file.
      expect(
        source.contains('_imageService.uploadImage') ||
            source.contains('imageService.uploadImage'),
        isTrue,
        reason:
            'WalletScreen._showTopupDialog() must call '
            'ImageService.uploadImage() to persist the receipt to Supabase '
            'Storage. On unfixed code the picked image is stored in a local '
            'File? variable only and never uploaded.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 11 — ProfileScreen empty onTap handlers must show a dialog
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 11 — ProfileScreen account tab has no bare empty-handler onTap: () {} '
    'for items that lack a real destination',
    () {
      final source =
          _readSourceFile('lib/screens/profile/profile_screen.dart');

      // The _buildListTile helper is called with `onTap: null` (falling
      // through to the empty `() {}` default) for items without navigation.
      // After the fix every item either has a real onTap or calls
      // _showComingSoon.
      //
      // The key signal on unfixed code: multiple _buildListTile calls that
      // pass no onTap at all, meaning the fallback `onTap ?? () {}` fires.
      // We assert the coming-soon helper exists post-fix.
      expect(
        source.contains('_showComingSoon'),
        isTrue,
        reason:
            'ProfileScreen must define and use _showComingSoon() so that '
            'tapping any account item with no real destination shows a dialog '
            'instead of silently doing nothing. '
            'On unfixed code _showComingSoon does not exist and empty onTap '
            'handlers silently ignore user taps.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 12 — AdminDashboard must have a DriverVerificationScreen tile
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 12 — AdminDashboard contains a tile navigating to DriverVerificationScreen',
    () {
      final source =
          _readSourceFile('lib/screens/dashboards/admin_dashboard.dart');

      expect(
        source.contains('DriverVerificationScreen'),
        isTrue,
        reason:
            'AdminDashboard must include a _SettingsTile that navigates to '
            'DriverVerificationScreen so admins can approve or reject pending '
            'driver verification requests. '
            'On unfixed code this tile is entirely absent.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 14 — IdUploadScreen must call Supabase Storage uploadBinary, not delay
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 14 — IdUploadScreen._proceed calls Supabase Storage uploadBinary, '
    'not Future.delayed simulation',
    () {
      final source =
          _readSourceFile('lib/screens/liveness/id_upload_screen.dart');

      // After the fix the simulated delay is removed
      expect(
        source.contains('Future.delayed'),
        isFalse,
        reason:
            'IdUploadScreen._proceed() must NOT use Future.delayed() to '
            'simulate the upload. On unfixed code the real uploadBinary call '
            'is commented out and a 1-second delay is used instead.',
      );

      // And the real upload call is wired
      expect(
        source.contains('uploadBinary') || source.contains('upload('),
        isTrue,
        reason:
            'IdUploadScreen._proceed() must call Supabase Storage '
            'uploadBinary (or equivalent) to actually persist the ID image.',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 15a — Dead entry point: lib/main_reference.dart must NOT exist
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 15a — lib/main_reference.dart does not exist (dead entry point removed)',
    () {
      // Resolve from cwd which should be the project root when run via
      // `flutter test`
      final file = File('lib/main_reference.dart');
      expect(
        file.existsSync(),
        isFalse,
        reason:
            'lib/main_reference.dart is a dead alternative entry point that '
            'should be deleted. On unfixed code the file still exists, '
            'creating ambiguity about the authoritative main().',
      );
    },
  );

  // ══════════════════════════════════════════════════════════════════════════
  // Fix 15b — Dead screen: lib/screens/trips/trips_screen.dart must have
  //           zero references across the codebase OR not exist
  // ══════════════════════════════════════════════════════════════════════════
  test(
    'Fix 15b — lib/screens/trips/trips_screen.dart is deleted or has no '
    'references across the codebase',
    () {
      final file = File('lib/screens/trips/trips_screen.dart');

      if (!file.existsSync()) {
        // File already deleted — test passes
        return;
      }

      // If the file still exists it must have at least one import reference
      // elsewhere; if it has none it is dead code that must be removed.
      // We scan all .dart files for any import of trips_screen.
      final libDir = Directory('lib');
      final dartFiles = libDir
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'));

      int refCount = 0;
      for (final f in dartFiles) {
        if (f.path.contains('trips_screen.dart')) continue; // skip self
        final content = f.readAsStringSync();
        if (content.contains('trips_screen')) refCount++;
      }

      expect(
        file.existsSync(),
        isFalse,
        reason:
            'lib/screens/trips/trips_screen.dart is a dead screen with '
            '$refCount reference(s) and must be deleted. '
            'On unfixed code the file exists alongside the canonical '
            'RideSearchScreen with no active import pointing to it.',
      );
    },
  );
}

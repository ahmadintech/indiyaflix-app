import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:indiyaflix/app.dart';
import 'package:indiyaflix/features/movies/screens/movie_details_screen.dart';
import 'package:indiyaflix/services/mock_movie_repository.dart';
import 'package:indiyaflix/services/storage_service.dart';

void main() {
  testWidgets(
      'INDIYAFLIX defaults to light theme and onboarding goes straight to Home with Indian-Hausa catalog',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    await tester.binding.setSurfaceSize(const Size(360, 780));
    await tester.pumpWidget(IndiyaflixApp(storageService: storage));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(storage.isDarkMode, isFalse);
    expect(find.text('Discover Indian-Hausa Movies'), findsAtLeastNWidgets(1));

    // Skip straight to Home without requiring registration
    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('All Movies'), findsOneWidget);
    expect(find.text('Free Movies'), findsOneWidget);
    expect(find.text('Dan Tawaye'), findsWidgets);
    expect(find.text('Translation Studios (Fassarar Hausa)'), findsNothing);

    // Scroll tabs bar slightly and switch Home tab inline to Algaita
    await tester.drag(
      find.byKey(const Key('home_tabs_bar')),
      const Offset(-120, 0),
    );
    await tester.pump();
    expect(find.text('Algaita'), findsWidgets);
    await tester.tap(find.text('Algaita').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Dan Tawaye'), findsWidgets);

    await tester.binding.setSurfaceSize(null);
  });

  test('Catalog includes Dan Tawaye YouTube URL, Magauci, Danfara & real arewamovies posters', () {
    final catalog = MockMovieRepository.syncCatalog;
    final danTawaye = catalog.firstWhere((m) => m.title == 'Dan Tawaye');
    expect(danTawaye.videoUrl, 'https://www.youtube.com/watch?v=-3mNBIBAack');
    expect(danTawaye.isYouTubeUrl, isTrue);
    expect(danTawaye.youtubeVideoId, '-3mNBIBAack');
    expect(danTawaye.posterUrl, contains('cdn.arewamovies.com'));

    expect(catalog.any((m) => m.title == 'Magauci'), isTrue);
    expect(catalog.any((m) => m.title == 'Danfara'), isTrue);
    expect(catalog.any((m) => m.translator == 'Algaita'), isTrue);
    expect(catalog.any((m) => m.translator == 'Sultan'), isTrue);
    expect(catalog.any((m) => m.translator == 'Mega'), isTrue);
    expect(catalog.any((m) => m.translator == 'Yusuf Zamani'), isTrue);
    expect(catalog.any((m) => m.translator == 'Fikira'), isTrue);
  });

  testWidgets(
      '4-tab navigation (no Free tab), closable Explore banner, and auth-only Subscription & Profile gates on compact & large screens',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'indiyaflix_onboarding_completed': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    for (final size in const [Size(360, 740), Size(412, 915)]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        IndiyaflixApp(key: ValueKey(size), storageService: storage),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Free tab is removed; Subscription tab exists
      expect(find.byKey(const Key('nav_free')), findsNothing);
      expect(find.byKey(const Key('nav_subscription')), findsOneWidget);

      // Switch to Explore tab and verify closable banner
      await tester.tap(find.byKey(const Key('nav_explore')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Categories'), findsOneWidget);
      expect(find.text('Translation Categories'), findsNothing);
      expect(find.text('New Landscape Premieres'), findsNothing);
      expect(find.byKey(const Key('explore_banner')), findsOneWidget);
      await tester.tap(find.byKey(const Key('close_explore_banner')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const Key('explore_banner')), findsNothing);

      // Switch to Subscription tab as guest -> Auth-only gate
      await tester.tap(find.byKey(const Key('nav_subscription')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Sign In for Subscription'), findsOneWidget);

      // Switch to Profile tab as guest -> Auth-only gate
      await tester.tap(find.byKey(const Key('nav_profile')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Sign In to Access Your Profile'), findsOneWidget);
    }

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
      'Authenticated user sees Subscription header, plans, 12-digit token activation, and compact My Profile page',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'indiyaflix_onboarding_completed': true,
      'indiyaflix_is_logged_in': true,
      'indiyaflix_user_name': 'Musa Ibrahim',
      'indiyaflix_user_phone': '+234 803 555 0199',
      'indiyaflix_user_email': 'musa@indiyaflix.app',
      'indiyaflix_user_country': 'Nigeria',
      'indiyaflix_user_country_flag': '🇳🇬',
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(IndiyaflixApp(storageService: storage));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Subscription tab shows header, Choose Your Plan, plans, and 12-digit token activation
    await tester.tap(find.byKey(const Key('nav_subscription')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Choose Your Plan'), findsOneWidget);
    expect(find.text('INDIYAFLIX SUBSCRIPTION'), findsNothing);
    expect(find.textContaining('Zainpay, OPay'), findsNothing);
    expect(find.text('Weekly Plan'), findsOneWidget);
    expect(find.text('Monthly Plan'), findsOneWidget);
    expect(find.text('3-Month Plan'), findsOneWidget);

    // Activate subscription with a 12-digit token
    await tester.ensureVisible(find.byKey(const Key('token_input_field')));
    await tester.enterText(
      find.byKey(const Key('token_input_field')),
      '248091356721',
    );
    await tester.ensureVisible(find.byKey(const Key('activate_token_btn')));
    await tester.tap(find.byKey(const Key('activate_token_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.text('Active: Monthly Plan'), findsOneWidget);

    // Profile tab shows compact buttons and no duplicate My Subscription card below profile card
    await tester.tap(find.byKey(const Key('nav_profile')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('My Profile'), findsOneWidget);
    expect(find.text('Musa Ibrahim'), findsOneWidget);
    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('My Subscription'), findsOneWidget);
    expect(find.text('Expiry Date'), findsNothing);
    expect(find.text('Downloaded Movies'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
      'Standard Sign Up requires Email for Nigeria, silently makes Email optional for other countries (e.g. Senegal)',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'indiyaflix_onboarding_completed': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    await tester.binding.setSurfaceSize(const Size(390, 900));
    await tester.pumpWidget(IndiyaflixApp(storageService: storage));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Open Profile tab -> tap Create Account
    await tester.tap(find.byKey(const Key('nav_profile')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Create Account'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Email label does NOT indicate optional
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.textContaining('Optional'), findsNothing);

    // Fill fields with Nigeria (default) and leave email empty -> should fail email validation
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter your full name'),
      'Abubakar Sani',
    );
    await tester.enterText(
      find.byType(TextFormField).at(1),
      '8031234567',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Create a password'),
      'secret123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Re-enter your password'),
      'secret123',
    );
    await tester.ensureVisible(find.text('Create Account').last);
    await tester.tap(find.text('Create Account').last);
    await tester.pump();
    expect(find.text('Email address is required'), findsOneWidget);

    // Switch country to Senegal 🇸🇳 and submit again with empty email -> succeeds!
    await tester.ensureVisible(find.byKey(const Key('country_selector')));
    await tester.tap(find.byKey(const Key('country_selector')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.text('Senegal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.enterText(
      find.byType(TextFormField).at(1),
      '771234567',
    );
    await tester.ensureVisible(find.text('Create Account').last);
    await tester.tap(find.text('Create Account').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 400));

    // Signed in and returned to Profile showing user name & Senegal flag
    expect(find.text('Abubakar Sani'), findsOneWidget);
    expect(find.textContaining('🇸🇳'), findsWidgets);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
      'Tapping a movie plays directly on Details with compact Share (+ 3-dot More), expandable ...more Translator details (no Synopsis/genres), gear Speed+Quality, closable Comments & More Like This',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'indiyaflix_onboarding_completed': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(IndiyaflixApp(storageService: storage));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Tap Dan Tawaye from Home -> opens YouTube-style Details + Player
    await tester.tap(find.text('Dan Tawaye').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(MovieDetailsScreen), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    // Copy Link removed from action bar (lives inside Share sheet)
    expect(find.text('Copy Link'), findsNothing);
    expect(find.byKey(const Key('details_more_toggle')), findsOneWidget);
    expect(find.text('...more'), findsOneWidget);
    expect(find.byKey(const Key('closable_comments_box')), findsOneWidget);
    expect(find.text('More Like This'), findsOneWidget);

    // Tap Share -> opens share card with Copy Link and 3-dot More button
    await tester.tap(find.text('Share'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Copy Link'), findsOneWidget);
    expect(find.byKey(const Key('share_more_apps_btn')), findsOneWidget);
    expect(find.text('More'), findsOneWidget);

    // Dismiss share sheet
    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Tap "...more" to reveal Translator & Movie Details (Synopsis & genre tags removed)
    await tester.tap(find.byKey(const Key('details_more_toggle')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('less'), findsOneWidget);
    expect(find.text('Synopsis'), findsNothing);
    expect(find.text('Translator'), findsOneWidget);
    expect(find.text('Audio'), findsOneWidget);

    // Close the Comments box
    await tester.ensureVisible(find.byKey(const Key('close_comments_box')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('close_comments_box')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('closable_comments_box')), findsNothing);

    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
      'Search shows compact Fassarar badges and Notifications show new-release movie posters + Test Alert button',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'indiyaflix_onboarding_completed': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final storage = StorageService(prefs);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpWidget(IndiyaflixApp(storageService: storage));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Open Search from Home top bar
    await tester.tap(find.byIcon(Icons.search_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Fassarar Algaita'), findsOneWidget);
    expect(find.text('Fassarar Sultan'), findsOneWidget);

    // Go back to Home and open Notifications
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Notifications & Releases'), findsOneWidget);
    // New-release notifications show film poster image
    expect(
      find.byKey(const Key('notification_movie_poster_n1')),
      findsOneWidget,
    );
    // Test Phone Drawer Notification button exists and works
    expect(find.byKey(const Key('test_phone_notification_btn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('test_phone_notification_btn')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Phone drawer notification sent'), findsOneWidget);

    await tester.binding.setSurfaceSize(null);
  });
}

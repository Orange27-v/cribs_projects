import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cribs_arena/app.dart';
import 'package:cribs_arena/core/constants/app_colors.dart';
import 'package:cribs_arena/core/theme/app_theme.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/models/listed_property.dart';
import 'package:cribs_arena/models/notification_model.dart';
import 'package:cribs_arena/models/property.dart';
import 'package:cribs_arena/provider/user_provider.dart';
import 'package:cribs_arena/screens/account/account_verification.dart';
import 'package:cribs_arena/screens/account/address_verification_screen.dart';
import 'package:cribs_arena/screens/account/bvn_verification_screen.dart';
import 'package:cribs_arena/screens/account/change_password_screen.dart';
import 'package:cribs_arena/screens/account/face_verification_screen.dart';
import 'package:cribs_arena/screens/account/nin_screens/bvn_status_screen.dart';
import 'package:cribs_arena/screens/account/nin_screens/nin_status_screen.dart';
import 'package:cribs_arena/screens/account/nin_screens/nin_verification_details_screen.dart';
import 'package:cribs_arena/screens/account/nin_verification_screen.dart';
import 'package:cribs_arena/screens/account/privacy_security_screen.dart';
import 'package:cribs_arena/screens/account/widgets/bvn_status_widget.dart';
import 'package:cribs_arena/screens/account/widgets/nin_status_widget.dart';
import 'package:cribs_arena/screens/agents/agent_card.dart';
import 'package:cribs_arena/screens/agents/agent_profile_bottom_sheet.dart';
import 'package:cribs_arena/screens/agents/all_agents_screen.dart';
import 'package:cribs_arena/screens/auth/email_verification_screen.dart';
import 'package:cribs_arena/screens/auth/login_screen.dart';
import 'package:cribs_arena/screens/auth/signup_screen.dart';
import 'package:cribs_arena/screens/booking/booking_confirmation_screen.dart';
import 'package:cribs_arena/screens/booking/booking_screen.dart';
import 'package:cribs_arena/screens/booking/payment_webview_screen.dart';
import 'package:cribs_arena/screens/booking/timepicker.dart';
import 'package:cribs_arena/screens/chat/chat_list_screen.dart';
import 'package:cribs_arena/screens/chat/components/add_tag_bottom_sheet.dart';
import 'package:cribs_arena/screens/chat/location_picker_screen.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:cribs_arena/screens/notification/notifications_screen.dart';
import 'package:cribs_arena/screens/onboarding/onboarding_screen.dart';
import 'package:cribs_arena/screens/onboarding/welcome_screen.dart';
import 'package:cribs_arena/screens/profile/profile_screen.dart';
import 'package:cribs_arena/screens/property/new_listings_screen.dart';
import 'package:cribs_arena/screens/property/property_details_screen.dart';
import 'package:cribs_arena/screens/property/property_list_screen.dart';
import 'package:cribs_arena/screens/property/recommended_property_screen.dart';
import 'package:cribs_arena/screens/property/widgets/featured_property_card.dart';
import 'package:cribs_arena/screens/property/widgets/full_screen_image_viewer.dart';
import 'package:cribs_arena/screens/property/widgets/property_list_item.dart';
import 'package:cribs_arena/screens/property/widgets/property_summary_card.dart';
import 'package:cribs_arena/screens/review/report_screen.dart';
import 'package:cribs_arena/screens/review/review_screen.dart';
import 'package:cribs_arena/screens/saved/agent.dart';
import 'package:cribs_arena/screens/saved/saved_property_screen.dart';
import 'package:cribs_arena/screens/splash/splash_screen.dart';
import 'package:cribs_arena/screens/user/user_widgets/verification_banner.dart';
import 'package:marquee/marquee.dart';
import 'package:cribs_arena/screens/schedule/schedule_card.dart';
import 'package:cribs_arena/screens/schedule/schedule_screen.dart';
import 'package:cribs_arena/screens/search/filter_bottom_sheet.dart';
import 'package:cribs_arena/screens/search/search_screen.dart';
import 'package:cribs_arena/screens/search/searchbar.dart';
import 'package:cribs_arena/screens/settings/location_settings_screen.dart';
import 'package:cribs_arena/screens/settings/notification_settings_screen.dart';
import 'package:cribs_arena/screens/settings/search_preferences_screen.dart';
import 'package:cribs_arena/screens/support/customer_support_screen.dart';
import 'package:cribs_arena/screens/support/help_faq_screen.dart';
import 'package:cribs_arena/screens/auth/complete_profile_terms_screen.dart';
import 'package:cribs_arena/services/booking_service.dart';
import 'package:cribs_arena/services/bvn_service.dart';
import 'package:cribs_arena/services/email_verification_service.dart';
import 'package:cribs_arena/services/firebase_messaging_service.dart';
import 'package:cribs_arena/services/google_auth_service.dart';
import 'package:cribs_arena/services/nin_service.dart';
import 'package:cribs_arena/services/notification_service.dart';
import 'package:cribs_arena/services/property_service.dart';
import 'package:cribs_arena/services/property_tracking_service.dart';
import 'package:cribs_arena/services/report_service.dart';
import 'package:cribs_arena/services/review_service.dart';
import 'package:cribs_arena/services/saved_property_service.dart';
import 'package:cribs_arena/services/socket_service.dart';
import 'package:cribs_arena/services/update_inspection_services.dart';
import 'package:cribs_arena/services/user_auth_service.dart';
import 'package:cribs_arena/widgets/app_header_bar.dart';
import 'package:cribs_arena/widgets/map/map_agent_preview_card.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:cribs_arena/widgets/app_network_image.dart';
import 'package:cribs_arena/widgets/segmented_pill_bar.dart';
import 'package:cribs_arena/widgets/shimmer_box.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapWithApp(Widget child, {UserProvider? userProvider}) {
  final provider = userProvider ?? UserProvider();
  return ChangeNotifierProvider<UserProvider>.value(
    value: provider,
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

Property _sampleProperty() {
  return Property.fromJson({
    'id': 1,
    'property_id': 'prop_101',
    'agent_id': 9,
    'title': 'Modern 4-Bedroom Semi-Detached Duplex in Lekki Phase 1',
    'type': 'Duplex',
    'location': 'Lekki Phase 1, Lagos',
    'address': '14 Admiralty Way, Lekki Phase 1, Lagos',
    'latitude': '6.4474',
    'longitude': '3.4723',
    'amenities': ['24/7 Power', 'Security', 'Swimming Pool', 'Treated Water'],
    'beds': 4,
    'baths': 4,
    'sqft': 3200,
    'price': 85000000,
    'images': ['assets/images/property_skeleton.jpg'],
    'listing_type': 'For Sale',
    'description':
        'Spacious luxury duplex with fitted kitchen, boys quarters, and ample parking space.',
    'agent': {
      'id': 9,
      'agent_id': '9',
      'first_name': 'Tunde',
      'last_name': 'Bakare',
      'area': 'Lekki',
      'login_status': 1,
    },
  });
}

Agent _sampleAgent() {
  return const Agent(
    id: 9,
    agentId: '9',
    firstName: 'Tunde',
    lastName: 'Bakare',
    area: 'Lekki Phase 1',
    loginStatus: 1,
    totalReviews: 120,
    totalSales: 18,
    averageRating: 4.8,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SocketService.skipConnectInTests = true;
  });

  tearDownAll(() {
    SocketService.skipConnectInTests = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    NotificationService().dispose();
  });

  group('Shared UI Primitives & Cards', () {
    testWidgets('AppHeaderBar, HomeHeaderBar, SegmentedPillBar, skeletons render',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      var selectedSegment = 0;
      final provider = UserProvider()
        ..setUser({
          'user_id': 10,
          'full_name': 'Oka Ogbale',
          'email': 'testament@mail.com',
          'area': 'Lagos',
          'nin_verification': 1,
          'bvn_verification': 0,
        });

      await tester.pumpWidget(
        _wrapWithApp(
          StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: ListView(
                children: [
                  const HomeHeaderBar(),
                  const AppHeaderBar(
                    title: 'Listings',
                    subtitle: 'Lekki, Lagos',
                    showScheduleAndNotifications: true,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: SegmentedPillBar(
                      items: const [
                        SegmentTabItem(label: 'Agents', badgeCount: 3),
                        SegmentTabItem(label: 'Properties', badgeCount: 5),
                      ],
                      selectedIndex: selectedSegment,
                      onChanged: (i) => setState(() => selectedSegment = i),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const AppNetworkImage(imagePath: null, height: 60),
                  const AppNetworkImage.avatar(imagePath: null, height: 48),
                  const SizedBox(height: 12),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: SkeletonPropertyCard(),
                  ),
                  const SizedBox(
                    height: 132,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: SkeletonPropertyRow(),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: SkeletonAgentCard(),
                  ),
                ],
              ),
            ),
          ),
          userProvider: provider,
        ),
      );
      await tester.pump();

      expect(find.text('Cribs Arena'), findsOneWidget);
      expect(find.text('Lagos, Nigeria'), findsOneWidget);
      expect(find.text('Listings'), findsOneWidget);

      await tester.tap(find.text('Properties'));
      await tester.pump();
      expect(selectedSegment, 1);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      NotificationService().dispose();
    });

    testWidgets('Property, Agent, Featured, SearchBar & Schedule cards fit cleanly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final property = _sampleProperty();
      final agent = _sampleAgent();
      final listed = ListedProperty.fromProperty(property, isBookmarked: true);
      final booking = {
        'id': 42,
        'status': 'scheduled',
        'inspection_date': '2026-12-30T14:00:00.000Z',
        'amount': 2500,
        'agent': agent.toJson(),
        'property': {
          'id': 1,
          'property_id': 'prop_101',
          'title':
              'Ultra Long Property Title That Must Ellipsize Cleanly Without Horizontal Overflow',
          'type': 'Duplex',
          'location': 'Lekki Phase 1',
          'address': '14 Admiralty Way, Lekki Phase 1, Lagos',
          'images': <String>[],
          'amenities': <String>[],
          'beds': 4,
          'baths': 4,
          'sqft': 3200,
          'price': 85000000,
          'listing_type': 'For Sale',
          'description': 'Luxury duplex',
        },
      };

      await tester.pumpWidget(
        _wrapWithApp(
          Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const SearchBarWidget(
                  hintText: 'Search properties',
                  showFilterIcon: true,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 252,
                  child: Row(
                    children: [
                      Expanded(
                        child: PropertySummaryCard(
                          property: property,
                          onRemove: (_) {},
                          showRemoveIcon: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: AgentCard(agent: agent)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 132,
                  child: PropertyListItem(
                    property: listed,
                    onBookmarkTap: () {},
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 190,
                  child: FeaturedPropertyCard(property: property),
                ),
                const SizedBox(height: 12),
                ScheduleCard(
                  booking: booking,
                  updateInspectionService: UpdateInspectionService(),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('₦85M'), findsWidgets);
      expect(find.text('Tunde Bakare'), findsWidgets);
      expect(find.text('Connect'), findsOneWidget);
      expect(find.text('View'), findsOneWidget);
      expect(find.text('Message'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('UI Screens Render Cleanly', () {
    testWidgets('PropertyDetailsScreen renders and expands description',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrapWithApp(PropertyDetailsScreen(property: _sampleProperty())),
      );
      await tester.pump();

      expect(find.text('₦85,000,000'), findsOneWidget);
      expect(find.text('4 Beds'), findsOneWidget);
      expect(find.text('Book Inspection'), findsOneWidget);
      expect(find.text('Agent Listings'), findsOneWidget);

      await tester.ensureVisible(find.text('Read more'));
      await tester.pump();
      await tester.tap(find.text('Read more'));
      await tester.pump();
      expect(find.text('Read less'), findsOneWidget);

      await tester.ensureVisible(find.text('24/7 Power'));
      await tester.pump();
      expect(find.text('24/7 Power'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('FilterBottomSheet switches Buying/Renting and applies filters',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Map<String, dynamic>? result;
      await tester.pumpWidget(
        _wrapWithApp(
          Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  result = await showModalBottomSheet<Map<String, dynamic>>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const FilterBottomSheet(),
                  );
                },
                child: const Text('Open Filters'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Filters'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buying'));
      await tester.pump();
      await tester.tap(find.text('House'));
      await tester.pump();
      await tester.tap(find.text('Apply Filters'));
      await tester.pumpAndSettle();

      expect(result?['transactionType'], 'For Sale');
      expect(result?['propertyType'], 'House');
      expect(tester.takeException(), isNull);
    });

    testWidgets('ProfileScreen, ChatListScreen, SearchScreen, SavedPropertyScreen, MyScheduleScreen, NotificationsScreen, Auth screens pump with zero crashes',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final userProvider = UserProvider()
        ..setUser({
          'user_id': 10,
          'first_name': 'Oka',
          'last_name': 'Ogbale',
          'full_name': 'Oka Ogbale',
          'email': 'testament@mail.com',
          'phone': '+2349076378237',
          'area': 'Lagos',
          'nin_verification': 1,
          'bvn_verification': 0,
          'created_at': '2025-11-27T19:08:14.000Z',
        });

      for (final screen in [
        const ProfileScreen(),
        const ChatListScreen(),
        const SearchScreen(),
        const SavedPropertyScreen(),
        const MyScheduleScreen(),
        const NotificationsScreen(),
        const AllAgentsScreen(userLatitude: 6.5244, userLongitude: 3.3792),
        const RecommendedPropertyScreen(),
        const NewListingsScreen(latitude: 6.5244, longitude: 3.3792),
        const PropertyListScreen(agentId: '9', agentName: 'Tunde Bakare'),
        const AccountVerificationScreen(),
        const NinVerificationScreen(),
        const NinVerificationDetailsScreen(),
        const BvnVerificationScreen(),
        const AddressVerificationScreen(),
        const FaceVerificationScreen(),
        const SearchPreferencesScreen(),
        const NotificationSettingsScreen(),
        const LocationSettingsScreen(),
        const PrivacySecurityScreen(),
        const ChangePasswordScreen(),
        const HelpFaqScreen(),
        const CustomerSupportScreen(),
        const PlaceholderScreen(title: 'Transactions'),
        const LoginScreen(),
        const WelcomeScreen(),
      ]) {
        await tester.pumpWidget(_wrapWithApp(screen, userProvider: userProvider));
        await tester.pump();
        expect(tester.takeException(), isNull,
            reason: 'Unexpected exception on ${screen.runtimeType}');
      }

      // Verify prefill, progressive disclosure & status cards on Verification screens
      await tester.pumpWidget(_wrapWithApp(
        const BvnVerificationScreen(),
        userProvider: userProvider,
      ));
      await tester.pump();
      expect(find.text('11-Digit BVN'), findsOneWidget);
      expect(find.text('Oka'), findsOneWidget);
      await tester.tap(find.text('Optional Matching Details'));
      await tester.pump();
      expect(find.text('Date of Birth (Optional)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(_wrapWithApp(
        Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: const [
              NinStatusWidget(responsePayload: {
                'status': 'verified',
                'message': 'NIN confirmed cleanly.',
              }),
              SizedBox(height: 12),
              BvnStatusWidget(responsePayload: {
                'status': 'failed',
                'message': 'Name mismatch.',
              }),
            ],
          ),
        ),
        userProvider: userProvider,
      ));
      await tester.pump();
      expect(find.text('NIN Verification'), findsOneWidget);
      expect(find.text('BVN Verification'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Verify disposing MyScheduleScreen and singletons before async fetch completes causes no errors
      await tester.pumpWidget(_wrapWithApp(const SizedBox.shrink()));
      await tester.pump();
      NotificationService().dispose();
      await tester.pump(const Duration(seconds: 4));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'BookingScreen step flow, BookingConfirmationScreen, AgentProfileBottomSheet, AddTagBottomSheet, and LocationPickerScreen render cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.reset());

        final userProvider = UserProvider();
        userProvider.setUser(const {
          'id': 10,
          'user_id': 973977,
          'first_name': 'Oka',
          'last_name': 'Ogbale',
          'full_name': 'Oka Ogbale',
          'email': 'oka@example.com',
          'nin_verification': 1,
          'bvn_verification': 0,
        });
        await tester.pump();

        final agent = _sampleAgent();

        // 1. BookingScreen 3-step interactive flow
        await tester.pumpWidget(_wrapWithApp(
          BookingScreen(agent: agent),
          userProvider: userProvider,
        ));
        await tester.pump();

        expect(find.text('Book Inspection'), findsOneWidget);
        expect(find.text('Tunde Bakare'), findsOneWidget);
        expect(find.text('Continue to Time'), findsOneWidget);
        expect(find.text('Choose Inspection Date'), findsOneWidget);

        // Button stays disabled before date selection -> tapping keeps Step 0
        await tester.tap(find.text('Continue to Time'));
        await tester.pump();
        expect(find.text('Choose Inspection Date'), findsOneWidget);

        // Advance calendar to next month & pick the 15th (always valid future date)
        await tester.tap(find.byIcon(FeatherIcons.chevronRight));
        await tester.pumpAndSettle();
        await tester.tap(find.text('15').last);
        await tester.pump();

        // Continue to Time step
        await tester.tap(find.text('Continue to Time'));
        await tester.pumpAndSettle();
        expect(find.text('Choose Inspection Time'), findsOneWidget);
        expect(find.text('Review Checkout'), findsOneWidget);

        // Pick 10:00 AM slot & advance to Checkout step
        await tester.tap(find.text('10:00 AM'));
        await tester.pump();
        await tester.tap(find.text('Review Checkout'));
        await tester.pumpAndSettle();

        expect(find.text('Inspection Fee'), findsOneWidget);
        expect(find.text('Service Fee'), findsOneWidget);
        expect(find.text('Total Amount'), findsOneWidget);
        expect(find.text('Pay ₦1,700 Now'), findsOneWidget);
        expect(find.text('Back to Time Slot'), findsOneWidget);
        final payText = tester.widget<Text>(find.text('Pay ₦1,700 Now'));
        expect(payText.style?.color, Colors.white);
        expect(tester.takeException(), isNull);

        // 2. BookingConfirmationScreen
        await tester.pumpWidget(_wrapWithApp(
          BookingConfirmationScreen(
            agentName: agent.fullName,
            agentImageUrl: agent.profileImage,
            selectedDate: DateTime(2027, 1, 15),
            formattedTime: '10:00 AM',
          ),
          userProvider: userProvider,
        ));
        await tester.pump();
        expect(find.text('Inspection Confirmed'), findsOneWidget);
        expect(find.text('Booked with Tunde Bakare'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 3. AgentProfileBottomSheet
        await tester.pumpWidget(_wrapWithApp(
          Scaffold(
            body: SizedBox.expand(
              child: AgentProfileBottomSheet(agent: agent),
            ),
          ),
          userProvider: userProvider,
        ));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Agent Profile'), findsOneWidget);
        expect(find.text('Tunde Bakare'), findsOneWidget);
        expect(find.text('Chat'), findsOneWidget);
        expect(find.text('Book'), findsOneWidget);
        final chatBtnSize = tester.getSize(
          find.ancestor(
            of: find.text('Chat'),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          ),
        );
        final bookBtnSize = tester.getSize(
          find.ancestor(
            of: find.text('Book'),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          ),
        );
        expect(chatBtnSize.height, lessThanOrEqualTo(42));
        expect(bookBtnSize.height, lessThanOrEqualTo(42));
        expect(chatBtnSize.width, lessThan(140));
        expect(bookBtnSize.width, lessThan(140));
        expect(tester.takeException(), isNull);

        // 4. AddTagBottomSheet
        await tester.pumpWidget(_wrapWithApp(
          const Scaffold(
            body: AddTagBottomSheet(
              chatIdentifier: 'chat_test_1',
              currentTags: ['Priority'],
            ),
          ),
          userProvider: userProvider,
        ));
        await tester.pump();
        expect(find.text('Conversation Tags'), findsOneWidget);
        expect(find.text('Save Tags (1)'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'VIP Client');
        await tester.tap(find.text('Add'));
        await tester.pump();
        expect(find.text('VIP Client'), findsOneWidget);
        expect(find.text('Save Tags (2)'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 5. LocationPickerScreen
        await tester.pumpWidget(_wrapWithApp(
          const LocationPickerScreen(),
          userProvider: userProvider,
        ));
        await tester.pump();
        expect(find.text('Pick Location'), findsOneWidget);
        expect(find.text('Send Location'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(_wrapWithApp(const SizedBox.shrink()));
        await tester.pump();
        NotificationService().dispose();
        await tester.pump(const Duration(seconds: 4));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ReviewScreen and ReportScreen validate input, render cleanly, and send backend payloads',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.reset());

        SharedPreferences.setMockInitialValues({'auth_token': 'test-token-123'});

        Uri? reviewUri;
        Map<String, String>? reviewHeaders;
        Map<String, dynamic>? reviewPayload;
        final mockReviewClient = MockClient((request) async {
          reviewUri = request.url;
          reviewHeaders = request.headers;
          reviewPayload = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response('{"id": 1}', 201);
        });

        await tester.pumpWidget(_wrapWithApp(
          ReviewScreen(
            agentId: 'AGT-9',
            agentName: 'Tunde Bakare',
            reviewService: ReviewService(client: mockReviewClient),
          ),
        ));
        await tester.pump();

        expect(find.text('Write Review'), findsOneWidget);
        expect(find.text('Rate Tunde Bakare'), findsOneWidget);
        await tester.tap(find.byIcon(FeatherIcons.star).last);
        await tester.pump();
        expect(find.text('Excellent'), findsOneWidget);

        await tester.enterText(
          find.byType(TextField),
          'Very punctual and helpful during viewing.',
        );
        await tester.pump();
        await tester.tap(find.text('Submit Review'));
        await tester.pump();

        expect(reviewUri?.path, '/api/user/agents/AGT-9/reviews');
        expect(reviewHeaders?['Authorization'], 'Bearer test-token-123');
        expect(reviewPayload?['rating'], 5);
        expect(
          reviewPayload?['review_text'],
          'Very punctual and helpful during viewing.',
        );
        await tester.pump(const Duration(seconds: 4));
        expect(tester.takeException(), isNull);

        Uri? reportUri;
        Map<String, String>? reportHeaders;
        Map<String, dynamic>? reportPayload;
        final mockReportClient = MockClient((request) async {
          reportUri = request.url;
          reportHeaders = request.headers;
          reportPayload = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response('{"id": 2}', 201);
        });

        await tester.pumpWidget(_wrapWithApp(
          ReportScreen(
            agentId: 'AGT-9',
            initialAgent: _sampleAgent(),
            reportService: ReportService(client: mockReportClient),
          ),
        ));
        await tester.pump();

        expect(find.text('Report Agent'), findsOneWidget);
        expect(find.text('Tunde Bakare'), findsOneWidget);
        await tester.tap(find.text('Inflated fees'));
        await tester.pump();
        await tester.enterText(
          find.byType(TextField),
          'Requested unapproved inspection surcharge.',
        );
        await tester.pump();
        await tester.tap(find.text('Submit Report'));
        await tester.pump();

        expect(reportUri?.path, '/api/user/agents/AGT-9/reports');
        expect(reportHeaders?['Authorization'], 'Bearer test-token-123');
        expect(reportPayload?['issue'], 'Inflated fees');
        expect(
          reportPayload?['details'],
          'Requested unapproved inspection surcharge.',
        );
        await tester.pump(const Duration(seconds: 4));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'VerificationBanner scrolls Marquee, AgentTab unsaves with cyan tint, and ScheduleCard + grids scale across 320px and 768px',
      (tester) async {
        addTearDown(() => tester.view.reset());

        final userProvider = UserProvider();
        userProvider.setUser(const {
          'id': 10,
          'user_id': 973977,
          'first_name': 'Oka',
          'last_name': 'Ogbale',
          'nin_verification': 0,
          'bvn_verification': 0,
        });

        // 1. Marquee VerificationBanner renders cleanly and unmounts cleanly
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(_wrapWithApp(
          const Scaffold(body: VerificationBanner()),
          userProvider: userProvider,
        ));
        await tester.pump();
        expect(find.byType(Marquee), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2. Saved AgentTab uses previous cyan card color and triggers Unsave callback
        Agent? removedAgent;
        final agent = _sampleAgent();
        await tester.pumpWidget(_wrapWithApp(
          Scaffold(
            body: SingleChildScrollView(
              child: AgentTab(
                agents: [agent],
                onRemove: (a) => removedAgent = a,
                onRefresh: () {},
              ),
            ),
          ),
          userProvider: userProvider,
        ));
        await tester.pump();
        final cardMaterial = tester.widget<Material>(
          find.ancestor(
            of: find.text('Tunde Bakare'),
            matching: find.byType(Material),
          ).first,
        );
        expect(cardMaterial.color, const Color(0xFFE0F7FA));
        await tester.tap(find.byIcon(FeatherIcons.trash2));
        expect(removedAgent?.agentId, agent.agentId);
        expect(tester.takeException(), isNull);

        // 3. Redesigned ScheduleCard on compact 320px phone & 768px tablet
        final booking = {
          'id': 55,
          'status': 'scheduled',
          'inspection_date': '2026-12-30T14:00:00.000Z',
          'amount': 2500,
          'agent': agent.toJson(),
          'property': {
            'id': 1,
            'property_id': 'prop_101',
            'title': 'Modern 3-Bedroom Apartment with Balcony',
            'type': 'Flat',
            'location': 'Lekki Phase 1',
            'address': '14 Admiralty Way, Lekki Phase 1, Lagos',
          },
        };
        for (final size in const [Size(320, 640), Size(768, 1024)]) {
          tester.view.physicalSize = size;
          await tester.pumpWidget(_wrapWithApp(
            Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  ScheduleCard(
                    booking: booking,
                    updateInspectionService: UpdateInspectionService(),
                  ),
                ],
              ),
            ),
            userProvider: userProvider,
          ));
          await tester.pump();
          expect(find.text('Scheduled'), findsOneWidget);
          expect(find.text('Message'), findsOneWidget);
          expect(find.text('Reschedule'), findsOneWidget);
          expect(find.text('Complete'), findsOneWidget);
          expect(find.text('Cancel'), findsOneWidget);

          // Verify capsule pills are in a horizontal ScrollView row on same y axis
          final msgTop = tester.getTopLeft(find.text('Message')).dy;
          final cancelTop = tester.getTopLeft(find.text('Cancel')).dy;
          expect(msgTop, equals(cancelTop));
          final capsuleScroll = find.ancestor(
            of: find.text('Message'),
            matching: find.byType(SingleChildScrollView),
          );
          expect(
            tester.widget<SingleChildScrollView>(capsuleScroll).scrollDirection,
            Axis.horizontal,
          );
          expect(tester.takeException(), isNull);
        }

        // Verify tapping ScheduleCard opens Inspection Details modal bottom sheet
        await tester.tap(find.text('Scheduled'));
        await tester.pumpAndSettle();
        expect(find.text('Inspection Details'), findsOneWidget);
        expect(find.text('View property details'), findsOneWidget);
        await tester.tap(find.text('View property details'));
        await tester.pumpAndSettle();
        expect(find.text('Property Details'), findsOneWidget);

        await tester.pumpWidget(_wrapWithApp(const SizedBox.shrink()));
        await tester.pump();
        NotificationService().dispose();
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      'PropertyDetailsScreen guards placeholder full-screen tap with toast, opens viewer for real photos, and fills bookmark icon when saved',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.reset());

        final userProvider = UserProvider();
        userProvider.setUser(const {'id': 10, 'user_id': 973977});

        // 1. Placeholder / empty images -> shows toast, does not open viewer
        final noImageProperty = _sampleProperty().copyWith(images: <String>[]);
        await tester.pumpWidget(_wrapWithApp(
          PropertyDetailsScreen(property: noImageProperty),
          userProvider: userProvider,
        ));
        await tester.pump();
        await tester.tap(find.byType(PageView));
        await tester.pump();
        expect(find.byType(FullScreenImageViewer), findsNothing);
        expect(
          find.text('No property image available for full-screen view.'),
          findsOneWidget,
        );
        await tester.pump(const Duration(seconds: 4));

        // 2. Real image -> shows expand icon and opens FullScreenImageViewer
        final realImageProperty = _sampleProperty().copyWith(
          images: ['https://example.com/photo1.jpg'],
        );
        await HttpOverrides.runZoned(
          () async {
            await tester.pumpWidget(_wrapWithApp(
              PropertyDetailsScreen(
                key: const ValueKey('real_image_details'),
                property: realImageProperty,
              ),
              userProvider: userProvider,
            ));
            await tester.pump();
            expect(find.byIcon(FeatherIcons.maximize2), findsOneWidget);
            await tester.tap(find.byIcon(FeatherIcons.maximize2));
            await tester.pumpAndSettle();
            expect(find.byType(FullScreenImageViewer), findsOneWidget);
            expect(find.text('1 / 1'), findsOneWidget);
            await tester.tap(find.byIcon(FeatherIcons.x));
            await tester.pumpAndSettle();
            expect(find.byType(FullScreenImageViewer), findsNothing);
          },
          createHttpClient: (_) => _MockPngHttpClient(),
        );

        // 3. Bookmark toggle fills icon when saved
        SharedPreferences.setMockInitialValues({'auth_token': 'tok'});
        bool isSavedRemote = true;
        final mockSavedClient = MockClient((request) async {
          if (request.url.path.endsWith('/is-saved')) {
            return http.Response(
              '{"data": {"is_saved": $isSavedRemote}}',
              200,
            );
          }
          if (request.url.path.endsWith('/unsave')) {
            isSavedRemote = false;
            return http.Response('{"message": "unsaved"}', 200);
          }
          isSavedRemote = true;
          return http.Response('{"message": "saved"}', 200);
        });
        await tester.pumpWidget(_wrapWithApp(
          PropertyDetailsScreen(
            key: const ValueKey('bookmark_toggle_details'),
            property: noImageProperty,
            savedPropertyService:
                SavedPropertyService(client: mockSavedClient),
          ),
          userProvider: userProvider,
        ));
        await tester.pump();
        await tester.pump();
        expect(find.byIcon(Icons.bookmark_rounded), findsOneWidget);
        expect(find.byIcon(FeatherIcons.bookmark), findsNothing);
        await tester.tap(find.byIcon(Icons.bookmark_rounded));
        await tester.pump();
        expect(find.byIcon(FeatherIcons.bookmark), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));

        await tester.pumpWidget(_wrapWithApp(const SizedBox.shrink()));
        await tester.pump();
        NotificationService().dispose();
        await tester.pump(const Duration(seconds: 4));
      },
    );

    testWidgets(
      'CustomLoadingIndicator and CustomLoadingSpinner render without white padding',
      (tester) async {
        await tester.pumpWidget(_wrapWithApp(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomLoadingIndicator(),
              CustomLoadingSpinner(size: 36),
            ],
          ),
        ));
        await tester.pump();
        expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
        expect(
          find.descendant(
            of: find.byType(CustomLoadingIndicator),
            matching: find.byType(Container),
          ),
          findsNothing,
        );
        expect(
          tester.getSize(find.byType(CustomLoadingIndicator).first),
          const Size(28, 28),
        );
        expect(
          tester.getSize(find.byType(CustomLoadingSpinner)),
          const Size(36, 36),
        );
      },
    );

    testWidgets(
      'SearchBarWidget, SearchScreen, and FilterBottomSheet support debouncing, auto-suggest, and initial filter persistence',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.reset());

        // 1. SearchBarWidget debounces input cleanly
        final barController = TextEditingController();
        addTearDown(barController.dispose);
        final debouncedQueries = <String>[];
        await tester.pumpWidget(_wrapWithApp(
          Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: SearchBarWidget(
                hintText: 'Search...',
                controller: barController,
                showFilterIcon: true,
                hasActiveFilters: true,
                activeFilterCount: 2,
                debounceDuration: const Duration(milliseconds: 200),
                onDebouncedChanged: debouncedQueries.add,
              ),
            ),
          ),
        ));
        expect(find.text('2'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'l');
        await tester.pump(const Duration(milliseconds: 100));
        await tester.enterText(find.byType(TextField), 'le');
        await tester.pump(const Duration(milliseconds: 100));
        await tester.enterText(find.byType(TextField), 'lekki');
        await tester.pump(const Duration(milliseconds: 50));
        expect(debouncedQueries, isEmpty);
        await tester.pump(const Duration(milliseconds: 200));
        expect(debouncedQueries, ['lekki']);

        // 2. SearchScreen shows instant + remote debounced suggestions & debounces search
        SharedPreferences.setMockInitialValues({'auth_token': 'tok'});
        int suggestCalls = 0;
        int searchCalls = 0;
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/properties/suggestions')) {
            suggestCalls++;
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': [
                  {'text': 'Lekki Conservation Duplex', 'category': 'listing'},
                ],
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/properties')) {
            searchCalls++;
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': [
                  {
                    'property_id': '88',
                    'agent_id': '9',
                    'title': 'Lekki Conservation Duplex',
                    'location': 'Lekki Phase 1',
                    'type': 'House',
                    'listing_type': 'For Rent',
                    'price': 5500000,
                    'beds': 4,
                    'baths': 4,
                    'sqft': 2400,
                    'description': 'Clean duplex',
                    'images': [],
                  }
                ],
                'pagination': {
                  'current_page': 1,
                  'last_page': 1,
                  'total': 1,
                },
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });
        final propertyService = PropertyService(client: mockClient);

        await tester.pumpWidget(_wrapWithApp(
          SearchScreen(propertyService: propertyService),
        ));
        await tester.pump();

        expect(find.text('Popular neighborhoods'), findsOneWidget);
        expect(find.text('Browse by property type'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'lek');
        await tester.pump();
        expect(searchCalls, 0);
        // Instant local suggestion match for 'lek'
        expect(find.text('Area'), findsOneWidget);

        // Tier 1 suggestion debounce (160ms) fires before full search (380ms)
        await tester.pump(const Duration(milliseconds: 180));
        expect(suggestCalls, 1);
        expect(searchCalls, 0);
        expect(find.text('Listing'), findsOneWidget);

        // Tier 2 full search debounce completes
        await tester.pump(const Duration(milliseconds: 220));
        await tester.pump();
        expect(searchCalls, 1);
        expect(find.text('1 found'), findsOneWidget);
        expect(find.text('Lekki Conservation Duplex'), findsOneWidget);

        // 3. FilterBottomSheet pre-populates initialFilters
        Map<String, dynamic>? updatedFilters;
        await tester.pumpWidget(_wrapWithApp(
          Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  updatedFilters = await showModalBottomSheet<Map<String, dynamic>>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const FilterBottomSheet(
                      initialFilters: {
                        'transactionType': 'For Sale',
                        'propertyType': 'Land',
                      },
                    ),
                  );
                },
                child: const Text('Reopen Filters'),
              ),
            ),
          ),
        ));
        await tester.tap(find.text('Reopen Filters'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Apply Filters'));
        await tester.pumpAndSettle();
        expect(updatedFilters?['transactionType'], 'For Sale');
        expect(updatedFilters?['propertyType'], 'Land');
      },
    );

    testWidgets(
      'AgentListedPropertyTile renders responsive 50/50 split wide card on 320px and 768px without overflows',
      (tester) async {
        final sample = _sampleProperty().copyWith(images: <String>[]);

        for (final width in [320.0, 768.0]) {
          tester.view.physicalSize = Size(width, 844);
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(_wrapWithApp(
            Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: AgentListedPropertyTile(property: sample),
              ),
            ),
          ));
          await tester.pump();
          expect(tester.takeException(), isNull);

          final tileSize =
              tester.getSize(find.byType(AgentListedPropertyTile));
          final imageSize = tester.getSize(find.byType(AppNetworkImage));
          expect(tileSize.width, width - 32);
          expect(imageSize.width, closeTo(tileSize.width * 0.5, 1.0));
          expect(imageSize.height, closeTo(tileSize.height, 1.0));
          expect(tileSize.width, greaterThan(tileSize.height * 2));
        }

        tester.view.reset();
      },
    );

    testWidgets(
      'TimePickerWidget groups slots by period and renders cleanly across 320px and 768px',
      (tester) async {
        final futureDate = DateTime.now().add(const Duration(days: 5));
        TimeOfDay? pickedTime;

        for (final width in [320.0, 768.0]) {
          pickedTime = null;
          tester.view.physicalSize = Size(width, 844);
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(_wrapWithApp(
            Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: TimePickerWidget(
                  key: ValueKey(width),
                  selectedDate: futureDate,
                  onTimeSelected: (t) => pickedTime = t,
                ),
              ),
            ),
          ));
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('Morning'), findsOneWidget);
          expect(find.text('Afternoon'), findsOneWidget);
          expect(find.text('Evening'), findsOneWidget);
          expect(find.textContaining('11 slots open'), findsOneWidget);

          await tester.tap(find.text('2:00 PM'));
          await tester.pump();
          expect(pickedTime, const TimeOfDay(hour: 14, minute: 0));
          expect(find.byIcon(FeatherIcons.check), findsOneWidget);
        }

        tester.view.reset();
      },
    );

    testWidgets(
      'NotificationService optimizes streams/read updates and NotificationsScreen renders colored icons per type',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.reset());

        final nowIso = DateTime.now().toIso8601String();
        int listFetchCount = 0;
        int markReadCalls = 0;
        int markAllCalls = 0;

        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/notifications') &&
              request.method == 'GET') {
            listFetchCount++;
            return http.Response(
              jsonEncode({
                'current_page': 1,
                'last_page': 1,
                'unread_count': 3,
                'data': [
                  {
                    'id': '1',
                    'receiver_id': '10',
                    'receiver_type': 'user',
                    'type': 'booking_confirmed',
                    'title': 'Booking Confirmed',
                    'body': 'Your inspection is confirmed.',
                    'data': {},
                    'is_read': false,
                    'created_at': nowIso,
                    'updated_at': nowIso,
                  },
                  {
                    'id': '2',
                    'receiver_id': '10',
                    'receiver_type': 'user',
                    'type': 'inspection_cancelled',
                    'title': 'Inspection Cancelled',
                    'body': 'The agent rescheduled this visit.',
                    'data': {},
                    'is_read': false,
                    'created_at': nowIso,
                    'updated_at': nowIso,
                  },
                  {
                    'id': '3',
                    'receiver_id': '10',
                    'receiver_type': 'user',
                    'type': 'chat',
                    'title': 'New Message',
                    'body': 'Let us meet at 2pm.',
                    'data': {},
                    'is_read': false,
                    'created_at': nowIso,
                    'updated_at': nowIso,
                  },
                  {
                    'id': '4',
                    'receiver_id': '10',
                    'receiver_type': 'user',
                    'type': 'new_listing',
                    'title': 'New Listing Nearby',
                    'body': '3 Bed Flat in Lekki Phase 1.',
                    'data': {},
                    'is_read': true,
                    'created_at': nowIso,
                    'updated_at': nowIso,
                  },
                ],
              }),
              200,
            );
          }
          if (request.url.path.contains('/mark-as-read')) {
            markReadCalls++;
            return http.Response(
              '{"message": "Notification marked as read.", "unread_count": 2}',
              200,
            );
          }
          if (request.url.path.endsWith('/mark-all-as-read')) {
            markAllCalls++;
            return http.Response(
              '{"message": "All notifications marked as read.", "unread_count": 0}',
              200,
            );
          }
          return http.Response('{"unread_count": 3}', 200);
        });

        final notifService = NotificationService.withClient(mockClient);
        addTearDown(notifService.dispose);

        await tester.pumpWidget(_wrapWithApp(
          NotificationsScreen(
            notificationService: notifService,
            authToken: 'test_token',
          ),
        ));
        await tester.pump();
        await tester.pump();

        expect(listFetchCount, 1);
        expect(find.text('3 unread'), findsOneWidget);
        expect(find.text('Mark all read'), findsOneWidget);
        expect(find.text('Booking Confirmed'), findsOneWidget);
        expect(find.text('Inspection Cancelled'), findsOneWidget);
        expect(find.text('New Message'), findsOneWidget);
        expect(find.text('New Listing Nearby'), findsOneWidget);

        // Verify colored icons match their distinct semantic colors
        final checkIcon = tester.widget<Icon>(
          find.byIcon(FeatherIcons.checkCircle),
        );
        final cancelIcon = tester.widget<Icon>(
          find.byIcon(FeatherIcons.xCircle),
        );
        final chatIcon = tester.widget<Icon>(
          find.byIcon(FeatherIcons.messageCircle),
        );
        final listingIcon = tester.widget<Icon>(
          find.byIcon(FeatherIcons.home),
        );
        expect(checkIcon.color, AppColors.success);
        expect(cancelIcon.color, AppColors.danger);
        expect(chatIcon.color, AppColors.info);
        expect(listingIcon.color, const Color(0xFF7C3AED));

        // Tapping an unread notification updates optimistically without extra list fetch
        await tester.tap(find.text('Booking Confirmed'));
        await tester.pump();
        expect(markReadCalls, 1);
        expect(listFetchCount, 1);
        expect(find.text('2 unread'), findsOneWidget);

        // Tapping Mark all read clears unread count without re-fetching list
        await tester.tap(find.text('Mark all read'));
        await tester.pump();
        expect(markAllCalls, 1);
        expect(listFetchCount, 1);
        expect(find.text('Mark all read'), findsNothing);

        // Ensure NotificationModel handles null timestamps safely
        final fallbackModel = NotificationModel.fromJson({
          'id': '99',
          'type': 'payment_successful',
          'title': 'Paid',
          'body': 'Payment settled.',
          'is_read': 1,
        });
        expect(fallbackModel.isRead, isTrue);
        expect(fallbackModel.copyWith(isRead: false).isRead, isFalse);

        // Dispose service timers before tearDown
        await tester.pumpWidget(_wrapWithApp(const SizedBox.shrink()));
        await tester.pump();
        notifService.dispose();
      },
    );

    testWidgets(
      'BVN/NIN pipeline filters null payloads, navigates to status, retries cleanly, and BookingService fails fast on 4xx',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.reset());

        SharedPreferences.setMockInitialValues({'auth_token': 'tok'});

        // 1. Verify BvnService & NinService omit empty optional fields and parse errors
        Map<String, dynamic>? capturedBvnBody;
        final bvnMockClient = MockClient((request) async {
          if (request.url.path.endsWith('/verify/check/bvn')) {
            return http.Response('{"has_verification": false}', 200);
          }
          if (request.url.path.endsWith('/verify/bvn')) {
            capturedBvnBody =
                jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              '{"verification_id": "bvn-uuid-1", "status": "pending"}',
              200,
            );
          }
          if (request.url.path.endsWith('/verify/status/bvn-uuid-1')) {
            return http.Response(
              '{"verification_id": "bvn-uuid-1", "type": "bvn", "status": "failed", "message": "Name mismatch."}',
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final bvnService = BvnService(client: bvnMockClient);
        addTearDown(bvnService.dispose);

        final initRes = await bvnService.verifyBvn(
          bvn: '12345678901',
          firstname: 'Oka',
          lastname: 'Ogbale',
          dob: null,
          phone: '',
        );
        expect(initRes['verification_id'], 'bvn-uuid-1');
        expect(capturedBvnBody?.containsKey('dob'), isFalse);
        expect(capturedBvnBody?.containsKey('phone'), isFalse);

        // 2. BvnStatusScreen failed -> Retry replaces onto BvnVerificationScreen cleanly
        await tester.pumpWidget(_wrapWithApp(
          BvnStatusScreen(
            verificationId: 'bvn-uuid-1',
            bvnService: bvnService,
            enableRealtime: false,
          ),
        ));
        await tester.pump();
        await tester.pump();

        expect(find.text('Name mismatch.'), findsOneWidget);
        expect(find.text('Retry Verification'), findsOneWidget);
        await tester.tap(find.text('Retry Verification'));
        await tester.pumpAndSettle();
        expect(find.text('BVN Verification'), findsOneWidget);
        expect(find.text('11-Digit BVN'), findsOneWidget);

        // 3. NinStatusScreen works cleanly even without dotenv or user ID
        final ninMockClient = MockClient((request) async {
          if (request.url.path.endsWith('/verify/status/nin-uuid-1')) {
            return http.Response(
              '{"verification_id": "nin-uuid-1", "type": "nin", "status": "verified", "message": "NIN verified!"}',
              200,
            );
          }
          return http.Response('{}', 200);
        });
        final ninService = NinService(client: ninMockClient);
        addTearDown(ninService.dispose);

        await tester.pumpWidget(
          ChangeNotifierProvider<UserProvider>.value(
            value: UserProvider(),
            child: MaterialApp(
              key: const ValueKey('nin_status_app'),
              theme: AppTheme.lightTheme,
              home: NinStatusScreen(
                verificationId: 'nin-uuid-1',
                ninService: ninService,
                enableRealtime: false,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('NIN verified!'), findsOneWidget);
        expect(find.text('Done'), findsOneWidget);

        // 4. BookingService fails fast (single attempt) on permanent 400 errors
        int paystackAttempts = 0;
        final bookingMockClient = MockClient((request) async {
          if (request.url.path.endsWith('/paystack/initialize')) {
            paystackAttempts++;
            return http.Response('{"message": "Invalid email supplied"}', 400);
          }
          if (request.url.path.endsWith('/bookings/finalize')) {
            return http.Response(
              '{"message": "Booking finalized successfully."}',
              201,
            );
          }
          return http.Response('{}', 200);
        });

        final bookingService = BookingService(client: bookingMockClient);
        addTearDown(bookingService.dispose);

        await expectLater(
          () => bookingService.initializePaystackTransaction(
            1700,
            'bad@example.com',
            const {},
          ),
          throwsA(isA<Exception>()),
        );
        expect(paystackAttempts, 1);

        final finalized = await bookingService.finalizeBooking(
          agentId: 9,
          paystackReference: 'ref_123',
          inspectionDate: '2027-01-15',
          inspectionTime: '10:00',
          amount: 1000,
          paymentMethod: 'Paystack',
        );
        expect(finalized['message'], 'Booking finalized successfully.');
      },
    );

    testWidgets(
      'SplashScreen, OnboardingScreen, LoginScreen, SignupScreen, and EmailVerificationScreen run fast without permission gates',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.reset());

        // 1. SplashScreen (logged out, new user) -> OnboardingScreen cleanly without blocking
        SharedPreferences.setMockInitialValues({'onboarded_user': false});
        await tester.pumpWidget(_wrapWithApp(const SplashScreen()));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.text('Get Started'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2. OnboardingScreen responsive on 320px and 768px
        for (final width in [320.0, 768.0]) {
          tester.view.physicalSize = Size(width, 844);
          await tester.pumpWidget(
            MaterialApp(
              key: ValueKey('onboarding_$width'),
              theme: AppTheme.lightTheme,
              home: const OnboardingScreen(),
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('Get Started'), findsOneWidget);
        }
        tester.view.physicalSize = const Size(390, 844);

        // 3. SplashScreen (logged in) hydrates cached profile immediately and enters home callback
        SharedPreferences.setMockInitialValues({
          'auth_token': 'cached_tok',
          'onboarded_user': false,
          'cached_user_profile': jsonEncode({
            'id': 10,
            'first_name': 'Oka',
            'last_name': 'Ogbale',
            'email': 'oka@example.com',
          }),
        });
        bool splashAuthenticated = false;
        final splashProvider = UserProvider();
        await tester.pumpWidget(
          ChangeNotifierProvider<UserProvider>.value(
            value: splashProvider,
            child: MaterialApp(
              key: const ValueKey('splash_logged_in'),
              theme: AppTheme.lightTheme,
              home: SplashScreen(
                authService: UserAuthService(
                  client: MockClient((_) async => http.Response('{}', 500)),
                ),
                onAuthenticated: () => splashAuthenticated = true,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(splashAuthenticated, isTrue);
        expect(splashProvider.user?['first_name'], 'Oka');

        // 4. LoginScreen shows clear inline error for password mismatch & account not found, then succeeds fast
        SharedPreferences.setMockInitialValues({});
        int loginCallCount = 0;
        final loginMockClient = MockClient((request) async {
          loginCallCount++;
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          if (payload['email'] == 'missing@example.com') {
            return http.Response(
              '{"error": "No account found with this email address.", "error_code": "account_not_found"}',
              404,
            );
          }
          if (payload['password'] == 'wrongpass') {
            return http.Response(
              '{"error": "Password did not match.", "error_code": "incorrect_password"}',
              401,
            );
          }
          return http.Response(
            jsonEncode({
              'status': 'success',
              'token': 'fresh_token_123',
              'user': {
                'id': 10,
                'first_name': 'Oka',
                'last_name': 'Ogbale',
                'email': 'oka@example.com',
              },
            }),
            200,
          );
        });

        bool loggedInCallback = false;
        final loginProvider = UserProvider();
        await tester.pumpWidget(
          ChangeNotifierProvider<UserProvider>.value(
            value: loginProvider,
            child: MaterialApp(
              key: const ValueKey('login_test_app'),
              theme: AppTheme.lightTheme,
              home: LoginScreen(
                authService: UserAuthService(client: loginMockClient),
                onAuthenticated: () => loggedInCallback = true,
              ),
            ),
          ),
        );
        await tester.pump();

        // Password mismatch case -> inline error + reset shortcut
        await tester.enterText(
            find.byType(TextFormField).at(0), 'oka@example.com');
        await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();
        expect(find.text('Password did not match.'), findsOneWidget);
        expect(find.textContaining('Reset password instead'), findsOneWidget);

        // Missing account case -> inline error
        await tester.enterText(
            find.byType(TextFormField).at(0), 'missing@example.com');
        await tester.enterText(find.byType(TextFormField).at(1), 'Pass1234!');
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();
        expect(
          find.text('No account found with this email address.'),
          findsOneWidget,
        );

        // Valid login -> hydrates UserProvider directly without fetchUserData roundtrip
        await tester.enterText(
            find.byType(TextFormField).at(0), 'oka@example.com');
        await tester.enterText(find.byType(TextFormField).at(1), 'Pass1234!');
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();
        expect(loggedInCallback, isTrue);
        expect(loginCallCount, 3);
        expect(loginProvider.user?['email'], 'oka@example.com');

        // 5. SignupScreen presents Google-only creation flow without password fields
        await tester.pumpWidget(
          ChangeNotifierProvider<UserProvider>.value(
            value: UserProvider(),
            child: MaterialApp(
              key: const ValueKey('signup_test_app'),
              theme: AppTheme.lightTheme,
              home: const SignupScreen(),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Create Account'), findsOneWidget);
        expect(find.text('Continue with Google'), findsOneWidget);
        expect(find.text('No password needed'), findsNothing);
        expect(find.byType(TextFormField), findsNothing);
        expect(tester.takeException(), isNull);

        // 5b. New Google user routes to CompleteProfileTermsScreen (Phone + Address + Terms)
        SharedPreferences.setMockInitialValues({});
        final googleNewProvider = UserProvider();
        bool googleOnboardingFinished = false;
        String? recordedPhone;
        String? recordedArea;
        String? recordedTermsVersion;
        final googleMockClient = MockClient((request) async {
          if (request.url.path.endsWith('/google-auth')) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'token': 'google_jwt_123',
                'is_new_user': true,
                'needs_onboarding': true,
                'user': {
                  'id': 88,
                  'user_id': 654321,
                  'first_name': 'Chinedu',
                  'last_name': 'Eze',
                  'full_name': 'Chinedu Eze',
                  'email': 'chinedu@gmail.com',
                  'phone': '',
                  'area': null,
                  'agreed_to_terms_version': null,
                },
              }),
              201,
            );
          }
          if (request.url.path.endsWith('/complete-onboarding')) {
            final payload = jsonDecode(request.body) as Map<String, dynamic>;
            recordedPhone = payload['phone']?.toString();
            recordedArea = payload['area']?.toString();
            recordedTermsVersion = payload['terms_version']?.toString();
            return http.Response(
              jsonEncode({
                'status': 'success',
                'needs_onboarding': false,
                'user': {
                  'id': 88,
                  'user_id': 654321,
                  'first_name': 'Chinedu',
                  'last_name': 'Eze',
                  'full_name': 'Chinedu Eze',
                  'email': 'chinedu@gmail.com',
                  'phone': recordedPhone,
                  'area': recordedArea,
                  'agreed_to_terms_version': recordedTermsVersion,
                },
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        await tester.pumpWidget(
          ChangeNotifierProvider<UserProvider>.value(
            value: googleNewProvider,
            child: MaterialApp(
              key: const ValueKey('google_signup_flow_app'),
              theme: AppTheme.lightTheme,
              home: SignupScreen(
                authService: UserAuthService(client: googleMockClient),
                googleAuthService: GoogleAuthService(
                  idTokenFetcher: () async => 'mock_google_id_token',
                ),
                onAuthenticated: () => googleOnboardingFinished = true,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Continue with Google'));
        await tester.pumpAndSettle();

        expect(find.byType(CompleteProfileTermsScreen), findsOneWidget);
        expect(find.text('chinedu@gmail.com'), findsOneWidget);

        // Enter manual phone + street address + pick state + accept terms
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Phone Number'),
          '8012345678',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Street / Area Address'),
          '14 Admiralty Way, Lekki Phase 1',
        );
        await tester.tap(find.widgetWithText(TextFormField, 'State / City'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.widgetWithText(
            TextFormField,
            'Search e.g. Lagos, Abuja, Rivers...',
          ),
          'Lagos',
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find
              .descendant(
                of: find.byType(ListTile),
                matching: find.text('Lagos'),
              )
              .first,
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byType(Checkbox));
        await tester.tap(find.byType(Checkbox));
        await tester.pump();
        await tester.ensureVisible(find.text('Agree & Continue'));
        await tester.tap(find.text('Agree & Continue'));
        await tester.pumpAndSettle();

        expect(recordedPhone, '+2348012345678');
        expect(recordedArea, '14 Admiralty Way, Lekki Phase 1, Lagos');
        expect(recordedTermsVersion, '1.0');
        expect(googleOnboardingFinished, isTrue);
        expect(googleNewProvider.user?['phone'], '+2348012345678');

        // 5c. Returning Google user on LoginScreen skips setup screen directly
        bool returningGoogleDone = false;
        final returningGoogleClient = MockClient((request) async {
          if (request.url.path.endsWith('/google-auth')) {
            return http.Response(
              jsonEncode({
                'status': 'success',
                'token': 'google_jwt_returning',
                'is_new_user': false,
                'needs_onboarding': false,
                'user': {
                  'id': 89,
                  'first_name': 'Ngozi',
                  'last_name': 'Ade',
                  'email': 'ngozi@gmail.com',
                  'phone': '+2348099988877',
                  'area': 'Abuja',
                  'agreed_to_terms_version': '1.0',
                },
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });
        await tester.pumpWidget(
          ChangeNotifierProvider<UserProvider>.value(
            value: UserProvider(),
            child: MaterialApp(
              key: const ValueKey('google_login_returning_app'),
              theme: AppTheme.lightTheme,
              home: LoginScreen(
                authService: UserAuthService(client: returningGoogleClient),
                googleAuthService: GoogleAuthService(
                  idTokenFetcher: () async => 'mock_google_id_token_2',
                ),
                onAuthenticated: () => returningGoogleDone = true,
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text('Continue with Google'));
        await tester.pumpAndSettle();
        expect(returningGoogleDone, isTrue);

        // 6. EmailVerificationScreen supports 4-digit paste & fast auto-login
        SharedPreferences.setMockInitialValues({});
        final otpMockClient = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'status': 'success',
              'message': 'Email verified successfully',
              'token': 'verified_jwt',
              'user': {
                'id': 22,
                'first_name': 'Ada',
                'last_name': 'Obi',
                'email': 'ada@example.com',
              },
            }),
            200,
          );
        });
        bool emailVerifiedDone = false;
        final otpProvider = UserProvider();
        await tester.pumpWidget(
          ChangeNotifierProvider<UserProvider>.value(
            value: otpProvider,
            child: MaterialApp(
              key: const ValueKey('otp_verify_app'),
              theme: AppTheme.lightTheme,
              home: EmailVerificationScreen(
                email: 'ada@example.com',
                verificationService:
                    EmailVerificationService(client: otpMockClient),
                onAuthenticated: () => emailVerifiedDone = true,
              ),
            ),
          ),
        );
        await tester.pump();

        // Confirm all 4 OTP boxes render as exact 1:1 squares
        for (int i = 0; i < 4; i++) {
          final otpSize = tester.getSize(find.byType(TextField).at(i));
          expect(otpSize.width, closeTo(otpSize.height, 0.5));
        }

        await tester.enterText(find.byType(TextField).first, '4829');
        await tester.pumpAndSettle();
        expect(emailVerifiedDone, isTrue);
        expect(otpProvider.user?['first_name'], 'Ada');
      },
    );

    testWidgets(
      'MapAgentPreviewCard shows agent property count across 320px and 768px without overflow',
      (tester) async {
        addTearDown(() => tester.view.resetPhysicalSize());
        addTearDown(() => tester.view.resetDevicePixelRatio());
        tester.view.devicePixelRatio = 1.0;

        for (final width in [320.0, 768.0]) {
          tester.view.physicalSize = Size(width, 800);
          await tester.pumpWidget(_wrapWithApp(
            Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: MapAgentPreviewCard(
                  agent: const Agent(
                    id: 10,
                    agentId: '777888',
                    firstName: 'Adaeze',
                    lastName: 'Nwachukwu',
                    area: 'Lekki Phase 1, Lagos',
                    averageRating: 4.8,
                    totalReviews: 14,
                    experienceYears: 5,
                    bookingFees: 15000,
                    isLicensed: true,
                    propertiesCount: 6,
                  ),
                  onClose: () {},
                  onViewProfile: () {},
                  onChat: () {},
                ),
              ),
            ),
          ));
          await tester.pump();
          expect(tester.takeException(), isNull);
          expect(find.text('6 properties listed'), findsOneWidget);
          expect(find.byIcon(FeatherIcons.home), findsOneWidget);
        }

        // Singular property count
        tester.view.physicalSize = const Size(360, 800);
        await tester.pumpWidget(_wrapWithApp(
          Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: MapAgentPreviewCard(
                agent: const Agent(
                  id: 11,
                  agentId: '777889',
                  firstName: 'Tunde',
                  lastName: 'Bakare',
                  propertiesCount: 1,
                ),
                onClose: () {},
                onViewProfile: () {},
              ),
            ),
          ),
        ));
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('1 property listed'), findsOneWidget);

        // Zero property count + fallback fetch when propertiesCount is null
        SharedPreferences.setMockInitialValues({'auth_token': 'tok'});
        final fallbackService = PropertyService(
          client: MockClient((request) async {
            if (request.url.path.contains('/agents/777890/properties')) {
              return http.Response(
                jsonEncode({
                  'status': 'success',
                  'data': [],
                  'pagination': {
                    'current_page': 1,
                    'last_page': 1,
                    'total': 0,
                  },
                }),
                200,
              );
            }
            return http.Response('{}', 200);
          }),
        );
        await tester.pumpWidget(_wrapWithApp(
          Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: MapAgentPreviewCard(
                agent: const Agent(
                  id: 12,
                  agentId: '777890',
                  firstName: 'Chika',
                  lastName: 'Nwosu',
                ),
                propertyService: fallbackService,
                onClose: () {},
                onViewProfile: () {},
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('No properties listed'), findsOneWidget);
      },
    );

    testWidgets(
      'PropertyDetailsScreen tracks view once using canonical propertyId instead of numeric id',
      (tester) async {
        final trackingService = _RecordingPropertyTrackingService();
        final sample = Property.fromJson({
          'id': 1,
          'property_id': '609348',
          'agent_id': 9001,
          'title': 'Waterfront Villa',
          'type': 'Duplex',
          'location': 'Lekki Phase 1',
          'listing_type': 'For Sale',
          'price': 95000000,
          'beds': 4,
          'baths': 4,
          'sqft': 3000,
          'description': 'Luxury residence.',
          'inspection_fee': 5000,
          'status': 'Active',
          'images': const <String>[],
          'is_featured': false,
          'is_verified': true,
          'agent': {
            'id': 1,
            'agent_id': '9001',
            'first_name': 'Jane',
            'last_name': 'Doe',
          },
        });

        await tester.pumpWidget(
          _wrapWithApp(
            PropertyDetailsScreen(
              property: sample,
              trackingService: trackingService,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(trackingService.trackedViewIds, ['609348']);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'UserAuthService.logout forwards stored fcm_token and iOS push guard returns authorized off-iOS',
      () async {
        SharedPreferences.setMockInitialValues({
          'auth_token': 'test-bearer-token',
          'fcm_token': 'device-fcm-token-123',
        });

        Map<String, dynamic>? capturedBody;
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/logout')) {
            capturedBody = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(jsonEncode({'status': 'success'}), 200);
          }
          return http.Response('{}', 404);
        });

        final authService = UserAuthService(client: mockClient);
        await authService.logout();

        expect(capturedBody, {'fcm_token': 'device-fcm-token-123'});
        expect(
          await FirebaseMessagingService.getIOSAuthorizationStatus(),
          AuthorizationStatus.authorized,
        );
        expect(
          await FirebaseMessagingService.requestIOSPushPermissionAndSync(),
          AuthorizationStatus.authorized,
        );
      },
    );

    testWidgets(
      'PaymentWebViewScreen cancels directly from X button without showing a modal and detects cancel URLs',
      (tester) async {
        expect(
          PaymentWebViewScreen.isCancelUrl('https://checkout.paystack.com/?status=cancelled'),
          isTrue,
        );
        expect(
          PaymentWebViewScreen.isCancelUrl('https://example.com/callback?status=abandoned'),
          isTrue,
        );
        expect(
          PaymentWebViewScreen.isCancelUrl('https://standard.paystack.co/close'),
          isFalse,
        );

        int cancelCalls = 0;
        await tester.pumpWidget(
          _wrapWithApp(
            Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PaymentWebViewScreen(
                          authorizationUrl: '',
                          reference: 'REF_BOOK_1',
                          onPaymentDetected: () {},
                          onCancel: () => cancelCalls++,
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Checkout'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Checkout'));
        await tester.pumpAndSettle();

        expect(find.byType(PaymentWebViewScreen), findsOneWidget);
        await tester.tap(find.byIcon(FeatherIcons.x));
        await tester.pumpAndSettle();

        expect(cancelCalls, 1);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(PaymentWebViewScreen), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

class _RecordingPropertyTrackingService extends PropertyTrackingService {
  final List<String> trackedViewIds = [];

  @override
  Future<Map<String, dynamic>> incrementViewCount(String propertyId) async {
    trackedViewIds.add(propertyId);
    return {
      'success': true,
      'data': {'property_id': propertyId, 'view_count': 1},
    };
  }
}

class _MockPngHttpClient implements HttpClient {
  static final List<int> _transparentPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  );

  @override
  bool autoUncompress = true;
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 15);
  @override
  int? maxConnectionsPerHost;
  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      openUrl('GET', url);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    if (url.path.endsWith('.jpg')) {
      return _MockPngHttpRequest(_transparentPng, 200);
    }
    if (url.path.contains('/properties/')) {
      return _MockPngHttpRequest(
        utf8.encode('{"is_saved": true, "saved": true, "message": "ok"}'),
        200,
      );
    }
    return _MockPngHttpRequest(utf8.encode('{}'), 400);
  }

  @override
  Future<HttpClientRequest> postUrl(Uri url) async => openUrl('POST', url);

  @override
  Future<HttpClientRequest> deleteUrl(Uri url) async => openUrl('DELETE', url);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockPngHttpRequest implements HttpClientRequest {
  final List<int> _bytes;
  final int _statusCode;
  final HttpHeaders _headers = _MockHttpHeaders();

  _MockPngHttpRequest(this._bytes, [this._statusCode = 200]);

  @override
  HttpHeaders get headers => _headers;

  @override
  Future<HttpClientResponse> close() async =>
      _MockPngHttpResponse(_bytes, _statusCode);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockPngHttpResponse extends Stream<List<int>>
    implements HttpClientResponse {
  final List<int> _bytes;
  final int _statusCode;
  _MockPngHttpResponse(this._bytes, [this._statusCode = 200]);

  @override
  int get statusCode => _statusCode;

  @override
  int get contentLength => _bytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

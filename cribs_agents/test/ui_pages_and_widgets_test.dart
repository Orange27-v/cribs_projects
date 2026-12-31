import 'dart:convert';

import 'package:cribs_agents/app.dart';
import 'package:cribs_agents/core/constants/map_constants.dart';
import 'package:cribs_agents/core/theme/app_theme.dart';
import 'package:cribs_agents/models/agent.dart' as card_agent;
import 'package:cribs_agents/models/agent_plan.dart';
import 'package:cribs_agents/models/follower.dart';
import 'package:cribs_agents/models/lead.dart';
import 'package:cribs_agents/models/property.dart';
import 'package:cribs_agents/provider/agent_provider.dart';
import 'package:cribs_agents/screens/account/account_verification.dart';
import 'package:cribs_agents/screens/account/bvn_verification_screen.dart';
import 'package:cribs_agents/screens/account/change_password_screen.dart';
import 'package:cribs_agents/screens/account/edit_profile_screen.dart';
import 'package:cribs_agents/screens/account/nin_screens/nin_verification_details_screen.dart';
import 'package:cribs_agents/screens/account/nin_screens/vnin_verification_screen.dart';
import 'package:cribs_agents/screens/account/privacy_security_screen.dart';
import 'package:cribs_agents/screens/account/widgets/bvn_status_widget.dart';
import 'package:cribs_agents/screens/account/widgets/nin_status_widget.dart';
import 'package:cribs_agents/screens/account/widgets/vnin_status_widget.dart';
import 'package:cribs_agents/screens/auth/complete_agent_profile_terms_screen.dart';
import 'package:cribs_agents/screens/auth/forgot_password_screen.dart';
import 'package:cribs_agents/screens/auth/login_screen.dart';
import 'package:cribs_agents/screens/auth/new_password_screen.dart';
import 'package:cribs_agents/screens/auth/signup_screen.dart';
import 'package:cribs_agents/screens/leads/components/follower_card.dart';
import 'package:cribs_agents/screens/leads/components/lead_card.dart';
import 'package:cribs_agents/screens/leads/leads_screen.dart';
import 'package:cribs_agents/screens/no_internet/no_internet_screen.dart';
import 'package:cribs_agents/screens/onboarding/onboarding_screen.dart';
import 'package:cribs_agents/screens/plans/billing_status_screen.dart';
import 'package:cribs_agents/screens/plans/plans_screen.dart';
import 'package:cribs_agents/screens/plans/widget/plan_card.dart';
import 'package:cribs_agents/screens/profile/profile_screen.dart';
import 'package:cribs_agents/screens/properties/add_property_screen.dart';
import 'package:cribs_agents/screens/properties/components/property_card.dart';
import 'package:cribs_agents/screens/properties/components/property_form_sections.dart';
import 'package:cribs_agents/screens/properties/edit_property_screen.dart';
import 'package:cribs_agents/screens/properties/properties_screen.dart';
import 'package:cribs_agents/screens/properties/view_property_screen.dart';
import 'package:cribs_agents/screens/review/report_screen.dart';
import 'package:cribs_agents/screens/review/review_screen.dart';
import 'package:cribs_agents/screens/schedule/schedule_card.dart';
import 'package:cribs_agents/screens/schedule/schedule_screen.dart';
import 'package:cribs_agents/screens/splash/splash_screen.dart';
import 'package:cribs_agents/screens/agents/map_home_screen.dart';
import 'package:cribs_agents/screens/agents/user_widgets/agent_card.dart';
import 'package:cribs_agents/screens/dashboard/dashboard_screen.dart';
import 'package:cribs_agents/screens/deposit/deposit_payment_webview.dart';
import 'package:cribs_agents/screens/deposit/deposit_screen.dart';
import 'package:cribs_agents/screens/map/map_screen.dart';
import 'package:cribs_agents/screens/map/user_info_popup.dart';
import 'package:cribs_agents/screens/map/user_marker_bitmap.dart';
import 'package:cribs_agents/screens/set_rate/set_rate_screen.dart';
import 'package:cribs_agents/screens/transactions/transaction_details_screen.dart';
import 'package:cribs_agents/screens/transactions/transactions_screen.dart';
import 'package:cribs_agents/screens/withdrawal/withdrawal_screen.dart';
import 'package:cribs_agents/services/agent_profile_service.dart';
import 'package:cribs_agents/services/agent_review_service.dart';
import 'package:cribs_agents/services/agent_stats_service.dart';
import 'package:cribs_agents/services/auth_service.dart';
import 'package:cribs_agents/services/firebase_messaging_service.dart';
import 'package:cribs_agents/services/google_auth_service.dart';
import 'package:cribs_agents/services/leads_service.dart';
import 'package:cribs_agents/services/legal_service.dart';
import 'package:cribs_agents/services/map_service.dart';
import 'package:cribs_agents/features/chat/widgets/agent_chat_input_bar.dart';
import 'package:cribs_agents/features/chat/widgets/agent_message_bubble.dart';
import 'package:cribs_agents/features/chat/widgets/agent_property_message_card.dart';
import 'package:cribs_agents/screens/chat/chat_list_screen.dart';
import 'package:cribs_agents/screens/chat/conversation.dart';
import 'package:cribs_agents/services/chat_service.dart';
import 'package:cribs_agents/services/plan_service.dart';
import 'package:cribs_agents/services/property_service.dart';
import 'package:cribs_agents/services/rate_service.dart';
import 'package:cribs_agents/services/wallet_service.dart';
import 'package:cribs_agents/services/withdrawal_service.dart';
import 'package:cribs_agents/widgets/app_header_bar.dart';
import 'package:cribs_agents/widgets/currency_input_well.dart';
import 'package:cribs_agents/widgets/segmented_pill_bar.dart';
import 'package:cribs_agents/widgets/settings_kit.dart';
import 'package:cribs_agents/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthService extends AuthService {
  @override
  Future<Map<String, dynamic>> loginWithGoogle({
    required String idToken,
    String? fcmToken,
    String? platform,
  }) async {
    return {
      'status': 'success',
      'token': 'fake-token',
      'needs_onboarding': true,
      'user': {
        'id': '9',
        'agent_id': '048291',
        'first_name': 'Ada',
        'last_name': 'Agent',
        'email': 'ada@cribsarena.com',
        'phone': '',
        'area': '',
        'role': '',
      },
    };
  }

  @override
  Future<Map<String, dynamic>> fetchUserData() async {
    return {
      'data': {
        'id': 9,
        'agent_id': 9001,
        'first_name': 'Ada',
        'last_name': 'Agent',
        'email': 'ada@cribsarena.com',
        'phone': '+2348012345678',
        'area': 'Lekki, Lagos',
        'role': 'Agent',
        'agreed_to_terms_version': '1.0',
        'latitude': 6.45,
        'longitude': 3.45,
      },
    };
  }
}

class _FakePlanService extends PlanService {
  @override
  Future<Map<String, dynamic>?> getCurrentSubscription() async => null;
}

class _FakeAgentProvider extends AgentProvider {
  final Agent _fakeAgent;

  _FakeAgentProvider(this._fakeAgent);

  @override
  Agent? get agent => _fakeAgent;

  @override
  Future<void> fetchAgentProfile() async {}
}

class _FakeChatService implements ChatService {
  @override
  String get baseUrl => '';

  @override
  String? activeConversationId;

  @override
  void clearActiveConversation() {}

  @override
  Future<void> deleteConversation(String conversationId) async {}

  @override
  Future<void> deleteMessages(
    String conversationId,
    List<String> messageIds,
  ) async {}

  @override
  Future<String> findOrCreateConversation({
    required String userId,
    required String agentId,
    required String userName,
    required String userAvatar,
    required String agentName,
    required String agentAvatar,
    List<String>? tags,
  }) async =>
      'conv-1';

  @override
  Stream<int> getUnreadCountStream(String userId) => const Stream.empty();

  @override
  Stream<List<Map<String, dynamic>>> getConversationsStream(String userId) {
    return Stream.value([
      {
        'id': 'conv-1',
        'other_participant': {
          'id': 'user_101',
          'name': 'Abraham Emuesiri',
          'profile_picture_url': '',
          'is_online': true,
        },
        'last_message': {
          'message': 'Is the 3-bedroom apartment still available?',
          'created_at': DateTime.now().toIso8601String(),
        },
        'unread_count': 2,
        'tags': ['Hot Lead'],
      },
      {
        'id': 'conv-2',
        'other_participant': {
          'id': 'user_102',
          'name': 'Chinedu Okafor',
          'profile_picture_url': '',
          'is_online': false,
        },
        'last_message': {
          'message': 'Thanks for sending the location!',
          'created_at': DateTime.now()
              .subtract(const Duration(days: 1))
              .toIso8601String(),
        },
        'unread_count': 0,
        'tags': <String>[],
      },
    ]);
  }

  @override
  Future<void> refreshConversations(String userId) async {}

  @override
  Stream<List<Map<String, dynamic>>> getMessagesStream(String conversationId) {
    return Stream.value([
      {
        '_id': 'msg-1',
        'senderId': 'user_101',
        'text': 'Hello! Can you share details on the Lekki flat?',
        'timestamp': DateTime.now()
            .subtract(const Duration(days: 1, minutes: 10))
            .toIso8601String(),
      },
      {
        '_id': 'msg-2',
        'senderId': 'agent_900001',
        'text': 'Sure, here is the listing:',
        'timestamp': DateTime.now()
            .subtract(const Duration(days: 1, minutes: 5))
            .toIso8601String(),
      },
      {
        '_id': 'msg-3',
        'senderId': 'agent_900001',
        'text': 'Shared property',
        'messageType': 'property',
        'propertyData': {
          'propertyId': 'PROP-101',
          'title': 'Luxury 3-Bedroom Apartment',
          'type': 'Apartment',
          'location': 'Lekki Phase 1, Lagos',
          'price': 95000000,
          'beds': 3,
          'baths': 3,
          'images': <String>[],
          'listingType': 'For Sale',
        },
        'timestamp': DateTime.now()
            .subtract(const Duration(days: 1, minutes: 2))
            .toIso8601String(),
      },
      {
        '_id': 'msg-4',
        'senderId': 'agent_900001',
        'text': 'Location: 6.4474, 3.4723',
        'messageType': 'location',
        'timestamp': DateTime.now().toIso8601String(),
      },
    ]);
  }

  @override
  Future<void> refreshMessages(String conversationId) async {}

  @override
  Future<void> markAsRead(String conversationId, String userId) async {}
}

class _FakePropertyService extends PropertyService {
  bool deletedCalled = false;

  @override
  Future<Map<String, dynamic>> deleteProperty(String propertyId) async {
    deletedCalled = true;
    return {'success': true, 'message': 'Property deleted'};
  }

  @override
  Future<Map<String, dynamic>> getAgentProperties({
    int page = 1,
    int perPage = 10,
    String? listingType,
    String? status,
  }) async {
    return {
      'success': true,
      'properties': [
        Property(
          id: 1,
          propertyId: 'PROP-101',
          agentId: 9001,
          title: 'Luxury 3-Bedroom Apartment',
          type: 'Apartment',
          location: 'Lekki Phase 1, Lagos',
          listingType: 'For Sale',
          price: 95000000,
          beds: 3,
          baths: 3,
          sqft: '2400',
          description: 'Modern 3-bedroom apartment with pool and 24/7 power.',
          status: 'Active',
          isFeatured: false,
          isVerified: true,
          viewCount: 3,
          inspectionBookingCount: 0,
          leadsCount: 0,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
        ),
      ],
    };
  }
}

class _TokenAuthService extends _FakeAuthService {
  final String? _token;
  _TokenAuthService(this._token);

  @override
  Future<String?> getToken() async => _token;
}

class _FakeLegalService extends LegalService {
  @override
  Future<Map<String, dynamic>> fetchLegalDocument(String type) async {
    return {
      'data': {'version': '1.0', 'content': 'Terms body'},
    };
  }
}

class _FakeWalletService extends WalletService {
  final double balance;
  final double fee;
  final bool verified;
  double? initializedAmount;

  _FakeWalletService({
    this.balance = 15000.0,
    this.fee = 50.0,
    this.verified = true,
  });

  @override
  Future<Map<String, dynamic>> getWallet() async {
    return {
      'success': true,
      'wallet': {
        'available_balance': balance,
        'pending_balance': 500.0,
        'total_earned': 45000.0,
      },
      'agent': {
        'nin_verification': verified ? 1 : 0,
        'bvn_verification': verified ? 1 : 0,
      },
    };
  }

  @override
  Future<Map<String, dynamic>> getTransactions({
    int page = 1,
    int perPage = 20,
    String? type,
  }) async {
    return {
      'success': true,
      'transactions': <dynamic>[],
    };
  }

  @override
  Future<double> getPlatformFee() async => fee;

  @override
  Future<Map<String, dynamic>> initializeDeposit(double amount) async {
    initializedAmount = amount;
    return {
      'success': true,
      'data': {
        'authorization_url': 'https://checkout.paystack.com/test',
        'reference': 'DEP-REF-123',
      },
    };
  }
}

class _FakeWithdrawalService extends WithdrawalService {
  double? withdrawnAmount;
  int? withdrawnRecipientId;

  @override
  Future<Map<String, dynamic>> getBankAccounts() async {
    return {
      'success': true,
      'bank_accounts': [
        BankAccount(
          id: 7,
          bankCode: '058',
          bankName: 'GTBank',
          accountNumber: '0123456789',
          accountName: 'ADA AGENT',
          isDefault: true,
        ),
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> withdraw({
    required double amount,
    required int recipientId,
  }) async {
    withdrawnAmount = amount;
    withdrawnRecipientId = recipientId;
    return {
      'success': true,
      'message': 'Withdrawal initiated successfully',
      'withdrawal': {'reference': 'WDR-REF-789'},
      'new_balance': 15000.0 - amount,
    };
  }
}

class _FakeRateService extends RateService {
  double currentRate;
  double? savedRate;

  _FakeRateService({this.currentRate = 2000.0});

  @override
  Future<Map<String, dynamic>> getBookingFees() async {
    return {
      'success': true,
      'booking_fees': currentRate,
    };
  }

  @override
  Future<Map<String, dynamic>> setBookingFees(double bookingFees) async {
    savedRate = bookingFees;
    currentRate = bookingFees;
    return {
      'success': true,
      'message': 'Booking fees updated successfully',
      'booking_fees': bookingFees,
    };
  }
}

class _FakeMapService extends MapService {
  @override
  Future<List<Map<String, dynamic>>> getNearbyUsers({
    required double latitude,
    required double longitude,
    double radius = 10.0,
  }) async {
    return [
      {
        'id': 101,
        'name': 'Ada Client',
        'image': '',
        'lat': latitude + 0.002,
        'lon': longitude + 0.002,
        'isOnline': true,
        'location': 'Lekki Phase 1',
      },
      {
        'id': 102,
        'name': 'Tunde Buyer',
        'image': '',
        'lat': latitude - 0.002,
        'lon': longitude - 0.002,
        'isOnline': false,
        'location': 'Victoria Island',
      },
    ];
  }
}

Widget _wrapWithApp(Widget child, {Size size = const Size(390, 844)}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AgentProvider()),
    ],
    child: ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      builder: (_, __) => MediaQuery(
        data: MediaQueryData(size: size),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: child,
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Responsive UI & Unified Widgets', () {
    testWidgets('OtpTextField maintains exact 1:1 square dimensions',
        (tester) async {
      final controller = TextEditingController();
      final focus = FocusNode();

      for (final width in [320.0, 390.0, 768.0]) {
        await tester.binding.setSurfaceSize(Size(width, 640));
        await tester.pumpWidget(
          _wrapWithApp(
            Scaffold(
              body: Center(
                child: OtpTextField(
                  controller: controller,
                  focusNode: focus,
                  onChanged: (_) {},
                ),
              ),
            ),
            size: Size(width, 640),
          ),
        );
        final size = tester.getSize(find.byType(OtpTextField));
        expect(size.width, closeTo(size.height, 0.01));
      }

      controller.dispose();
      focus.dispose();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'CustomLoadingIndicator renders spinner without white box padding',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const Scaffold(
            body: Center(child: CustomLoadingIndicator(size: 32)),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final sized = tester.getSize(find.byType(CustomLoadingIndicator));
      expect(sized.width, 32);
      expect(sized.height, 32);
    });

    testWidgets(
        'SegmentedPillBar and SettingsGroup render without overflow on 320px and 768px',
        (tester) async {
      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SegmentedPillBar(
                    items: const [
                      SegmentTabItem(
                        label: 'Today',
                        icon: FeatherIcons.calendar,
                        badgeCount: 3,
                      ),
                      SegmentTabItem(
                        label: 'Upcoming',
                        icon: FeatherIcons.clock,
                      ),
                    ],
                    selectedIndex: 0,
                    onChanged: (_) {},
                  ),
                  const SizedBox(height: 16),
                  SettingsGroup(
                    label: 'Account',
                    children: [
                      SettingsRow(
                        icon: FeatherIcons.shield,
                        title: 'Account Verification',
                        subtitle: 'Verify BVN and NIN',
                        value: 'Pending',
                        onTap: () {},
                      ),
                    ],
                  ),
                ],
              ),
            ),
            size: size,
          ),
        );
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
    });
  });

  group('Onboarding & Google Auth Screens', () {
    testWidgets(
        'OnboardingScreen renders single-hero Cribs Arena layout across screen sizes',
        (tester) async {
      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(OnboardingScreen(key: ValueKey(size)), size: size),
        );
        await tester.pumpAndSettle();
        expect(
            find.text('LIST PROPERTIES &\nGROW YOUR BUSINESS'), findsOneWidget);
        expect(find.text('Get Started'), findsOneWidget);
        expect(find.text('Sign In'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'Core Sendalli widgets and Auth recovery screens render across 320px and 768px',
        (tester) async {
      final property = Property(
        id: 1,
        propertyId: 'PROP-1',
        agentId: 9001,
        title: 'Modern 3-Bed Terrace',
        type: 'Duplex',
        location: 'Lekki Phase 1, Lagos',
        listingType: 'For Sale',
        price: 85000000,
        beds: 3,
        baths: 3,
        status: 'Active',
        isFeatured: false,
        isVerified: true,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );
      final lead = Lead(
        id: 1,
        userId: 101,
        propertyId: 1,
        user: LeadUser(
          id: 1,
          userId: 101,
          firstName: 'Ada',
          lastName: 'Buyer',
        ),
        property: LeadProperty(
          id: 1,
          title: 'Modern 3-Bed Terrace',
          address: 'Lekki Phase 1',
          price: '85000000',
        ),
      );
      final follower = Follower(
        id: 2,
        userId: 202,
        user: FollowerUser(
          id: 2,
          userId: 202,
          firstName: 'Tunde',
          lastName: 'Client',
        ),
      );

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        for (final entry in <String, Widget>{
          'CardContainer': CardContainer(
            child: Column(
              children: [
                const CustomTextField(
                  labelText: 'Email Address',
                  hintText: 'agent@cribsarena.com',
                ),
                const SizedBox(height: 12),
                PrimaryButton(text: 'Continue', onPressed: () {}),
              ],
            ),
          ),
          'PropertyCard': PropertyCard(property: property),
          'LeadCard': LeadCard(lead: lead),
          'FollowerCard': FollowerCard(follower: follower),
        }.entries) {
          await tester.pumpWidget(
            _wrapWithApp(
              Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: entry.value,
                ),
              ),
              size: size,
            ),
          );
          await tester.pumpAndSettle();
          final err = tester.takeException();
          expect(
            err,
            isNull,
            reason: '${entry.key} on $size failed: $err',
          );
        }

        await tester.pumpWidget(
          _wrapWithApp(const ForgotPasswordScreen(), size: size),
        );
        await tester.pumpAndSettle();
        expect(find.text('Send Reset Code'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _wrapWithApp(
            const NewPasswordScreen(
              email: 'ada@cribsarena.com',
              token: '123456',
            ),
            size: size,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Reset Password'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'SignupScreen Continue with Google routes new agent to CompleteAgentProfileTermsScreen',
        (tester) async {
      final fakeGoogle =
          GoogleAuthService(idTokenFetcher: () async => 'mock-id-token');
      await tester.pumpWidget(
        _wrapWithApp(
          SignupScreen(
            googleAuthService: fakeGoogle,
            authService: _FakeAuthService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Continue with Google'), findsOneWidget);
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      expect(find.byType(CompleteAgentProfileTermsScreen), findsOneWidget);
    });

    testWidgets('LoginScreen renders cleanly on compact 320px width and handles Google string IDs',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      final fakeGoogle =
          GoogleAuthService(idTokenFetcher: () async => 'mock-id-token');
      await tester.pumpWidget(
        _wrapWithApp(
          LoginScreen(
            googleAuthService: fakeGoogle,
            authService: _FakeAuthService(),
          ),
          size: const Size(320, 640),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('or sign in with email'), findsOneWidget);
      expect(find.text('Sign In'), findsWidgets);

      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expect(find.byType(CompleteAgentProfileTermsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('CompleteAgentProfileTermsScreen validates required fields',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        _wrapWithApp(
          CompleteAgentProfileTermsScreen(
            authService: _FakeAuthService(),
            legalService: _FakeLegalService(),
            initialName: 'Ada Agent',
            initialEmail: 'ada@cribsarena.com',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Agree & Continue'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Agree & Continue'));
      await tester.pumpAndSettle();

      expect(
        find.text('Phone number is required'),
        findsOneWidget,
      );
      await tester.binding.setSurfaceSize(null);
    });
  });

  group('SplashScreen Parity & Non-Blocking Routing', () {
    testWidgets('unauthenticated new user routes to OnboardingScreen',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          SplashScreen(
            authService: _TokenAuthService(null),
            planService: _FakePlanService(),
          ),
        ),
      );

      expect(
          find.text('List Properties • Connect with Clients'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.byType(OnboardingScreen), findsOneWidget);
    });

    testWidgets(
        'authenticated returning agent hydrates cached profile and routes immediately',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'onboarded_agent': true,
        'cached_agent_profile': jsonEncode({
          'id': 9,
          'agent_id': 9001,
          'first_name': 'Ada',
          'last_name': 'Agent',
          'email': 'ada@cribsarena.com',
          'phone': '+2348012345678',
          'area': 'Lekki, Lagos',
          'role': 'Agent',
          'agreed_to_terms_version': '1.0',
          'latitude': 6.45,
          'longitude': 3.45,
        }),
      });
      var routedHome = false;
      await tester.pumpWidget(
        _wrapWithApp(
          SplashScreen(
            authService: _TokenAuthService('cached-token'),
            planService: _FakePlanService(),
            onAuthenticated: () => routedHome = true,
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(routedHome, isTrue);
    });

    testWidgets(
        'authenticated incomplete agent profile routes to CompleteAgentProfileTermsScreen',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'cached_agent_profile': jsonEncode({
          'id': 9,
          'agent_id': 9001,
          'first_name': 'Ada',
          'last_name': 'Agent',
          'email': 'ada@cribsarena.com',
          'phone': '',
          'area': '',
          'role': '',
          'needs_onboarding': true,
        }),
      });
      await tester.pumpWidget(
        _wrapWithApp(
          SplashScreen(
            authService: _TokenAuthService('cached-token'),
            planService: _FakePlanService(),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.byType(CompleteAgentProfileTermsScreen), findsOneWidget);
    });
  });

  group('MapHomeScreen Fallback & Recovery', () {
    testWidgets(
        'renders MapScreen with fallback coordinates and nearby client count even when GPS/permission is unavailable',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          MapHomeScreen(
            initialLatitude: 6.4474,
            initialLongitude: 3.4723,
            mapService: _FakeMapService(),
            locationOverride: () async => null,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump();

      expect(find.byType(MapScreen), findsOneWidget);
      expect(find.byIcon(Icons.center_focus_strong_rounded), findsOneWidget);
      expect(MapConstants.defaultZoom, greaterThanOrEqualTo(15.0));
      expect(MapConstants.focusedZoom, greaterThanOrEqualTo(16.5));
      expect(find.text('2 clients nearby'), findsOneWidget);
      expect(find.text('Find Nearby Clients'), findsOneWidget);
      final findClientsText = tester.widget<Text>(
        find.text('Find Nearby Clients'),
      );
      expect(findClientsText.style?.color, Colors.white);
      expect(tester.takeException(), isNull);
    });
  });

  group('Deposit & Withdrawal Seamless Flow', () {
    testWidgets(
        'DepositScreen renders balance, validates min deposit inline, and completes via preset',
        (tester) async {
      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        final walletService = _FakeWalletService(balance: 15000, fee: 50);
        bool? fundedResult;

        await tester.pumpWidget(
          _wrapWithApp(
            Builder(
              key: ValueKey(size),
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      fundedResult = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DepositScreen(
                            walletService: walletService,
                            paymentScreenBuilder: (_, __, ___, ____) =>
                                Scaffold(
                              body: Center(
                                child: ElevatedButton(
                                  onPressed: () => Navigator.of(
                                    tester.element(find.text('Mock Complete')),
                                  ).pop(true),
                                  child: const Text('Mock Complete'),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                    child: const Text('Open Deposit'),
                  ),
                ),
              ),
            ),
            size: size,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Open Deposit'));
        await tester.pumpAndSettle();

        expect(find.text('Enter amount'), findsOneWidget);
        expect(find.text('Available : ₦15,000.00'), findsOneWidget);

        // NeloAmountPanel sits directly on canvas without boxed OutlineInputBorder
        expect(find.byType(NeloAmountPanel), findsOneWidget);
        expect(find.byType(NeloPresetGrid), findsOneWidget);
        final inputDecorator = tester.widget<InputDecorator>(
          find.descendant(
            of: find.byType(NeloAmountPanel),
            matching: find.byType(InputDecorator),
          ),
        );
        expect(inputDecorator.decoration.border, InputBorder.none);
        expect(inputDecorator.decoration.enabledBorder, InputBorder.none);
        expect(inputDecorator.decoration.focusedBorder, InputBorder.none);
        expect(inputDecorator.decoration.filled, isFalse);

        // Below minimum shows inline validation error
        await tester.enterText(find.byType(TextField), '500');
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Minimum deposit is ₦1,050'),
          findsOneWidget,
        );

        // Preset selection sets amount and updates dynamic CTA label cleanly
        await tester.ensureVisible(find.text('₦5,000'));
        await tester.tap(find.text('₦5,000'));
        await tester.pumpAndSettle();
        expect(find.text('Estimated Wallet Credit'), findsOneWidget);
        expect(find.text('₦4,950.00'), findsOneWidget);
        expect(find.text('Deposit ₦5,000'), findsOneWidget);

        final depositBtn = find.byType(PrimaryButton);
        expect(
          tester.widget<PrimaryButton>(depositBtn).onPressed,
          isNotNull,
        );
        await tester.ensureVisible(depositBtn);
        await tester.tap(depositBtn);
        await tester.pumpAndSettle();

        expect(walletService.initializedAmount, 5000.0);
        expect(find.text('Mock Complete'), findsOneWidget);

        await tester.tap(find.text('Mock Complete'));
        await tester.pumpAndSettle();

        expect(fundedResult, isTrue);
        expect(find.text('Open Deposit'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'WithdrawScreen shows upfront verification banner when unverified and completes full withdrawal when verified',
        (tester) async {
      // Unverified state shows upfront NIN/BVN banner
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        _wrapWithApp(
          WithdrawScreen(
            walletService: _FakeWalletService(verified: false),
            withdrawalService: _FakeWithdrawalService(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        find.text('Verify your NIN & BVN to unlock withdrawals.'),
        findsOneWidget,
      );
      expect(find.text('Verify Now'), findsOneWidget);

      // Verified full withdrawal flow across compact & tablet layouts
      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        final withdrawalService = _FakeWithdrawalService();
        bool? poppedResult;

        await tester.pumpWidget(
          _wrapWithApp(
            Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      poppedResult = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WithdrawScreen(
                            walletService: _FakeWalletService(
                              balance: 10000,
                              fee: 50,
                              verified: true,
                            ),
                            withdrawalService: withdrawalService,
                          ),
                        ),
                      );
                    },
                    child: const Text('Open Withdraw'),
                  ),
                ),
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Open Withdraw'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.text('Withdrawal Details'), findsOneWidget);
        expect(find.text('Select Account'), findsNothing);
        expect(find.text('GTBank'), findsOneWidget);
        expect(find.text('Proceed'), findsOneWidget);

        await tester.tap(find.text('Proceed'));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Max'), findsOneWidget);
        expect(find.text('₦5,000'), findsOneWidget);
        await tester.ensureVisible(find.text('₦5,000'));
        await tester.tap(find.text('₦5,000'));
        await tester.pump();

        expect(find.text('₦5,000.00'), findsOneWidget);
        await tester.ensureVisible(find.text('Withdraw ₦5,000'));
        await tester.tap(find.text('Withdraw ₦5,000'));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('Confirm Withdrawal'), findsOneWidget);
        expect(find.textContaining('ADA AGENT'), findsWidgets);
        final confirmText = tester.widget<Text>(find.text('Confirm'));
        expect(confirmText.style?.color, Colors.white);

        await tester.tap(find.text('Confirm'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(withdrawalService.withdrawnAmount, 5000.0);
        expect(withdrawalService.withdrawnRecipientId, 7);
        expect(find.text('Withdrawal Initiated!'), findsOneWidget);

        await tester.tap(find.text('Done'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(poppedResult, isTrue);
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'DepositSuccessScreen renders formatted amount and reference pill',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          const DepositSuccessScreen(
            amount: 5000,
            netCredit: 4950,
            reference: 'DEP-REF-123',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Deposit Successful!'), findsOneWidget);
      expect(
        find.text('₦4,950.00 has been credited to your wallet.'),
        findsOneWidget,
      );
      expect(find.text('Ref: DEP-REF-123'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'SetRateScreen renders borderless CurrencyInputWell, presets, validation, and saves across 320px and 768px',
        (tester) async {
      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        final rateService = _FakeRateService(currentRate: 2000.0);

        await tester.pumpWidget(
          _wrapWithApp(
            SetRateScreen(
              key: ValueKey(size),
              rateService: rateService,
            ),
            size: size,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Current Inspection Rate'), findsOneWidget);
        expect(find.text('₦2,000.00'), findsOneWidget);
        expect(find.byType(NeloAmountPanel), findsOneWidget);
        expect(find.byType(NeloPresetGrid), findsOneWidget);

        // Save button is disabled while rate is unchanged
        final saveBtn = find.byType(PrimaryButton);
        expect(tester.widget<PrimaryButton>(saveBtn).onPressed, isNull);

        // Entering over max shows inline validation and keeps button disabled
        await tester.enterText(find.byType(TextField), '15000');
        await tester.pumpAndSettle();
        expect(
          find.text('Maximum allowed inspection rate is ₦10,000'),
          findsOneWidget,
        );
        expect(tester.widget<PrimaryButton>(saveBtn).onPressed, isNull);

        // Tapping preset sets rate, enables save, and updates current rate card
        await tester.ensureVisible(find.text('₦5,000'));
        await tester.tap(find.text('₦5,000'));
        await tester.pumpAndSettle();

        expect(find.text('Save Rate · ₦5,000'), findsOneWidget);
        expect(tester.widget<PrimaryButton>(saveBtn).onPressed, isNotNull);
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();

        expect(rateService.savedRate, 5000.0);
        expect(find.text('₦5,000.00'), findsOneWidget);
        expect(
          find.text('Inspection rate updated successfully!'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'DashboardScreen renders Sendalli EarningsCard, actions, Quick Actions, and Overview without overflow on 320px and 768px',
        (tester) async {
      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            DashboardScreen(
              key: ValueKey(size),
              walletService: _FakeWalletService(balance: 25000),
              statsFetcher: () async => {
                'success': true,
                'data': AgentStats(
                  averageRating: '4.9',
                  totalReviews: 12,
                  closedDeals: 8,
                  totalClients: 24,
                  totalListings: 14,
                  totalLeads: 19,
                  totalAppointments: 6,
                ),
              },
            ),
            size: size,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.text('Available Balance'), findsOneWidget);
        expect(find.text('₦25,000.00'), findsOneWidget);
        expect(find.text('45%'), findsOneWidget);

        // Toggle balance visibility cleanly
        await tester.tap(find.byIcon(FeatherIcons.eye));
        await tester.pump();
        expect(find.text('₦ ••••••'), findsOneWidget);

        expect(find.text('Add Funds'), findsOneWidget);
        final addFundsText = tester.widget<Text>(find.text('Add Funds'));
        expect(addFundsText.style?.color, Colors.white);
        expect(find.text('Withdraw'), findsOneWidget);

        expect(find.text('Quick Actions'), findsOneWidget);
        expect(find.text('Set Rate'), findsOneWidget);
        expect(find.text('Active Areas'), findsOneWidget);
        expect(find.text('Sub History'), findsOneWidget);
        expect(find.text('Wallet'), findsOneWidget);

        expect(find.text('Overview'), findsOneWidget);
        expect(find.text('4.9'), findsOneWidget);
        expect(find.text('Closed Deals'), findsOneWidget);
        expect(find.text('Schedule'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Recent Transactions'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Recent Transactions'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'AppHeaderBar and AgentHomeHeaderBar match User App header metrics across 320px and 768px',
        (tester) async {
      const noSubHeader = AppHeaderBar(title: 'Clients');
      const subHeader = AppHeaderBar(
        title: 'Messages',
        subtitle: 'Active chats',
      );
      expect(noSubHeader.preferredSize.height, 62.0);
      expect(subHeader.preferredSize.height, 68.0);

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                padding: const EdgeInsets.only(top: 54.1),
                textScaler: const TextScaler.linear(1.25),
              ),
              child: Scaffold(
                appBar: AppHeaderBar(
                  title: 'Subscription Plans',
                  actions: [
                    IconButton(
                      onPressed: () {},
                      icon: const Icon(FeatherIcons.rotateCcw, size: 19),
                    ),
                  ],
                ),
                body: const Column(
                  children: [
                    AgentHomeHeaderBar(area: 'Lekki Phase 1'),
                    Expanded(child: SizedBox()),
                  ],
                ),
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();

        expect(find.text('Subscription Plans'), findsOneWidget);
        expect(find.text('Cribs Agents'), findsOneWidget);
        expect(find.text('Lekki Phase 1, Nigeria'), findsOneWidget);
        expect(find.byIcon(FeatherIcons.calendar), findsOneWidget);
        expect(find.byIcon(FeatherIcons.bell), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'PropertiesScreen renders header, expired banner, and PropertyCard without overflow across 320px and 768px',
        (tester) async {
      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: PropertiesScreen(
                key: ValueKey(size),
                propertyService: _FakePropertyService(),
                planService: _FakePlanService(),
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Properties'), findsOneWidget);
        expect(find.text('1 Listing'), findsOneWidget);
        expect(find.text('1 Active'), findsOneWidget);
        expect(find.text('No Active Plan'), findsOneWidget);
        expect(find.text('Renew'), findsOneWidget);
        expect(find.text('Luxury 3-Bedroom Apartment'), findsOneWidget);
        expect(find.text('₦95M'), findsOneWidget);
        expect(find.text('Apartment'), findsOneWidget);
        expect(find.text('3 bd'), findsOneWidget);
        expect(find.text('3 ba'), findsOneWidget);
        expect(find.byIcon(FeatherIcons.edit2), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppHeaderBar),
            matching: find.byIcon(FeatherIcons.plus),
          ),
          findsNothing,
        );

        final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(
          scaffold.floatingActionButtonLocation,
          FloatingActionButtonLocation.endFloat,
        );

        expect(tester.takeException(), isNull);
      }

      // Verify tapping edit pen opens EditPropertyScreen and bottom-left FAB opens AddPropertyScreen
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        _wrapWithApp(
          PropertiesScreen(
            propertyService: _FakePropertyService(),
            planService: _FakePlanService(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.byIcon(FeatherIcons.edit2));
      await tester.pumpAndSettle();
      expect(find.text('Edit Property'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.byType(AddPropertyScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'ViewPropertyScreen renders Nelo details, metrics, amenities, and deletes cleanly across 320px and 768px',
        (tester) async {
      final property = Property(
        id: 1,
        propertyId: 'PROP-777',
        agentId: 9001,
        title: 'Waterfront 4-Bed Villa',
        type: 'Duplex',
        location: 'Lekki Phase 1, Lagos',
        address: '14 Admiralty Way, Lekki Phase 1, Lagos',
        listingType: 'For Sale',
        price: 120000000,
        beds: 4,
        baths: 5,
        sqft: '3200',
        description:
            'Spacious waterfront residence with solar backup, smart locks, fitted kitchen, and manicured courtyard designed for modern family living in Lekki Phase 1.',
        status: 'Active',
        isFeatured: true,
        isVerified: true,
        latitude: 6.4474,
        longitude: 3.4723,
        amenities: const ['Swimming Pool', 'Constant Power', 'Security'],
        viewCount: 42,
        inspectionBookingCount: 7,
        leadsCount: 15,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 2),
      );

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: ViewPropertyScreen(
                key: ValueKey(size),
                property: property,
                propertyService: _FakePropertyService(),
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();

        expect(find.text('Property Details'), findsOneWidget);
        expect(find.text('For Sale • Duplex'), findsOneWidget);
        expect(find.text('Waterfront 4-Bed Villa'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Listing Performance'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Listing Performance'), findsOneWidget);
        expect(find.text('42'), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
        expect(find.text('15'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Swimming Pool'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Edit Property'), findsOneWidget);
        expect(find.text('Delete'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      // Verify delete confirmation dialog + callback
      final fakeService = _FakePropertyService();
      var poppedResult = false;
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        _wrapWithApp(
          Builder(
            builder: (ctx) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  final res = await Navigator.push<bool>(
                    ctx,
                    MaterialPageRoute(
                      builder: (_) => ViewPropertyScreen(
                        property: property,
                        propertyService: fakeService,
                      ),
                    ),
                  );
                  poppedResult = res == true;
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Property'), findsOneWidget);

      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      expect(fakeService.deletedCalled, isTrue);
      expect(poppedResult, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'Property form sections render and update responsively across 320px and 768px',
        (tester) async {
      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        bool isForSale = true;
        String propertyType = 'House';
        int bedrooms = 2;
        final selectedAmenities = <String>{'Wifi'};

        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: StatefulBuilder(
                builder: (context, setState) {
                  return Scaffold(
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          PropertyListingTypeCard(
                            isForSale: isForSale,
                            onChanged: (v) => setState(() => isForSale = v),
                          ),
                          const SizedBox(height: 12),
                          PropertyTypeSelector(
                            selectedType: propertyType,
                            onSelected: (v) => setState(() => propertyType = v),
                          ),
                          const SizedBox(height: 12),
                          PropertyRoomStepperGrid(
                            items: [
                              RoomCounterItem(
                                label: 'Bedrooms',
                                value: bedrooms,
                                icon: Icons.bed_outlined,
                                onChanged: (v) => setState(() => bedrooms = v),
                              ),
                              RoomCounterItem(
                                label: 'Bathrooms',
                                value: 1,
                                icon: Icons.bathtub_outlined,
                                onChanged: (_) {},
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          PropertyAmenitiesCard(
                            selectedAmenities: selectedAmenities,
                            onToggleAmenity: (amenity) => setState(() {
                              if (selectedAmenities.contains(amenity)) {
                                selectedAmenities.remove(amenity);
                              } else {
                                selectedAmenities.add(amenity);
                              }
                            }),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'ChatListScreen renders Cribs Arena search bar, unread badges, and filters chats across 320px and 768px',
        (tester) async {
      final fakeAgentProvider = _FakeAgentProvider(
        Agent(
          id: 1,
          agentId: 900001,
          firstName: 'Test',
          lastName: 'Agent',
          email: 'agent@cribsarena.com',
          phone: '08000000000',
        ),
      );
      final fakeChatService = _FakeChatService();

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AgentProvider>.value(
            value: fakeAgentProvider,
            child: ScreenUtilInit(
              designSize: const Size(360, 690),
              minTextAdapt: true,
              builder: (_, __) => MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.2),
                ),
                child: MaterialApp(
                  theme: AppTheme.lightTheme,
                  home: ChatListScreen(
                    key: ValueKey(size),
                    chatService: fakeChatService,
                    enableSocket: false,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Messages'), findsOneWidget);
        expect(find.text('Abraham Emuesiri'), findsOneWidget);
        expect(find.text('Chinedu Okafor'), findsOneWidget);
        expect(find.text('Hot Lead'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);

        // Search filters conversations cleanly
        await tester.enterText(find.byType(TextField), 'Chinedu');
        await tester.pump();
        expect(find.text('Chinedu Okafor'), findsOneWidget);
        expect(find.text('Abraham Emuesiri'), findsNothing);

        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'ConversationScreen renders flat bubbles, date separators, property card, location tile, and composer without overflow',
        (tester) async {
      final fakeAgentProvider = _FakeAgentProvider(
        Agent(
          id: 1,
          agentId: 900001,
          firstName: 'Test',
          lastName: 'Agent',
          email: 'agent@cribsarena.com',
          phone: '08000000000',
        ),
      );
      final fakeChatService = _FakeChatService();

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<AgentProvider>.value(
            value: fakeAgentProvider,
            child: ScreenUtilInit(
              designSize: const Size(360, 690),
              minTextAdapt: true,
              builder: (_, __) => MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.2),
                ),
                child: MaterialApp(
                  theme: AppTheme.lightTheme,
                  home: ConversationScreen(
                    key: ValueKey(size),
                    conversationId: 'conv-1',
                    otherParticipantId: 'user_101',
                    participantName: 'Abraham Emuesiri',
                    participantImageUrl: '',
                    chatService: fakeChatService,
                    propertyService: _FakePropertyService(),
                    enableSocket: false,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Abraham Emuesiri'), findsOneWidget);
        expect(find.text('Client chat'), findsOneWidget);
        expect(find.text('Today'), findsOneWidget);
        expect(find.byType(AgentPropertyMessageCard), findsOneWidget);
        expect(find.text('Luxury 3-Bedroom Apartment'), findsOneWidget);
        expect(find.text('View'), findsOneWidget);
        expect(find.text('Schedule'), findsOneWidget);
        expect(find.text('Shared Location'), findsOneWidget);
        expect(find.byType(AgentChatInputBar), findsOneWidget);

        await tester.drag(find.byType(ListView), const Offset(0, 300));
        await tester.pump();
        expect(find.byType(AgentTextMessageBubble), findsAtLeastNWidgets(1));
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'AddPropertyScreen guided 3-step studio advances cleanly across viewports without overflow',
        (tester) async {
      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: AddPropertyScreen(
                key: ValueKey(size),
                propertyService: _FakePropertyService(),
                planService: _FakePlanService(),
                skipInitialChecks: true,
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();

        expect(find.text('List Property'), findsOneWidget);
        expect(find.text('What are you listing?'), findsOneWidget);
        expect(find.text('Continue'), findsOneWidget);

        // Fill required Step 1 fields and advance to Step 2
        await tester.enterText(
          find.widgetWithText(TextField, 'e.g. Modern 3-Bedroom Apartment'),
          'Sunlit 4-Bedroom Terrace',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Street, neighborhood, and city'),
          '12 Freedom Way, Lekki Phase 1',
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('Rooms, size & price'), findsOneWidget);
        await tester.enterText(
          find.widgetWithText(TextField, '0'),
          '85000000',
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Enter total floor area'),
          '2600',
        );
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(find.text('Photos & amenities'), findsOneWidget);
        expect(find.text('Publish Property'), findsOneWidget);
        expect(find.text('Upload Property Photos'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'EditPropertyScreen allows free step jumping and renders without overflow across 320px and 768px',
        (tester) async {
      final property = Property(
        id: 1,
        propertyId: 'PROP-101',
        agentId: 9001,
        title: 'Luxury 3-Bedroom Apartment',
        type: 'Apartment',
        location: 'Lekki Phase 1, Lagos',
        address: 'Lekki Phase 1, Lagos',
        listingType: 'For Sale',
        price: 95000000,
        beds: 3,
        baths: 3,
        sqft: '2400',
        description: 'Modern apartment with 24/7 power.',
        status: 'Active',
        isFeatured: false,
        isVerified: true,
        amenities: const ['Wifi', 'Security'],
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: EditPropertyScreen(
                key: ValueKey(size),
                property: property,
                propertyService: _FakePropertyService(),
                skipInitialLocationFetch: true,
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();

        expect(find.text('Edit Property'), findsOneWidget);
        expect(find.text('Basics & location'), findsOneWidget);

        // Jump directly to Step 2 and Step 3 via clickable step pills
        await tester.tap(find.text('2. Space & Price'));
        await tester.pumpAndSettle();
        expect(find.text('Listed at ₦95,000,000'), findsOneWidget);

        await tester.tap(find.text('3. Media'));
        await tester.pumpAndSettle();
        expect(find.text('Save Changes'), findsOneWidget);
        expect(find.text('2 selected'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });
  });

  group('Map Marker Avatars & Agent Cards', () {
    testWidgets(
        'UserMarkerBitmapCache builds shared avatar pin without letters fallback stall',
        (tester) async {
      final cache = UserMarkerBitmapCache();
      final user = {
        'id': 42,
        'name': 'Adekunle Jude',
        'image':
            'https://api-n9.cribsarena.com/storage/profile_pictures/default_profile.jpg',
        'isOnline': true,
      };

      await tester.runAsync(() async {
        final defaultDescriptor = await cache.getOrBuild(
          user,
          isSelected: false,
        );
        expect(defaultDescriptor, isNotNull);

        // Missing image field also resolves immediately to user avatar image.
        final missingImgDescriptor = await cache.getOrBuild(
          {'id': 43, 'name': 'No Photo', 'isOnline': false},
          isSelected: true,
        );
        expect(missingImgDescriptor, isNotNull);
      });
      cache.dispose();
    });

    testWidgets(
        'AgentInfoPopup renders bottom Cribs Arena preview card without overflow across 320px and 768px',
        (tester) async {
      final fakeProfileService = _FakeAgentProfileService();

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        final popupCtrl = AnimationController(
          vsync: const TestVSync(),
          duration: const Duration(milliseconds: 100),
          value: 1.0,
        );
        final closeCtrl = AnimationController(
          vsync: const TestVSync(),
          duration: const Duration(milliseconds: 100),
          value: 0.0,
        );
        var dismissed = false;

        await tester.pumpWidget(
          _wrapWithApp(
            Scaffold(
              body: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: AgentInfoPopup(
                      key: ValueKey(size),
                      selectedAgent: const {
                        'id': 268715,
                        'name': 'Adekunle Jude',
                        'location': 'Effurun, Delta State',
                        'distance': 0.85,
                        'isOnline': true,
                        'image':
                            'https://api-n9.cribsarena.com/storage/profile_pictures/default_profile.jpg',
                      },
                      onDismiss: () => dismissed = true,
                      popupAnimationController: popupCtrl,
                      closeButtonAnimationController: closeCtrl,
                      agentProfileService: fakeProfileService,
                    ),
                  ),
                ],
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();

        expect(find.text('Adekunle Jude'), findsOneWidget);
        expect(find.text('Effurun, Delta State'), findsOneWidget);
        expect(find.text('850 m away'), findsOneWidget);
        expect(find.text('Online now'), findsOneWidget);
        expect(find.text('Chat with Client'), findsOneWidget);
        expect(find.byType(Image), findsAtLeastNWidgets(1));

        await tester.tap(find.byIcon(FeatherIcons.x));
        await tester.pump();
        expect(dismissed, isTrue);
        expect(tester.takeException(), isNull);

        popupCtrl.dispose();
        closeCtrl.dispose();
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'AgentCard matches Cribs Arena card layout and renders without overflow across 320px and 768px',
        (tester) async {
      final sampleAgent = card_agent.Agent(
        name: 'Chidi Okafor',
        imageUrl: 'assets/images/default_profile.jpg',
        rating: 4.8,
        reviews: 128,
      );

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        var tapped = false;

        await tester.pumpWidget(
          _wrapWithApp(
            Scaffold(
              body: Center(
                child: AgentCard(
                  key: ValueKey(size),
                  agent: sampleAgent,
                  subtitle: 'Lekki Phase 1',
                  onChatPressed: () => tapped = true,
                ),
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();

        expect(find.text('Chidi Okafor'), findsOneWidget);
        expect(find.text('Lekki Phase 1'), findsOneWidget);
        expect(find.text('128 reviews'), findsOneWidget);
        expect(find.text('Connect'), findsOneWidget);

        await tester.tap(find.text('Connect'));
        await tester.pump();
        expect(tapped, isTrue);
        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'ViewPropertyScreen refreshes live viewCount from PropertyService on open',
        (tester) async {
      final staleProperty = Property(
        id: 1,
        propertyId: '609348',
        agentId: 9001,
        title: 'Skyline Villa',
        type: 'Duplex',
        location: 'Victoria Island, Lagos',
        listingType: 'For Sale',
        price: 150000000,
        beds: 4,
        baths: 4,
        description: 'Bright residence with pool.',
        status: 'Active',
        isFeatured: false,
        isVerified: true,
        viewCount: 3,
        inspectionBookingCount: 1,
        leadsCount: 2,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      );
      final livePropertyService = _LivePropertyService(
        updatedViewCount: 11,
      );

      await tester.pumpWidget(
        _wrapWithApp(
          ViewPropertyScreen(
            property: staleProperty,
            propertyService: livePropertyService,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.scrollUntilVisible(
        find.text('Listing Performance'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(livePropertyService.fetchedPropertyId, '609348');
      expect(find.text('11'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'TransactionsScreen renders summary tiles, date groups, filters, and search across 320px and 768px',
        (tester) async {
      final walletService = _RichTransactionsWalletService();

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: TransactionsScreen(
                key: ValueKey(size),
                walletService: walletService,
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Transaction History'), findsOneWidget);
        expect(find.text('Total Money In'), findsOneWidget);
        expect(find.text('Total Money Out'), findsOneWidget);
        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Yesterday'), findsOneWidget);
        expect(find.text('Escrow Release'), findsOneWidget);
        expect(find.text('Bank Payout'), findsOneWidget);
        expect(find.text('Pending Wallet Credit'), findsOneWidget);

        // Segment filters narrow entries cleanly
        await tester.tap(find.text('Credits'));
        await tester.pump();
        expect(find.text('Escrow Release'), findsOneWidget);
        expect(find.text('Bank Payout'), findsNothing);

        await tester.tap(find.text('Payouts'));
        await tester.pump();
        expect(find.text('Bank Payout'), findsOneWidget);
        expect(find.text('Escrow Release'), findsNothing);

        await tester.tap(find.text('Pending'));
        await tester.pump();
        expect(find.text('Pending Wallet Credit'), findsOneWidget);

        // Return to All and verify live search by reference/title
        await tester.tap(find.text('All'));
        await tester.pump();
        await tester.enterText(find.byType(TextField), 'WDR-9988');
        await tester.pump();
        expect(find.text('Bank Payout'), findsOneWidget);
        expect(find.text('Escrow Release'), findsNothing);

        expect(tester.takeException(), isNull);
      }

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'PlansScreen renders horizontal right-to-left sliding cards and bottom restore button across 320px and 768px',
        (tester) async {
      final planService = _RichCarouselPlanService();

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        planService.restoreCalls = 0;
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: PlansScreen(
                key: ValueKey(size),
                planService: planService,
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Subscription Plans'), findsOneWidget);
        expect(find.text('Choose Your Plan'), findsOneWidget);
        expect(find.byType(PageView), findsOneWidget);
        expect(find.byType(PlanCard), findsWidgets);

        final PageView pageView = tester.widget<PageView>(find.byType(PageView));
        expect(pageView.scrollDirection, Axis.horizontal);

        // Slide right-to-left onto the second plan card (Standard)
        await tester.drag(find.byType(PageView), const Offset(-260, 0));
        await tester.pumpAndSettle();
        expect(find.text('Choose Standard'), findsOneWidget);

        // Tap Premium tier pill in the selector bar
        await tester.tap(find.text('Premium').first);
        await tester.pumpAndSettle();
        expect(find.text('Choose Premium'), findsOneWidget);

        // Bottom restore banner & button are visible and functional
        expect(
          find.textContaining('Ensure you sign in with the same Google account'),
          findsOneWidget,
        );
        final restoreBtn = find.text('Restore Past Subscription');
        expect(restoreBtn, findsOneWidget);
        await tester.ensureVisible(restoreBtn);
        await tester.tap(restoreBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(planService.restoreCalls, 1);

        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }

      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'Google billing helpers resolve product IDs cleanly and BillingStatusScreen handles restored purchases',
        (tester) async {
      expect(PlanService.resolveProductId('starter'), 'cribs_agent_basic');
      expect(PlanService.resolveProductId('Basic'), 'cribs_agent_basic');
      expect(PlanService.resolveProductId(' Standard '), 'cribs_agent_standard');
      expect(PlanService.resolveProductId('PREMIUM'), 'cribs_agent_premium');
      expect(PlanService.resolveProductId('Unknown'), isNull);

      final restoredUnack = PurchaseResult(
        status: PurchaseStatus.restored,
        isAcknowledged: false,
        message: 'Verifying with server...',
        details: PurchaseDetails(
          purchaseID: 'GPA.1234-5678',
          productID: 'cribs_agent_standard',
          verificationData: PurchaseVerificationData(
            localVerificationData: '{}',
            serverVerificationData: 'tok-abc',
            source: 'google_play',
          ),
          transactionDate: '1700000000000',
          status: PurchaseStatus.restored,
        ),
      );

      await tester.pumpWidget(
        _wrapWithApp(BillingStatusScreen(result: restoredUnack)),
      );
      await tester.pump();
      expect(find.text('Awaiting Confirmation'), findsOneWidget);

      final acknowledged = PurchaseResult(
        status: PurchaseStatus.restored,
        isAcknowledged: true,
        message: 'Subscription restored successfully!',
        details: restoredUnack.details,
      );

      await tester.pumpWidget(
        _wrapWithApp(
          BillingStatusScreen(
            key: const ValueKey('acked'),
            result: acknowledged,
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Subscription Restored'), findsOneWidget);
      expect(find.text('Start Listing'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'LeadsScreen renders Active Leads and Followers in a 2-column grid without overflow across 320px and 768px',
        (tester) async {
      final leadsService = _FakeLeadsService();
      final profileService = _FakeAgentProfileService();
      final livePropService = _LivePropertyService(updatedViewCount: 7);

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: LeadsScreen(
                key: ValueKey(size),
                leadsService: leadsService,
                chatService: _FakeChatService(),
                agentProfileService: profileService,
                propertyService: livePropService,
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(LeadCard), findsNWidgets(2));
        expect(find.text('Amaka ...'), findsOneWidget);
        expect(find.text('Tunde ...'), findsOneWidget);
        expect(find.text('Amaka Osei'), findsNothing);
        expect(find.text('Tunde Bakare'), findsNothing);
        final leadRect1 = tester.getRect(find.byType(LeadCard).at(0));
        final leadRect2 = tester.getRect(find.byType(LeadCard).at(1));
        expect(leadRect1.top, leadRect2.top);
        expect(leadRect2.left, greaterThan(leadRect1.right));

        await tester.tap(find.text('Followers'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.byType(FollowerCard), findsNWidgets(2));
        final followerRect1 = tester.getRect(find.byType(FollowerCard).at(0));
        final followerRect2 = tester.getRect(find.byType(FollowerCard).at(1));
        expect(followerRect1.top, followerRect2.top);
        expect(followerRect2.left, greaterThan(followerRect1.right));

        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }

      // Tapping the property image in LeadCard opens ViewPropertyScreen
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        _wrapWithApp(
          LeadsScreen(
            leadsService: leadsService,
            chatService: _FakeChatService(),
            agentProfileService: profileService,
            propertyService: livePropService,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.tap(find.byType(AspectRatio).first);
      await tester.pumpAndSettle();
      expect(find.byType(ViewPropertyScreen), findsOneWidget);
      expect(livePropService.fetchedPropertyId, '11');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'ReviewScreen renders reviews and reports tabs and ReportScreen submits cleanly across 320px and 768px',
        (tester) async {
      final sampleData = AgentReviewData.fromJson({
        'agent_name': 'Ada Agent',
        'agent_location': 'Lekki Phase 1, Lagos',
        'average_rating': '4.8',
        'total_reviews': 2,
        'rating_breakdown': {'5': 1, '4': 1, '3': 0, '2': 0, '1': 0},
        'reviews': [
          {
            'id': 1,
            'reviewer_name': 'Tunde Bakare',
            'review_text': 'Very responsive and transparent inspection.',
            'rating': 5,
            'created_at': '2026-12-20T10:00:00Z',
          },
        ],
        'received_reports': [
          {
            'id': 10,
            'direction': 'received',
            'counterparty_name': 'Chidi Nwosu',
            'issue': 'No response or Ghosting',
            'details': 'Delayed response before inspection reschedule.',
            'status': 'pending',
            'created_at': '2026-12-22T12:00:00Z',
          },
        ],
        'submitted_reports': [
          {
            'id': 11,
            'direction': 'submitted',
            'counterparty_name': 'Amaka Osei',
            'issue': 'Inflated fees',
            'details': 'Requested unapproved third-party charges.',
            'status': 'resolved',
            'created_at': '2026-12-25T15:00:00Z',
          },
        ],
      });

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: ReviewScreen(
                key: ValueKey(size),
                loadReviews: () async => {
                  'success': true,
                  'data': sampleData,
                },
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Reviews & Reports'), findsOneWidget);
        expect(find.text('Ada Agent'), findsOneWidget);
        expect(find.text('4.8'), findsOneWidget);
        expect(find.text('Tunde Bakare'), findsOneWidget);
        expect(
          find.text('Very responsive and transparent inspection.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Reports'));
        await tester.pump();
        expect(find.text('Reports Received'), findsOneWidget);
        expect(find.text('No response or Ghosting'), findsOneWidget);
        expect(find.text('Pending'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Reports Submitted by You'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.scrollUntilVisible(
          find.text('Resolved'),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Reports Submitted by You'), findsOneWidget);
        expect(find.text('Inflated fees'), findsOneWidget);
        expect(find.text('Resolved'), findsOneWidget);

        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }

      String? submittedIssue;
      String? submittedDetails;
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        _wrapWithApp(
          ReportScreen(
            reportedUserId: 'user_501',
            reportedName: 'Sadiq Bello',
            submitReport: ({
              String? reportedUserId,
              required String issue,
              String? details,
            }) async {
              submittedIssue = issue;
              submittedDetails = details;
              return 'Report submitted successfully.';
            },
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Inflated fees'));
      await tester.pump();
      await tester.enterText(
        find.byType(TextField),
        'Asked for unverified surcharge.',
      );
      await tester.scrollUntilVisible(
        find.text('Submit Report'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Submit Report'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(submittedIssue, 'Inflated fees');
      expect(submittedDetails, 'Asked for unverified surcharge.');
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'ScheduleCard only shows Message actions when inspection is marked completed',
        (tester) async {
      final baseInspection = {
        'id': 1,
        'status': 'Scheduled',
        'inspection_date': '2026-12-30',
        'inspection_time': '10:00 AM',
        'amount': 5000,
        'user': {
          'user_id': 201,
          'first_name': 'Amaka',
          'last_name': 'Osei',
        },
        'property': {
          'title': 'Modern Lekki Duplex',
          'address': 'Lekki Phase 1, Lagos',
        },
      };

      await tester.pumpWidget(
        _wrapWithApp(
          Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ScheduleCard(inspection: baseInspection),
                  ScheduleCard(
                    inspection: {
                      ...baseInspection,
                      'id': 2,
                      'status': 'Completed',
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Only the completed inspection card displays Message Client
      expect(find.text('Message Client'), findsOneWidget);
      expect(find.text('Scheduled'), findsOneWidget);
      expect(find.text('Completed'), findsOneWidget);

      // Details sheet for Scheduled card hides Message button
      await tester.tap(find.text('Details').first);
      await tester.pumpAndSettle();
      expect(find.text('Update Slot'), findsOneWidget);
      expect(find.text('Message'), findsNothing);
      Navigator.of(tester.element(find.text('Update Slot'))).pop();
      await tester.pumpAndSettle();

      // Details sheet for Completed card shows Message button
      await tester.tap(find.text('Details').last);
      await tester.pumpAndSettle();
      expect(find.text('Update Slot'), findsOneWidget);
      expect(find.text('Message'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'TransactionDetailsScreen shows clean Withdrawal Details header without bank/account text across 320px and 768px',
        (tester) async {
      final walletService = _WithdrawalDetailsWalletService();

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: TransactionDetailsScreen(
                key: ValueKey(size),
                transactionId: 77,
                transactionTitle: 'Withdrawal to Sterling Bank - ******6459',
                walletService: walletService,
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Withdrawal Details'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AppHeaderBar),
            matching: find.textContaining('Sterling Bank'),
          ),
          findsNothing,
        );
        expect(
          find.descendant(
            of: find.byType(AppHeaderBar),
            matching: find.textContaining('6459'),
          ),
          findsNothing,
        );
        expect(find.text('- ₦1,200.00'), findsOneWidget);
        expect(find.text('Transaction Details'), findsOneWidget);
        expect(find.text('Balance Impact'), findsOneWidget);

        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }

      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'NoInternetScreen renders clean offline view and handles retry across 320px and 768px',
        (tester) async {
      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        bool online = false;
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: NoInternetScreen(
                key: ValueKey(size),
                checkConnection: () async => online,
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();

        expect(find.text('No Internet Connection'), findsOneWidget);
        expect(find.text('Waiting for network connection'), findsOneWidget);
        expect(find.text('Try Again'), findsOneWidget);

        await tester.tap(find.text('Try Again'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(
          find.text('Still offline. Checking automatically in the background.'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }

      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
        'ProfileScreen and Account screens render cleanly without overflow across 320px and 768px at 1.2x text scale',
        (tester) async {
      final agent = Agent(
        id: 9,
        agentId: 9001,
        firstName: 'Ada',
        lastName: 'Lovelace-Montgomery',
        email: 'ada@cribsarena.com',
        phone: '+2348012345678',
        area: 'Lekki Phase 1, Lagos',
        role: 'Agent',
        createdAt: DateTime(2026, 2, 14),
        isNinVerified: true,
        isBvnVerified: false,
      );
      final agentProvider = _FakeAgentProvider(agent);
      final fakeAuth = _FakeAuthService();

      for (final size in [
        const Size(320, 640),
        const Size(390, 844),
        const Size(768, 1024),
      ]) {
        await tester.binding.setSurfaceSize(size);

        // ProfileScreen
        await tester.pumpWidget(
          _wrapWithApp(
            ChangeNotifierProvider<AgentProvider>.value(
              value: agentProvider,
              child: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.2),
                ),
                child: ProfileScreen(
                  key: ValueKey('profile_$size'),
                  authService: fakeAuth,
                  skipInitialFetch: true,
                ),
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        expect(find.text('Ada Lovelace-Montgomery'), findsOneWidget);
        expect(find.text('Pending KYC'), findsOneWidget);
        expect(find.text('Account Verification'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // EditProfileScreen
        await tester.pumpWidget(
          _wrapWithApp(
            ChangeNotifierProvider<AgentProvider>.value(
              value: agentProvider,
              child: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.2),
                ),
                child: EditProfileScreen(
                  key: ValueKey('edit_profile_$size'),
                  authService: fakeAuth,
                ),
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        expect(find.text('Update Account Details'), findsOneWidget);
        expect(find.text('Save Changes'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // AccountVerificationScreen
        await tester.pumpWidget(
          _wrapWithApp(
            ChangeNotifierProvider<AgentProvider>.value(
              value: agentProvider,
              child: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.2),
                ),
                child: AccountVerificationScreen(
                  key: ValueKey('account_verification_$size'),
                ),
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        expect(find.text('1 of 2 checks verified'), findsOneWidget);
        expect(find.text('NIN Verification'), findsOneWidget);
        expect(find.text('BVN Verification'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // PrivacySecurityScreen & ChangePasswordScreen
        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: PrivacySecurityScreen(
                key: ValueKey('privacy_$size'),
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        expect(find.text('Privacy & Security'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _wrapWithApp(
            MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.2),
              ),
              child: ChangePasswordScreen(
                key: ValueKey('change_pw_$size'),
                authService: fakeAuth,
              ),
            ),
            size: size,
          ),
        );
        await tester.pump();
        expect(find.text('Change Password'), findsNWidgets(2));
        expect(find.text('Current Password'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // BVN, NIN, and vNIN verification form screens
        for (final screen in [
          BvnVerificationScreen(key: ValueKey('bvn_form_$size')),
          NinVerificationDetailsScreen(key: ValueKey('nin_form_$size')),
          VninVerificationScreen(key: ValueKey('vnin_form_$size')),
        ]) {
          await tester.pumpWidget(
            _wrapWithApp(
              MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.2),
                ),
                child: screen,
              ),
              size: size,
            ),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      }

      // Status result cards (including null-safe VninStatusWidget payload)
      await tester.pumpWidget(
        _wrapWithApp(
          ListView(
            children: [
              BvnStatusWidget(
                responsePayload: const {
                  'status': 'verified',
                  'message': 'BVN matched your profile.',
                },
                onRetry: () {},
              ),
              NinStatusWidget(
                responsePayload: const {
                  'status': 'failed',
                  'message': 'NIN did not match.',
                },
                onRetry: () {},
              ),
              VninStatusWidget(
                responsePayload: const {'summary': {}},
                onRetry: () {},
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(find.text('BVN Verification'), findsOneWidget);
      expect(find.text('NIN Verification'), findsOneWidget);
      expect(find.text('vNIN Verification'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      expect(find.text('Failed'), findsNWidgets(2));
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Retry Verification'), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets(
      'App.buildOnGenerateRoute handles notification routes safely and PlaceholderScreen renders AppHeaderBar',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        expect(
          await FirebaseMessagingService.getIOSAuthorizationStatus(),
          AuthorizationStatus.authorized,
        );
        expect(
          await FirebaseMessagingService.requestIOSPushPermissionAndSync(),
          AuthorizationStatus.authorized,
        );

        await tester.pumpWidget(
          _wrapWithApp(const PlaceholderScreen(title: 'Property Details')),
        );
        await tester.pump();

        expect(find.byType(AppHeaderBar), findsOneWidget);
        expect(find.text('Property Details'), findsOneWidget);

        final ctx = tester.element(find.byType(PlaceholderScreen));

        final missingChatRoute = App.buildOnGenerateRoute(
          const RouteSettings(name: '/chat'),
        ) as MaterialPageRoute<dynamic>;
        expect(missingChatRoute.builder(ctx), isA<ChatListScreen>());

        final validChatRoute = App.buildOnGenerateRoute(
          const RouteSettings(
            name: '/chat',
            arguments: {'conversationId': 'conv-42', 'senderName': 'Ada'},
          ),
        ) as MaterialPageRoute<dynamic>;
        expect(validChatRoute.builder(ctx), isA<ConversationScreen>());

        final missingTxRoute = App.buildOnGenerateRoute(
          const RouteSettings(name: '/transaction_details'),
        ) as MaterialPageRoute<dynamic>;
        expect(missingTxRoute.builder(ctx), isA<TransactionsScreen>());

        final validTxRoute = App.buildOnGenerateRoute(
          const RouteSettings(
            name: '/transaction_details',
            arguments: {'transactionId': '99', 'transactionTitle': 'Deposit'},
          ),
        ) as MaterialPageRoute<dynamic>;
        expect(validTxRoute.builder(ctx), isA<TransactionDetailsScreen>());

        final bookingRoute = App.buildOnGenerateRoute(
          const RouteSettings(name: '/booking_details'),
        ) as MaterialPageRoute<dynamic>;
        expect(bookingRoute.builder(ctx), isA<MyScheduleScreen>());

        final propRoute = App.buildOnGenerateRoute(
          const RouteSettings(name: '/property_details'),
        ) as MaterialPageRoute<dynamic>;
        expect(propRoute.builder(ctx), isA<PlaceholderScreen>());

        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'NeloDecimalFormatter caps digit length safely and Deposit/Withdrawal enforce max limits',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final formatter = NeloDecimalFormatter();
        const prev = TextEditingValue(text: '1,234,567,890');
        final overflowing = formatter.formatEditUpdate(
          prev,
          const TextEditingValue(text: '12345678901'),
        );
        expect(overflowing.text, prev.text);

        await tester.pumpWidget(
          _wrapWithApp(
            DepositScreen(walletService: _FakeWalletService()),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, '20000000');
        await tester.pump();
        expect(
          find.text('Maximum deposit is ₦10,000,000 per transaction'),
          findsOneWidget,
        );

        await tester.pumpWidget(
          _wrapWithApp(
            WithdrawScreen(
              walletService: _FakeWalletService(),
              withdrawalService: _FakeWithdrawalService(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Proceed'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).first, '12000000');
        await tester.pump();
        expect(
          find.text('Maximum withdrawal is ₦10,000,000 per transaction'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      },
    );

    testWidgets(
      'DepositPaymentWebViewScreen cancels directly from X button without Leave Checkout modal and detects cancel URLs',
      (tester) async {
        expect(
          DepositPaymentWebViewScreen.isCancelUrl('https://checkout.paystack.com/?status=cancelled'),
          isTrue,
        );
        expect(
          DepositPaymentWebViewScreen.isCancelUrl('https://example.com/cancel?reference=DEP_1'),
          isTrue,
        );
        expect(
          DepositPaymentWebViewScreen.isCancelUrl('https://standard.paystack.co/close'),
          isFalse,
        );

        bool? result;
        await tester.pumpWidget(
          _wrapWithApp(
            Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    result = await Navigator.of(context).push<bool>(
                      MaterialPageRoute<bool>(
                        builder: (_) => DepositPaymentWebViewScreen(
                          authorizationUrl: '',
                          reference: 'DEP_1',
                          walletService: _FakeWalletService(),
                        ),
                      ),
                    );
                  },
                  child: const Text('Open Deposit Checkout'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Deposit Checkout'));
        await tester.pumpAndSettle();

        expect(find.byType(DepositPaymentWebViewScreen), findsOneWidget);
        await tester.tap(find.byIcon(FeatherIcons.x));
        await tester.pumpAndSettle();

        expect(result, isFalse);
        expect(find.text('Leave Checkout?'), findsNothing);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(DepositPaymentWebViewScreen), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

class _WithdrawalDetailsWalletService extends _FakeWalletService {
  @override
  Future<Map<String, dynamic>> getTransactionDetails(int id) async {
    return {
      'success': true,
      'data': {
        'id': id,
        'type': 'withdrawal',
        'is_credit': false,
        'status': 'pending',
        'amount': 1200,
        'fee': 100,
        'net_amount': 1100,
        'balance_before': 23871,
        'balance_after': 22671,
        'reference': 'WDR_6a1a73365044c_1780118326',
        'description': 'Withdrawal to Sterling Bank - ******6459',
        'created_at': '2026-05-30T05:18:00Z',
      },
    };
  }
}

class _FakeLeadsService extends LeadsService {
  @override
  Future<Map<String, dynamic>> fetchLeads() async {
    return {
      'success': true,
      'data': [
        {
          'id': 1,
          'user_id': 201,
          'property_id': 11,
          'user': {
            'id': 1,
            'user_id': 201,
            'first_name': 'Amaka',
            'last_name': 'Osei',
          },
          'property': {
            'id': 11,
            'title': 'Modern Lekki Duplex',
            'address': 'Lekki Phase 1, Lagos',
            'price': '85000000',
          },
        },
        {
          'id': 2,
          'user_id': 202,
          'property_id': 12,
          'user': {
            'id': 2,
            'user_id': 202,
            'first_name': 'Tunde',
            'last_name': 'Bakare',
          },
          'property': {
            'id': 12,
            'title': 'VI Studio Apartment',
            'address': 'Victoria Island, Lagos',
            'price': '45000000',
          },
        },
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> fetchFollowers() async {
    final recent = DateTime.now().subtract(const Duration(hours: 3)).toIso8601String();
    return {
      'success': true,
      'data': [
        {
          'id': 1,
          'user_id': 301,
          'created_at': recent,
          'user': {
            'id': 1,
            'user_id': 301,
            'first_name': 'Chidi',
            'last_name': 'Nwosu',
          },
        },
        {
          'id': 2,
          'user_id': 302,
          'created_at': recent,
          'user': {
            'id': 2,
            'user_id': 302,
            'first_name': 'Sadiq',
            'last_name': 'Bello',
          },
        },
      ],
    };
  }
}

class _RichCarouselPlanService extends _FakePlanService {
  int restoreCalls = 0;

  @override
  Future<List<AgentPlan>> fetchPlans() async {
    return [
      AgentPlan(
        id: 1,
        name: 'Starter',
        propertyLimit: 5,
        price: 5000,
        description: 'Essential tools for independent agents.',
        features: const [
          'Up to 5 active property listings',
          'Standard map visibility',
          'Direct client messaging',
        ],
      ),
      AgentPlan(
        id: 2,
        name: 'Standard',
        propertyLimit: 20,
        price: 12000,
        description: 'Built for active agents growing their portfolio.',
        features: const [
          'Up to 20 active property listings',
          'Priority lead notifications',
          'Featured map badge placement',
        ],
      ),
      AgentPlan(
        id: 3,
        name: 'Premium',
        propertyLimit: 100,
        price: 25000,
        description: 'Maximum exposure and unlimited workflow speed.',
        features: const [
          'Up to 100 active property listings',
          'Top search & map placement',
          'Dedicated agent support',
        ],
      ),
    ];
  }

  @override
  Future<double> fetchPlatformFee() async => 300.0;

  @override
  Future<void> restorePurchases() async {
    restoreCalls += 1;
  }
}

class _RichTransactionsWalletService extends _FakeWalletService {
  @override
  Future<Map<String, dynamic>> getTransactions({
    int page = 1,
    int perPage = 20,
    String? type,
  }) async {
    final now = DateTime.now().toIso8601String();
    final yesterday =
        DateTime.now().subtract(const Duration(days: 1)).toIso8601String();
    return {
      'success': true,
      'transactions': [
        {
          'id': 1,
          'transaction_type': 'escrow_release',
          'description': 'Escrow Release',
          'amount': 50000,
          'is_credit': true,
          'status': 'success',
          'reference': 'TX-ESC-1122',
          'created_at': now,
        },
        {
          'id': 2,
          'transaction_type': 'withdrawal',
          'description': 'Bank Payout',
          'amount': 20000,
          'is_credit': false,
          'status': 'success',
          'reference': 'TX-WDR-9988',
          'created_at': now,
        },
        {
          'id': 3,
          'transaction_type': 'deposit',
          'description': 'Pending Wallet Credit',
          'amount': 15000,
          'is_credit': true,
          'status': 'pending',
          'reference': 'TX-DEP-3344',
          'created_at': yesterday,
        },
      ],
      'pagination': {'current_page': 1, 'last_page': 1},
    };
  }
}

class _LivePropertyService extends PropertyService {
  final int updatedViewCount;
  String? fetchedPropertyId;

  _LivePropertyService({required this.updatedViewCount});

  @override
  Future<Map<String, dynamic>> getProperty(String propertyId) async {
    fetchedPropertyId = propertyId;
    return {
      'success': true,
      'property': Property(
        id: 1,
        propertyId: propertyId,
        agentId: 9001,
        title: 'Skyline Villa',
        type: 'Duplex',
        location: 'Victoria Island, Lagos',
        listingType: 'For Sale',
        price: 150000000,
        beds: 4,
        baths: 4,
        description: 'Bright residence with pool.',
        status: 'Active',
        isFeatured: false,
        isVerified: true,
        viewCount: updatedViewCount,
        inspectionBookingCount: 1,
        leadsCount: 2,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 1),
      ),
    };
  }
}

class _FakeAgentProfileService extends AgentProfileService {
  @override
  Future<Map<String, dynamic>> getAgentProfile() async {
    return {
      'success': true,
      'data': {
        'data': {
          'agent': {'agent_id': 900001, 'first_name': 'Jane', 'last_name': 'Doe'},
          'agent_information': {'profile_picture_url': ''},
        },
      },
    };
  }
}

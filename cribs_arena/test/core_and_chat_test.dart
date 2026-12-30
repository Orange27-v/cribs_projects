import 'package:cribs_arena/core/theme/app_theme.dart';
import 'package:cribs_arena/core/utils/formatters.dart';
import 'package:cribs_arena/models/agent.dart';
import 'package:cribs_arena/features/chat/models/chat_models.dart';
import 'package:cribs_arena/features/chat/widgets/chat_input_bar.dart';
import 'package:cribs_arena/features/chat/widgets/chat_list_tile.dart';
import 'package:cribs_arena/features/chat/widgets/location_message_card.dart';
import 'package:cribs_arena/features/chat/widgets/message_bubble.dart';
import 'package:cribs_arena/features/chat/widgets/property_message_card.dart';
import 'package:cribs_arena/services/property_service.dart';
import 'package:cribs_arena/widgets/content_card.dart';
import 'package:cribs_arena/widgets/status_badge.dart';
import 'package:cribs_arena/widgets/widgets.dart';
import 'package:feather_icons/feather_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppFormatters', () {
    test('formats currency, compact currency, distances, and storage URLs', () {
      expect(AppFormatters.formatNaira(8500000), '₦8,500,000');
      expect(AppFormatters.formatCompactNaira(85500000), '₦85.5M');
      expect(AppFormatters.formatCompactNaira(250000), '₦250K');
      expect(AppFormatters.formatDistance(0.45), '450m');
      expect(AppFormatters.formatDistance(3.25), '3.3km');
      expect(
        AppFormatters.resolveStorageUrl('property_images/a.jpg',
            isProperty: true),
        'https://api-n9.cribsarena.com/storage/property_images/a.jpg',
      );
      expect(
        AppFormatters.resolveStorageUrl('https://cdn.example.com/pic.png'),
        'https://cdn.example.com/pic.png',
      );
    });
  });

  group('Pagination & Chat Models', () {
    test('PropertyListResponse computes pagination boundaries', () {
      final page1 = PropertyListResponse(
        data: const [],
        currentPage: 1,
        lastPage: 3,
        total: 52,
      );
      expect(page1.hasNextPage, isTrue);
      expect(page1.hasPreviousPage, isFalse);

      final page3 = PropertyListResponse(
        data: const [],
        currentPage: 3,
        lastPage: 3,
        total: 52,
      );
      expect(page3.hasNextPage, isFalse);
      expect(page3.hasPreviousPage, isTrue);
    });

    test('ChatMessage parses property JSON string and location coordinates', () {
      final propMsg = ChatMessage.fromJson({
        '_id': 'm1',
        'senderId': 'user_10',
        'text': 'Shared a property',
        'messageType': 'property',
        'propertyData':
            '{"id":"606490","title":"4 Bed Duplex","type":"Duplex","location":"Lekki","price":85000000,"beds":4,"baths":4,"images":["a.jpg"],"listingType":"For Sale"}',
        'timestamp': '2026-12-30T06:00:00.000Z',
      }, 'user_10');

      expect(propMsg.sender, MessageSender.user);
      expect(propMsg.messageType, MessageType.property);
      expect(propMsg.propertyData?.propertyId, '606490');
      expect(propMsg.propertyData?.beds, 4);

      final locMsg = ChatMessage.fromJson({
        '_id': 'm2',
        'senderId': 'agent_22',
        'text': 'Location: 6.4474, 3.4723',
        'timestamp': '2026-12-30T06:01:00.000Z',
      }, 'user_10');

      expect(locMsg.sender, MessageSender.other);
      expect(locMsg.messageType, MessageType.location);
      expect(locMsg.parsedLocation?['lat'], 6.4474);
      expect(locMsg.parsedLocation?['lon'], 3.4723);
    });
  });

  group('Modular UI & Chat Widgets', () {
    testWidgets('ContentCard renders title, badge, and view-all action',
        (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ContentCard(
              title: 'Recommended Agents',
              badgeCount: 5,
              onViewAll: () => tapped = true,
              child: const Text('Card Body'),
            ),
          ),
        ),
      );

      expect(find.text('Recommended Agents'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('See all'), findsOneWidget);
      expect(find.text('Card Body'), findsOneWidget);

      await tester.tap(find.text('See all'));
      expect(tapped, isTrue);
    });

    testWidgets('StatusBadge renders text and icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: StatusBadge(
              text: 'Verified',
              icon: Icons.verified_rounded,
            ),
          ),
        ),
      );
      expect(find.text('Verified'), findsOneWidget);
      expect(find.byIcon(Icons.verified_rounded), findsOneWidget);
    });

    testWidgets('Chat widgets render and ChatInputBar dispatches trimmed text',
        (tester) async {
      String? sentText;
      const summary = ChatSummary(
        id: 'c1',
        otherParticipantId: 'agent_9',
        imageUrl: '',
        name: 'Tunde Bakare',
        message: 'Available for inspection tomorrow',
        time: '10:30 AM',
        unreadCount: 2,
        isOnline: true,
        tags: ['Lekki Phase 1'],
      );
      final locMsg = ChatMessage.fromJson({
        '_id': 'm3',
        'senderId': 'user_10',
        'text': 'Location: 6.4474, 3.4723',
        'timestamp': '2026-12-30T06:01:00.000Z',
        '_deliveryStatus': 'sending',
      }, 'user_10');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  ChatListTile(
                    chat: summary,
                    onTap: () {},
                    onTagsUpdated: () {},
                  ),
                  const DateSeparator(label: 'Today'),
                  TextMessageBubble(
                    message: ChatMessage(
                      id: 'm4',
                      text: 'Hello Tunde',
                      sender: MessageSender.user,
                      time: '10:31 AM',
                      deliveryStatus: MessageDeliveryStatus.sent,
                    ),
                    isUser: true,
                  ),
                  LocationMessageCard(message: locMsg, isUser: true),
                  ChatInputBar(
                    recipientName: 'Tunde',
                    onSendLocation: (_) {},
                    onSendMessage: (txt) => sentText = txt,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Tunde Bakare'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Lekki Phase 1'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Hello Tunde', findRichText: true), findsOneWidget);
      expect(find.text('Shared Location'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '  See you at 2pm  ');
      await tester.pump();
      await tester.tap(find.byIcon(FeatherIcons.send));
      expect(sentText, 'See you at 2pm');
    });

    testWidgets(
        'PropertyMessageCard and getResolvedImageProvider never pass asset placeholders to NetworkImage',
        (tester) async {
      expect(
        getResolvedImageProvider('assets/images/property_skeleton.jpg',
            isProperty: true),
        isA<AssetImage>(),
      );
      expect(
        getResolvedImageProvider('/assets/images/property_skeleton.jpg',
            isProperty: true),
        isA<AssetImage>(),
      );

      final propertyMsg = ChatMessage.fromJson({
        '_id': 'pm1',
        'senderId': 'agent_9',
        'text': 'Shared a property',
        'messageType': 'property',
        'propertyData': {
          'id': '10',
          'title': '2 Bedroom Flat',
          'location': 'Yaba, Lagos',
          'listingType': 'For Rent',
          'images': ['assets/images/property_skeleton.jpg'],
        },
        'timestamp': '2026-12-30T06:00:00.000Z',
      }, 'user_10');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PropertyMessageCard(
              message: propertyMsg,
              isUser: false,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.byIcon(FeatherIcons.home), findsOneWidget);
      expect(find.text('2 Bedroom Flat'), findsOneWidget);
    });

    test('Agent.fromJson parses properties_count and fallback listing counts',
        () {
      final fromCount = Agent.fromJson({
        'id': 12,
        'agent_id': '990100',
        'first_name': 'Chidi',
        'last_name': 'Okafor',
        'properties_count': 7,
      });
      expect(fromCount.propertiesCount, 7);
      expect(fromCount.toJson()['properties_count'], 7);

      final fromZero = Agent.fromJson({
        'id': 13,
        'agent_id': '990101',
        'properties_count': '0',
      });
      expect(fromZero.propertiesCount, 0);

      final fromList = Agent.fromJson({
        'id': 14,
        'agent_id': '990102',
        'properties': [
          {'id': 1},
          {'id': 2},
        ],
      });
      expect(fromList.propertiesCount, 2);
    });
  });
}

import 'package:cribs_agents/core/utils/formatters.dart';
import 'package:cribs_agents/features/chat/widgets/location_message_tile.dart';
import 'package:cribs_agents/services/auth_service.dart';
import 'package:cribs_agents/widgets/full_screen_image_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  group('AppFormatters.resolveStorageUrl', () {
    test('avoids double slashes and keeps full URLs intact', () {
      expect(
        AppFormatters.resolveStorageUrl('https://cdn.example.com/a.jpg'),
        'https://cdn.example.com/a.jpg',
      );
      expect(
        AppFormatters.resolveStorageUrl('/storage/property_images/home.jpg'),
        'https://api-n9.cribsarena.com/storage/property_images/home.jpg',
      );
      expect(
        AppFormatters.resolveStorageUrl('home.jpg', isProperty: true),
        'https://api-n9.cribsarena.com/storage/property_images/home.jpg',
      );
      expect(
        AppFormatters.resolveStorageUrl('avatar.jpg', isProperty: false),
        'https://api-n9.cribsarena.com/storage/profile_pictures/avatar.jpg',
      );
      expect(
        AppFormatters.resolveStorageUrl(
          '/property_images/pic.jpg',
          isProperty: true,
        ).contains('//storage'),
        isFalse,
      );
    });
  });

  group('FullScreenImageViewer', () {
    test('isPlaceholder detects empty and fallback assets', () {
      expect(FullScreenImageViewer.isPlaceholder(null), isTrue);
      expect(FullScreenImageViewer.isPlaceholder(''), isTrue);
      expect(
        FullScreenImageViewer.isPlaceholder(
          'assets/images/property_skeleton.jpg',
        ),
        isTrue,
      );
      expect(
        FullScreenImageViewer.isPlaceholder('default_profile.jpg'),
        isTrue,
      );
      expect(
        FullScreenImageViewer.isPlaceholder('property_images/house1.jpg'),
        isFalse,
      );
    });

    testWidgets('openOrToast does not navigate when only placeholders exist',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  FullScreenImageViewer.openOrToast(
                    context,
                    images: const ['assets/images/property_skeleton.jpg'],
                    propertyTitle: 'Test Villa',
                  );
                },
                child: const Text('Inspect'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Inspect'));
      await tester.pump();
      expect(find.byType(FullScreenImageViewer), findsNothing);
      await tester.pump(const Duration(seconds: 4));
    });
  });

  group('AuthService.needsProfileOnboarding', () {
    test('flags missing phone, area, role, or terms', () {
      expect(AuthService.needsProfileOnboarding(null), isTrue);
      expect(
        AuthService.needsProfileOnboarding({
          'phone': '+2348012345678',
          'area': 'Lekki, Lagos',
          'role': 'Agent',
          'agreed_to_terms_version': '1.0',
        }),
        isFalse,
      );
      expect(
        AuthService.needsProfileOnboarding({
          'phone': '',
          'area': 'Lagos',
          'role': 'Agent',
          'agreed_to_terms_version': '1.0',
        }),
        isTrue,
      );
    });
  });

  group('LocationMessageTile', () {
    testWidgets('renders shared coordinates without heavy platform map',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: LocationMessageTile(
                latitude: 6.4541,
                longitude: 3.3947,
                time: '10:30 AM',
                isMe: true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Shared Location'), findsOneWidget);
      expect(find.text('6.4541, 3.3947'), findsOneWidget);
      expect(find.text('10:30 AM'), findsOneWidget);
    });
  });
}

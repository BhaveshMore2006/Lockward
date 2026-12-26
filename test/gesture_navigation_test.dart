import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lockward/app/data/models/vault_item.dart';
import 'package:lockward/app/data/services/session_security_service.dart';
import 'package:lockward/app/data/services/vault_service.dart';
import 'package:lockward/app/modules/home/controllers/home_controller.dart';
import 'package:lockward/app/modules/home/views/home_view.dart';
import 'package:lockward/app/modules/home/views/tabs/passwords_tab_view.dart';
import 'package:lockward/app/modules/home/widgets/swipeable_password_tile.dart';
import 'package:lockward/app/routes/app_pages.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Password Swipe & Blank-Screen Profile Gesture Tests', () {
    testWidgets('SwipeablePasswordTile triggers edit on right swipe and delete on left swipe without firing parent swipe-right',
        (tester) async {
      int editCount = 0;
      int deleteCount = 0;
      int profileSwipeCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SwipeRightDetector(
              behavior: HitTestBehavior.opaque,
              onSwipeRight: () => profileSwipeCount++,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwipeablePasswordTile(
                    itemKey: const ValueKey('item_1'),
                    onEdit: () => editCount++,
                    onDelete: () async {
                      deleteCount++;
                      return false;
                    },
                    child: const ListTile(
                      title: Text('GitHub'),
                      subtitle: Text('octocat@github.com'),
                    ),
                  ),
                  const Expanded(child: SizedBox.expand()),
                ],
              ),
            ),
          ),
        ),
      );

      // Swipe right directly on the password tile -> Edit only, NOT Profile.
      await tester.drag(find.text('GitHub'), const Offset(300, 0));
      await tester.pumpAndSettle();

      expect(editCount, 1);
      expect(deleteCount, 0);
      expect(profileSwipeCount, 0);

      // Swipe left directly on the password tile -> Delete only.
      await tester.drag(find.text('GitHub'), const Offset(-300, 0));
      await tester.pumpAndSettle();

      expect(editCount, 1);
      expect(deleteCount, 1);
      expect(profileSwipeCount, 0);

      // Swipe right on blank space below -> Profile opens.
      await tester.dragFrom(const Offset(100, 400), const Offset(220, 0));
      await tester.pumpAndSettle();

      expect(profileSwipeCount, 1);
    });

    testWidgets('PasswordsTabView blank screen navigates to profile on right swipe and ignores left swipe',
        (tester) async {
      Get.testMode = true;
      addTearDown(Get.reset);

      Get.put(VaultService());
      Get.put(HomeController());

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/',
          getPages: [
            GetPage(name: '/', page: () => const PasswordsTabView()),
            GetPage(
              name: Routes.PROFILE_PAGE,
              page: () => const Scaffold(body: Text('Profile Screen')),
            ),
          ],
        ),
      );

      expect(find.text('No passwords yet'), findsOneWidget);

      // Left swipe on blank screen should not navigate to Profile.
      await tester.dragFrom(const Offset(300, 300), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(find.text('Profile Screen'), findsNothing);

      // Right swipe on blank screen navigates to Profile.
      await tester.dragFrom(const Offset(50, 300), const Offset(220, 0));
      await tester.pumpAndSettle();
      expect(find.text('Profile Screen'), findsOneWidget);
    });

    testWidgets('PasswordsTabView with items opens profile when swiping right on blank area below list',
        (tester) async {
      Get.testMode = true;
      addTearDown(Get.reset);

      final vaultService = Get.put(VaultService());
      Get.put(HomeController());

      vaultService.items.add(
        VaultItem(
          itemId: 'v1',
          websiteTitle: 'Steam',
          username: 'player1',
          password: 'SecretPassword123!',
          categoryName: 'Entertainment',
          link: 'steam.com',
          brandColor: Colors.blue,
          iconLetter: 'S',
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/',
          getPages: [
            GetPage(name: '/', page: () => const PasswordsTabView()),
            GetPage(
              name: Routes.PROFILE_PAGE,
              page: () => const Scaffold(body: Text('Profile Screen')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Steam'), findsOneWidget);

      // Swipe right in blank space below the single list item.
      await tester.dragFrom(const Offset(50, 500), const Offset(220, 0));
      await tester.pumpAndSettle();

      expect(find.text('Profile Screen'), findsOneWidget);
    });

    testWidgets(
        'HomeView swipes left/right between Home, Analysis, Search, and Settings while preserving Home right-swipe to Profile',
        (tester) async {
      Get.testMode = true;
      addTearDown(Get.reset);

      Get.put(VaultService());
      final sessionService = Get.put(SessionSecurityService());
      final homeController = Get.put(HomeController());

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: '/',
          getPages: [
            GetPage(name: '/', page: () => const HomeView()),
            GetPage(
              name: Routes.PROFILE_PAGE,
              page: () => const Scaffold(body: Text('Profile Screen')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(homeController.currentTabIndex.value, 0);

      // On Home (0) blank screen: swipe right keeps opening Profile (unchanged).
      await tester.dragFrom(const Offset(50, 300), const Offset(220, 0));
      await tester.pumpAndSettle();
      expect(find.text('Profile Screen'), findsOneWidget);

      Get.back();
      await tester.pumpAndSettle();
      expect(homeController.currentTabIndex.value, 0);

      // Swipe left: Home (0) -> Analysis (1) -> Search (2) -> Setting (3).
      await tester.dragFrom(const Offset(350, 300), const Offset(-220, 0));
      await tester.pumpAndSettle();
      expect(homeController.currentTabIndex.value, 1);

      await tester.dragFrom(const Offset(350, 300), const Offset(-220, 0));
      await tester.pumpAndSettle();
      expect(homeController.currentTabIndex.value, 2);

      await tester.dragFrom(const Offset(350, 420), const Offset(-220, 0));
      await tester.pumpAndSettle();
      expect(homeController.currentTabIndex.value, 3);

      // Swiping left past Setting (3) stays on Setting (3).
      await tester.dragFrom(const Offset(350, 420), const Offset(-220, 0));
      await tester.pumpAndSettle();
      expect(homeController.currentTabIndex.value, 3);

      // Swipe right: Setting (3) -> Search (2) -> Analysis (1) -> Home (0).
      await tester.dragFrom(const Offset(50, 420), const Offset(220, 0));
      await tester.pumpAndSettle();
      expect(homeController.currentTabIndex.value, 2);

      await tester.dragFrom(const Offset(50, 420), const Offset(220, 0));
      await tester.pumpAndSettle();
      expect(homeController.currentTabIndex.value, 1);

      await tester.dragFrom(const Offset(50, 300), const Offset(220, 0));
      await tester.pumpAndSettle();
      expect(homeController.currentTabIndex.value, 0);

      sessionService.onClose();
      Get.reset();
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lockward/app/data/services/settings_service.dart';
import 'package:lockward/core/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Theme Preference & AppTheme Tests', () {
    test('SettingsService.resolveThemeMode maps persisted strings to ThemeMode', () {
      expect(SettingsService.resolveThemeMode('Light'), ThemeMode.light);
      expect(SettingsService.resolveThemeMode('Dark'), ThemeMode.dark);
      expect(SettingsService.resolveThemeMode('dark'), ThemeMode.dark);
      expect(SettingsService.resolveThemeMode('System'), ThemeMode.system);
      expect(SettingsService.resolveThemeMode(null), ThemeMode.light);
      expect(SettingsService.resolveThemeMode('unknown'), ThemeMode.light);
    });

    test('AppTheme defines distinct light and dark palettes', () {
      expect(AppTheme.lightTheme.brightness, Brightness.light);
      expect(AppTheme.lightTheme.scaffoldBackgroundColor, Colors.white);

      expect(AppTheme.darkTheme.brightness, Brightness.dark);
      expect(AppTheme.darkTheme.scaffoldBackgroundColor, AppTheme.darkBackground);
      expect(AppTheme.darkTheme.cardColor, AppTheme.darkSurface);
    });

    testWidgets('Get.changeThemeMode switches GetMaterialApp between light and dark themes', (tester) async {
      Get.testMode = true;
      addTearDown(Get.reset);

      late BuildContext capturedContext;

      await tester.pumpWidget(
        GetMaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.light,
          home: Builder(
            builder: (context) {
              capturedContext = context;
              return const Scaffold(body: Text('Theme Probe'));
            },
          ),
        ),
      );

      expect(Theme.of(capturedContext).brightness, Brightness.light);
      expect(Theme.of(capturedContext).scaffoldBackgroundColor, Colors.white);

      Get.changeThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      expect(Theme.of(capturedContext).brightness, Brightness.dark);
      expect(Theme.of(capturedContext).scaffoldBackgroundColor, AppTheme.darkBackground);

      Get.changeThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();

      expect(Theme.of(capturedContext).brightness, Brightness.light);
      expect(Theme.of(capturedContext).scaffoldBackgroundColor, Colors.white);
    });
  });
}

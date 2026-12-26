import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:device_preview/device_preview.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app/data/services/auth_service.dart';
import 'app/data/services/category_service.dart';
import 'app/data/services/crypto_service.dart';
import 'app/data/services/screen_security_service.dart';
import 'app/data/services/session_security_service.dart';
import 'app/data/services/settings_service.dart';
import 'app/data/services/vault_service.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'app/routes/app_pages.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ScreenSecurityService.setSecureMode(true);

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.dumpErrorToConsole(details);
  };

  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint("dotenv load warning: $e");
  }

  // Initialize CryptoService strictly in volatile RAM before Firebase services
  Get.put(CryptoService(), permanent: true);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e, stack) {
    debugPrint("Firebase init error: $e\n$stack");
  }

  try {
    Get.put(AuthService(), permanent: true);
  } catch (e, stack) {
    debugPrint("AuthService init error: $e\n$stack");
  }

  try {
    Get.put(CategoryService(), permanent: true);
  } catch (e, stack) {
    debugPrint("CategoryService init error: $e\n$stack");
  }

  try {
    Get.put(SettingsService(), permanent: true);
  } catch (e, stack) {
    debugPrint("SettingsService init error: $e\n$stack");
  }

  try {
    Get.put(VaultService(), permanent: true);
  } catch (e, stack) {
    debugPrint("VaultService init error: $e\n$stack");
  }

  try {
    // Initialize SessionSecurityService globally (Inactivity & Background auto-lock)
    Get.put(SessionSecurityService(), permanent: true);
  } catch (e, stack) {
    debugPrint("SessionSecurityService init error: $e\n$stack");
  }

  runApp(
    LockwardApp()
  );
}

class LockwardApp extends StatelessWidget {
  const LockwardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,

      title: "Lockward",

      // Device Preview settings with global Inactivity Touch Watchdog
      builder: (context, child) {
        final previewChild = DevicePreview.appBuilder(context, child);
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) {
            if (Get.isRegistered<SessionSecurityService>()) {
              SessionSecurityService.to.recordUserActivity();
            }
          },
          child: previewChild,
        );
      },
      locale: DevicePreview.locale(context),

      initialRoute: AppPages.INITIAL,
      getPages: AppPages.routes,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: Get.isRegistered<SettingsService>()
          ? SettingsService.to.currentThemeMode
          : ThemeMode.light,
    );
  }
}

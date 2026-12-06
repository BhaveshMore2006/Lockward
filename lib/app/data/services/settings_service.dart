import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../models/settings_model.dart';
import 'crypto_service.dart';

class SettingsService extends GetxService {
  static SettingsService get to => Get.find();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  final Rx<SettingsModel?> settings = Rx<SettingsModel?>(null);
  Timer? _autoLockTimer;
  Timer? _clipboardTimer;

  @override
  void onInit() {
    super.onInit();
    try {
      _auth.authStateChanges().listen((User? user) {
        if (user != null) {
          _listenToUserSettings(user.uid);
          resetAutoLockTimer();
        } else {
          _cancelTimers();
          settings.value = null;
        }
      });
    } catch (e) {
      debugPrint('SettingsService onInit warning: $e');
    }
  }

  void _listenToUserSettings(String uid) {
    _firestore.collection('settings').doc(uid).snapshots().listen((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        settings.value = SettingsModel.fromMap(snapshot.data()!, snapshot.id);
      } else {
        // Initialize default 1:1 settings for user
        final defaults = SettingsModel.defaultSettings(uid);
        _firestore.collection('settings').doc(uid).set(defaults.toMap());
        settings.value = defaults;
      }
    }, onError: (e) {
      debugPrint('Error listening to user settings: $e');
      settings.value = SettingsModel.defaultSettings(uid);
    });
  }

  Future<void> updateSettings(SettingsModel newSettings) async {
    final user = _auth.currentUser;
    if (user == null) return;
    settings.value = newSettings;
    await _firestore
        .collection('settings')
        .doc(user.uid)
        .set(newSettings.toMap(), SetOptions(merge: true));
  }

  Future<void> toggleBiometric(bool enabled) async {
    final current = settings.value ?? SettingsModel.defaultSettings(_auth.currentUser?.uid ?? '');
    await updateSettings(current.copyWith(biometricEnabled: enabled));
  }

  Future<void> setAutoLockTimeout(int seconds) async {
    final current = settings.value ?? SettingsModel.defaultSettings(_auth.currentUser?.uid ?? '');
    await updateSettings(current.copyWith(autoLockTimeout: seconds));
    resetAutoLockTimer();
  }

  Future<void> toggleClipboardClear(bool enabled) async {
    final current = settings.value ?? SettingsModel.defaultSettings(_auth.currentUser?.uid ?? '');
    await updateSettings(current.copyWith(clipboardClearEnabled: enabled));
  }

  Future<void> setThemeMode(String theme) async {
    final current = settings.value ?? SettingsModel.defaultSettings(_auth.currentUser?.uid ?? '');
    await updateSettings(current.copyWith(themeMode: theme));
  }

  /// Client-side Security Enforcement: 30-second Auto-Lock
  void resetAutoLockTimer() {
    _autoLockTimer?.cancel();
    final timeoutSeconds = settings.value?.autoLockTimeout ?? 30;
    if (timeoutSeconds <= 0) return;

    _autoLockTimer = Timer(Duration(seconds: timeoutSeconds), () {
      _enforceAutoLock();
    });
  }

  void _enforceAutoLock() {
    debugPrint('Security: Auto-lock triggered. Wiping volatile RAM master key.');
    try {
      CryptoService.to.wipeMasterKey();
    } catch (_) {}
  }

  /// Client-side Security Enforcement: Auto-Clear System Clipboard
  void scheduleClipboardClear() {
    final enabled = settings.value?.clipboardClearEnabled ?? true;
    if (!enabled) return;

    _clipboardTimer?.cancel();
    _clipboardTimer = Timer(const Duration(seconds: 30), () async {
      await Clipboard.setData(const ClipboardData(text: ''));
      debugPrint('Security: Clipboard cleared automatically');
    });
  }

  void _cancelTimers() {
    _autoLockTimer?.cancel();
    _clipboardTimer?.cancel();
  }

  @override
  void onClose() {
    _cancelTimers();
    super.onClose();
  }
}

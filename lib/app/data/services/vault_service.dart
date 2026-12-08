import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../models/metadata_model.dart';
import '../models/vault_item.dart';
import 'category_service.dart';
import 'crypto_service.dart';
import 'settings_service.dart';

class VaultService extends GetxService {
  static VaultService get to => Get.find();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  final RxList<VaultItem> items = <VaultItem>[].obs;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _vaultSub;
  StreamSubscription<User?>? _authSub;
  Timer? _clipboardTimer;

  @override
  void onInit() {
    super.onInit();
    try {
      _authSub = _auth.authStateChanges().listen((User? user) {
        _vaultSub?.cancel();
        _vaultSub = null;
        if (user != null) {
          _listenToVaultItems(user.uid);
        } else {
          items.clear();
        }
      });
    } catch (e) {
      debugPrint('VaultService authStateChanges init warning: $e');
    }

    if (Get.isRegistered<CryptoService>()) {
      ever<bool>(CryptoService.to.isUnlocked, (unlocked) {
        if (unlocked) {
          redecryptVaultItems();
        } else {
          _maskInMemoryItems();
        }
      });
    }
  }

  @override
  void onClose() {
    _vaultSub?.cancel();
    _authSub?.cancel();
    _clipboardTimer?.cancel();
    super.onClose();
  }

  void _maskInMemoryItems() {
    if (items.isEmpty) return;
    items.assignAll(
      items
          .map((item) => item.copyWith(username: '', password: '••••••••'))
          .toList(),
    );
  }

  /// Re-decrypt already-loaded vault items once the volatile RAM master key is available
  Future<void> redecryptVaultItems() async {
    if (items.isEmpty || !Get.isRegistered<CryptoService>() || !CryptoService.to.hasMasterKey) {
      return;
    }
    final List<VaultItem> hydrated = [];
    for (final item in items) {
      hydrated.add(await _decryptAndHydrateItem(item));
    }
    hydrated.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    items.assignAll(hydrated);
  }

  /// Re-encrypt all Firestore vault items with a rotated key (used on password change)
  Future<void> reencryptAllItems({
    required Uint8List oldKey,
    required Uint8List newKey,
  }) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final crypto = CryptoService.to;
    final snapshot = await _firestore
        .collection('vault_items')
        .where('user_id', isEqualTo: user.uid)
        .get();

    const batchLimit = 400;
    var batch = _firestore.batch();
    var ops = 0;

    for (final doc in snapshot.docs) {
      final raw = VaultItem.fromFirestoreMap(doc.data(), doc.id);
      if (raw.encryptedPayload.isEmpty || raw.nonce.isEmpty || raw.macTag.isEmpty) {
        continue;
      }

      final decryptedMap = crypto.decryptPayload(
        ciphertextBase64: raw.encryptedPayload,
        nonceBase64: raw.nonce,
        macTagBase64: raw.macTag,
        customKey: oldKey,
      );
      final reencrypted = crypto.encryptPayload(decryptedMap, customKey: newKey);

      batch.update(doc.reference, {
        'encrypted_payload': reencrypted.ciphertext,
        'nonce': reencrypted.nonce,
        'mac_tag': reencrypted.macTag,
        'updated_at': FieldValue.serverTimestamp(),
      });
      ops++;

      if (ops >= batchLimit) {
        await batch.commit();
        batch = _firestore.batch();
        ops = 0;
      }
    }

    if (ops > 0) {
      await batch.commit();
    }
  }

  /// Listen to normalized `vault_items` table in Firestore
  /// Performs conflict-free Last-Write-Wins (LWW) syncing using `updated_at`.
  void _listenToVaultItems(String uid) {
    _vaultSub = _firestore
        .collection('vault_items')
        .where('user_id', isEqualTo: uid)
        .snapshots()
        .listen((snapshot) async {
      final List<VaultItem> loadedItems = [];

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final rawItem = VaultItem.fromFirestoreMap(data, doc.id);
        final decryptedItem = await _decryptAndHydrateItem(rawItem);
        loadedItems.add(decryptedItem);
      }

      // Sort by LWW updated_at descending and always sync `items` (including empty list)
      loadedItems.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      items.assignAll(loadedItems);

      // Check legacy subcollection only if root table is empty
      if (loadedItems.isEmpty) {
        _checkAndMigrateLegacyItems(uid);
      }
    }, onError: (e) {
      debugPrint('Error listening to vault_items: $e');
    });
  }

  /// Decrypt sensitive credentials using AES-256-GCM authenticated encryption
  Future<VaultItem> _decryptAndHydrateItem(VaultItem item) async {
    final crypto = CryptoService.to;
    final categoryName = Get.isRegistered<CategoryService>()
        ? CategoryService.to.getCategoryName(item.categoryId)
        : item.categoryName;

    // Fetch attached METADATA if available
    MetadataModel? meta = item.metadata;
    if (meta == null) {
      try {
        final metaDoc = await _firestore.collection('metadata').doc(item.itemId).get();
        if (metaDoc.exists && metaDoc.data() != null) {
          meta = MetadataModel.fromMap(metaDoc.data()!, metaDoc.id);
        }
      } catch (_) {}
    }

    // If item has AES-256-GCM ciphertext, nonce, and MAC tag
    if (item.encryptedPayload.isNotEmpty &&
        item.nonce.isNotEmpty &&
        item.macTag.isNotEmpty) {
      if (!crypto.hasMasterKey) {
        return item.copyWith(
          categoryName: categoryName,
          username: '',
          password: '••••••••',
          metadata: meta,
        );
      }

      try {
        final payload = crypto.decryptPayload(
          ciphertextBase64: item.encryptedPayload,
          nonceBase64: item.nonce,
          macTagBase64: item.macTag,
        );

        return item.copyWith(
          username: payload['username'] ?? '',
          password: payload['password'] ?? '',
          link: payload['link'] ?? '',
          categoryName: categoryName,
          autofill: payload['autofill'] ?? true,
          securityStatus: SecurityStatus.values.firstWhere(
            (e) => e.name == payload['securityStatus'],
            orElse: () => SecurityStatus.safe,
          ),
          brandColor: Color(payload['brandColor'] ?? 0xFF0057FF),
          iconLetter: payload['iconLetter'] ?? (item.websiteTitle.isNotEmpty ? item.websiteTitle[0] : 'A'),
          metadata: meta,
        );
      } catch (e) {
        debugPrint('AES-256-GCM authentication failed or tampered item ${item.itemId}: $e');
        return item.copyWith(
          categoryName: categoryName,
          password: '••••••••',
          metadata: meta,
        );
      }
    }

    return item.copyWith(
      categoryName: categoryName,
      metadata: meta,
    );
  }

  /// Add new vault item matching ERD:
  /// - VAULT_ITEMS (item_id PK UUID v4, user_id FK, category_id FK, website_title,
  ///   encrypted_payload, nonce, mac_tag, is_favourite, updated_at)
  /// - METADATA (meta_id PK, item_id FK, detected_package_name, detected_web_domain)
  Future<void> addItem(VaultItem item) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final crypto = CryptoService.to;
    final categoryName = item.categoryName.isNotEmpty ? item.categoryName : item.category;
    final categoryId = Get.isRegistered<CategoryService>()
        ? CategoryService.to.getCategoryIdByName(categoryName)
        : item.categoryId;

    final itemId = item.itemId.isNotEmpty ? item.itemId : crypto.generateUuidV4();

    // 1. Prepare sensitive data to encrypt
    final sensitiveData = {
      'username': item.username,
      'password': item.password,
      'link': item.link,
      'autofill': item.autofill,
      'securityStatus': item.securityStatus.name,
      'brandColor': item.brandColor.value,
      'iconLetter': item.iconLetter,
    };

    // 2. Perform AES-256-GCM authenticated encryption in volatile RAM
    final encrypted = crypto.encryptPayload(sensitiveData);

    // 3. Write to Firestore `vault_items` table
    final vaultData = {
      'item_id': itemId,
      'user_id': user.uid,
      'category_id': categoryId,
      'website_title': item.websiteTitle.isNotEmpty ? item.websiteTitle : item.name,
      'encrypted_payload': encrypted.ciphertext,
      'nonce': encrypted.nonce, // 12-byte IV
      'mac_tag': encrypted.macTag, // 16-byte MAC tag
      'is_favourite': item.isFavourite,
      'updated_at': FieldValue.serverTimestamp(), // LWW timestamp
    };

    await _firestore.collection('vault_items').doc(itemId).set(vaultData);

    // 4. Write to Firestore `metadata` table (1:1 with VAULT_ITEMS)
    final metaId = crypto.generateUuidV4();
    final blindDomain = crypto.generateBlindDomainHash(item.link);
    final packageName = 'com.${item.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}.app';

    final metaData = {
      'meta_id': metaId,
      'item_id': itemId,
      'user_id': user.uid,
      'detected_package_name': packageName,
      'detected_web_domain': blindDomain,
    };

    await _firestore.collection('metadata').doc(itemId).set(metaData);
  }

  /// Update vault item with AES-256-GCM re-encryption and LWW timestamp update
  Future<void> updateItem(VaultItem item) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final crypto = CryptoService.to;
    final categoryName = item.categoryName.isNotEmpty ? item.categoryName : item.category;
    final categoryId = Get.isRegistered<CategoryService>()
        ? CategoryService.to.getCategoryIdByName(categoryName)
        : item.categoryId;

    final sensitiveData = {
      'username': item.username,
      'password': item.password,
      'link': item.link,
      'autofill': item.autofill,
      'securityStatus': item.securityStatus.name,
      'brandColor': item.brandColor.value,
      'iconLetter': item.iconLetter,
    };

    // Re-encrypt with fresh 12-byte nonce and new 16-byte MAC tag (no nonce reuse!)
    final encrypted = crypto.encryptPayload(sensitiveData);

    final updateData = {
      'category_id': categoryId,
      'website_title': item.websiteTitle.isNotEmpty ? item.websiteTitle : item.name,
      'encrypted_payload': encrypted.ciphertext,
      'nonce': encrypted.nonce,
      'mac_tag': encrypted.macTag,
      'is_favourite': item.isFavourite,
      'updated_at': FieldValue.serverTimestamp(), // Conflict-free LWW sync timestamp
    };

    await _firestore.collection('vault_items').doc(item.itemId).update(updateData);

    // Update METADATA
    final blindDomain = crypto.generateBlindDomainHash(item.link);
    await _firestore.collection('metadata').doc(item.itemId).set({
      'meta_id': item.metadata?.metaId ?? crypto.generateUuidV4(),
      'item_id': item.itemId,
      'user_id': user.uid,
      'detected_web_domain': blindDomain,
    }, SetOptions(merge: true));
  }

  /// Delete vault item and associated metadata
  Future<void> deleteItem(String id) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection('metadata').doc(id).delete().catchError((_) {});
    await _firestore.collection('vault_items').doc(id).delete();
    items.removeWhere((item) => item.itemId == id);
  }

  /// Toggle favourite flag
  Future<void> toggleFavorite(VaultItem item) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore.collection('vault_items').doc(item.itemId).update({
      'is_favourite': !item.isFavourite,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /// Copy password with 30-second client-side clipboard auto-purge (TC-04)
  void copyPassword(String password, {String title = 'Password'}) {
    Clipboard.setData(ClipboardData(text: password));

    final shouldAutoClear = Get.isRegistered<SettingsService>()
        ? (SettingsService.to.settings.value?.clipboardClearEnabled ?? true)
        : true;

    Get.snackbar(
      'Copied to Clipboard',
      shouldAutoClear
          ? '$title copied. Clipboard will automatically clear in 30 seconds for security.'
          : '$title copied successfully',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.black87,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 3),
      icon: const Icon(Icons.shield_outlined, color: Colors.greenAccent),
    );

    _clipboardTimer?.cancel();
    if (!shouldAutoClear) return;

    _clipboardTimer = Timer(const Duration(seconds: 30), () async {
      try {
        final currentClip = await Clipboard.getData(Clipboard.kTextPlain);
        if (currentClip?.text == password) {
          await Clipboard.setData(const ClipboardData(text: ''));
          Get.snackbar(
            'Clipboard Purged',
            'Sensitive password cleared from system clipboard (30s timeout).',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.black87,
            colorText: Colors.white,
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
            icon: const Icon(
              Icons.cleaning_services_rounded,
              color: Colors.amberAccent,
            ),
          );
        }
      } catch (e) {
        debugPrint('Error clearing clipboard: $e');
      }
    });
  }

  // --- Migration helper for legacy subcollection items ---
  Future<void> _checkAndMigrateLegacyItems(String uid) async {
    try {
      final legacySnap = await _firestore
          .collection('users')
          .doc(uid)
          .collection('vault_items')
          .get();

      if (legacySnap.docs.isNotEmpty) {
        if (!Get.isRegistered<CryptoService>() || !CryptoService.to.hasMasterKey) {
          return;
        }
        for (var doc in legacySnap.docs) {
          final data = doc.data();
          final legacyItem = VaultItem(
            itemId: doc.id,
            userId: uid,
            websiteTitle: data['name'] ?? 'Untitled',
            username: data['username'] ?? '',
            password: data['password'] ?? '',
            categoryName: data['category'] ?? 'Other',
            link: data['link'] ?? '',
            autofill: data['autofill'] ?? true,
            securityStatus: SecurityStatus.values.firstWhere(
              (e) => e.name == data['securityStatus'],
              orElse: () => SecurityStatus.safe,
            ),
            brandColor: Color(data['brandColor'] ?? 0xFF0057FF),
            iconLetter: data['iconLetter'] ?? 'A',
            isFavourite: data['isFavorite'] ?? false,
          );
          await addItem(legacyItem);
          await doc.reference.delete();
        }
      }
    } catch (e) {
      debugPrint('Legacy migration note: $e');
    }
  }

  int get safeCount => items.where((i) => i.securityStatus == SecurityStatus.safe).length;
  int get weakCount => items.where((i) => i.securityStatus == SecurityStatus.weak).length;
  int get riskCount => items.where((i) => i.securityStatus == SecurityStatus.risk).length;

  int get overallSecurityScore {
    if (items.isEmpty) return 100;
    // Weighted formula: safe=100%, weak=50%, risk=10%
    final score = ((safeCount * 100) + (weakCount * 50) + (riskCount * 10)) / items.length;
    return score.round();
  }

  static String generatePassword({
    int length = 12,
    bool useNumbers = true,
    bool useSymbols = true,
    bool useLowercase = true,
    bool useUppercase = true,
  }) {
    String lower = 'abcdefghijklmnopqrstuvwxyz';
    String upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    String numbers = '0123456789';
    String symbols = '!@#\$%^&*()-_+=<>?';

    String pool = '';
    if (useLowercase) pool += lower;
    if (useUppercase) pool += upper;
    if (useNumbers) pool += numbers;
    if (useSymbols) pool += symbols;

    if (pool.isEmpty) pool = lower + numbers;

    final random = Random.secure();
    return List.generate(length, (_) => pool[random.nextInt(pool.length)]).join();
  }
}

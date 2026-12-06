import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:pointycastle/export.dart';

class EncryptedPayload {
  final String ciphertext; // Base64 AES-256-GCM ciphertext
  final String nonce;      // Base64 12-byte initialization vector
  final String macTag;     // Base64 16-byte GCM authentication tag

  EncryptedPayload({
    required this.ciphertext,
    required this.nonce,
    required this.macTag,
  });
}

/// Zero-Knowledge Cryptographic Service:
/// - PBKDF2 key derivation entirely in volatile RAM
/// - AES-256-GCM authenticated encryption (12-byte nonce, 16-byte MAC tag)
/// - Zero nonce reuse, zero tampering tolerance
/// - Blind domain hashing for privacy
/// - UUID v4 generation
class CryptoService extends GetxService {
  static CryptoService get to => Get.find();

  // Master key held strictly in volatile RAM. Never saved to disk or network.
  Uint8List? _volatileMasterKey;
  final RxBool isUnlocked = false.obs;

  bool get hasMasterKey => _volatileMasterKey != null && _volatileMasterKey!.isNotEmpty;

  /// Generate a cryptographically secure random salt for PBKDF2 (32 bytes = 256 bits)
  String generateMasterSalt() {
    final random = Random.secure();
    final saltBytes = Uint8List(32);
    for (int i = 0; i < 32; i++) {
      saltBytes[i] = random.nextInt(256);
    }
    return base64UrlEncode(saltBytes);
  }

  /// Derive a 256-bit AES key via PBKDF2 (HMAC-SHA256, 100,000 iterations)
  Uint8List deriveKeyBytes({
    required String masterPassword,
    required String masterSalt,
    int iterations = 100000,
  }) {
    Uint8List saltBytes;
    try {
      saltBytes = base64Url.decode(masterSalt);
    } catch (_) {
      saltBytes = Uint8List.fromList(utf8.encode(masterSalt));
    }

    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64));
    derivator.init(Pbkdf2Parameters(saltBytes, iterations, 32));
    return derivator.process(Uint8List.fromList(utf8.encode(masterPassword)));
  }

  /// Derive 256-bit AES master key via PBKDF2 (HMAC-SHA256, 100,000 iterations)
  /// Kept strictly in device volatile RAM.
  void deriveAndSetMasterKey({
    required String masterPassword,
    required String masterSalt,
    int iterations = 100000,
  }) {
    _volatileMasterKey = deriveKeyBytes(
      masterPassword: masterPassword,
      masterSalt: masterSalt,
      iterations: iterations,
    );
    isUnlocked.value = true;
  }

  /// Set volatile master key directly from bytes
  void setMasterKey(Uint8List key) {
    _volatileMasterKey = Uint8List.fromList(key);
    isUnlocked.value = _volatileMasterKey!.isNotEmpty;
  }

  /// Wipe volatile master key immediately from RAM on lock/logout
  void wipeMasterKey() {
    if (_volatileMasterKey != null) {
      _volatileMasterKey!.fillRange(0, _volatileMasterKey!.length, 0);
      _volatileMasterKey = null;
    }
    isUnlocked.value = false;
  }

  /// Encrypt sensitive data using AES-256-GCM
  /// Uses a unique 12-byte nonce and generates a 16-byte MAC tag.
  EncryptedPayload encryptPayload(Map<String, dynamic> data, {Uint8List? customKey}) {
    final key = customKey ?? _volatileMasterKey;
    if (key == null || key.length != 32) {
      throw StateError('AES-256-GCM key is missing or not 256 bits in volatile RAM.');
    }

    // 1. Generate unique 12-byte (96-bit) nonce
    final random = Random.secure();
    final nonce = Uint8List(12);
    for (int i = 0; i < 12; i++) {
      nonce[i] = random.nextInt(256);
    }

    // 2. Prepare plaintext JSON bytes
    final jsonStr = jsonEncode(data);
    final plaintextBytes = Uint8List.fromList(utf8.encode(jsonStr));

    // 3. Initialize GCMBlockCipher with 128-bit (16-byte) MAC tag
    final cipher = GCMBlockCipher(AESEngine());
    final params = AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0));
    cipher.init(true, params);

    // 4. Process encryption
    final output = cipher.process(plaintextBytes);

    // PointyCastle appends the 16-byte MAC tag at the end of the output
    final ciphertextBytes = output.sublist(0, output.length - 16);
    final macTagBytes = output.sublist(output.length - 16);

    return EncryptedPayload(
      ciphertext: base64Encode(ciphertextBytes),
      nonce: base64Encode(nonce),
      macTag: base64Encode(macTagBytes),
    );
  }

  /// Decrypt sensitive data using AES-256-GCM
  /// Recombines ciphertext with 16-byte MAC tag and validates against 12-byte nonce.
  Map<String, dynamic> decryptPayload({
    required String ciphertextBase64,
    required String nonceBase64,
    required String macTagBase64,
    Uint8List? customKey,
  }) {
    final key = customKey ?? _volatileMasterKey;
    if (key == null || key.length != 32) {
      throw StateError('AES-256-GCM key is missing or not 256 bits in volatile RAM.');
    }

    final nonce = base64Decode(nonceBase64);
    final ciphertext = base64Decode(ciphertextBase64);
    final macTag = base64Decode(macTagBase64);

    final cipher = GCMBlockCipher(AESEngine());
    final params = AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0));
    cipher.init(false, params);

    // Combine ciphertext and MAC tag for verification
    final combined = Uint8List(ciphertext.length + macTag.length);
    combined.setRange(0, ciphertext.length, ciphertext);
    combined.setRange(ciphertext.length, combined.length, macTag);

    // Process will throw InvalidCipherTextException if MAC fails or tampered
    final decryptedBytes = cipher.process(combined);
    final jsonStr = utf8.decode(decryptedBytes);
    return jsonDecode(jsonStr) as Map<String, dynamic>;
  }

  /// Blind hash of web domain using SHA-256 for zero-knowledge privacy
  String generateBlindDomainHash(String domain) {
    if (domain.trim().isEmpty) return '';
    final normalized = domain.trim().toLowerCase().replaceAll(RegExp(r'^https?://'), '').split('/')[0];
    return crypto.sha256.convert(utf8.encode(normalized)).toString();
  }

  /// Cryptographically secure UUID v4 generator
  String generateUuidV4() {
    final random = Random.secure();
    final values = List<int>.generate(16, (i) => random.nextInt(256));
    values[6] = (values[6] & 0x0f) | 0x40; // Version 4
    values[8] = (values[8] & 0x3f) | 0x80; // Variant RFC4122
    final hex = values.map((b) => b.toRadixString(16).padLeft(2, '0')).toList();
    return '${hex.sublist(0, 4).join()}-${hex.sublist(4, 6).join()}-${hex.sublist(6, 8).join()}-${hex.sublist(8, 10).join()}-${hex.sublist(10, 16).join()}';
  }
}

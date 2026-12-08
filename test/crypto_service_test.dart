import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lockward/app/data/services/crypto_service.dart';
import 'package:lockward/app/modules/home/widgets/unlock_vault_dialog.dart';

void main() {
  setUp(() {
    Get.reset();
    Get.put(CryptoService());
  });

  tearDown(() {
    Get.reset();
  });

  group('CryptoService zero-knowledge lifecycle', () {
    test('registers globally via GetX and starts locked', () {
      final crypto = CryptoService.to;
      expect(crypto.hasMasterKey, isFalse);
      expect(crypto.isUnlocked.value, isFalse);
    });

    test('derives 256-bit key in RAM, encrypts/decrypts AES-256-GCM, and wipes key', () {
      final crypto = CryptoService.to;
      final salt = crypto.generateMasterSalt();
      expect(salt, isNotEmpty);

      crypto.deriveAndSetMasterKey(
        masterPassword: 'CorrectHorseBatteryStaple!',
        masterSalt: salt,
        iterations: 1000,
      );

      expect(crypto.hasMasterKey, isTrue);
      expect(crypto.isUnlocked.value, isTrue);

      final payload = crypto.encryptPayload({
        'username': 'alice@example.com',
        'password': 's3cr3t-password',
        'link': 'https://example.com/login',
      });

      expect(payload.ciphertext, isNotEmpty);
      expect(payload.nonce, isNotEmpty);
      expect(payload.macTag, isNotEmpty);

      final decrypted = crypto.decryptPayload(
        ciphertextBase64: payload.ciphertext,
        nonceBase64: payload.nonce,
        macTagBase64: payload.macTag,
      );

      expect(decrypted['username'], 'alice@example.com');
      expect(decrypted['password'], 's3cr3t-password');
      expect(decrypted['link'], 'https://example.com/login');

      // Tampering with ciphertext must fail GCM MAC authentication
      final tamperedCipher = '${payload.ciphertext.substring(0, payload.ciphertext.length - 2)}AA';
      expect(
        () => crypto.decryptPayload(
          ciphertextBase64: tamperedCipher,
          nonceBase64: payload.nonce,
          macTagBase64: payload.macTag,
        ),
        throwsException,
      );

      // Wiping key clears RAM state
      crypto.wipeMasterKey();
      expect(crypto.hasMasterKey, isFalse);
      expect(crypto.isUnlocked.value, isFalse);
      expect(
        () => crypto.encryptPayload({'password': 'x'}),
        throwsStateError,
      );
    });

    test('supports key rotation with deriveKeyBytes and setMasterKey', () {
      final crypto = CryptoService.to;
      final oldSalt = crypto.generateMasterSalt();
      final newSalt = crypto.generateMasterSalt();

      final oldKey = crypto.deriveKeyBytes(
        masterPassword: 'old-password',
        masterSalt: oldSalt,
        iterations: 1000,
      );
      final newKey = crypto.deriveKeyBytes(
        masterPassword: 'new-password',
        masterSalt: newSalt,
        iterations: 1000,
      );

      final encryptedOld = crypto.encryptPayload(
        {'password': 'vault-entry-secret'},
        customKey: oldKey,
      );

      final decryptedOld = crypto.decryptPayload(
        ciphertextBase64: encryptedOld.ciphertext,
        nonceBase64: encryptedOld.nonce,
        macTagBase64: encryptedOld.macTag,
        customKey: oldKey,
      );

      final reencryptedNew = crypto.encryptPayload(decryptedOld, customKey: newKey);
      crypto.setMasterKey(newKey);

      final decryptedNew = crypto.decryptPayload(
        ciphertextBase64: reencryptedNew.ciphertext,
        nonceBase64: reencryptedNew.nonce,
        macTagBase64: reencryptedNew.macTag,
      );

      expect(decryptedNew['password'], 'vault-entry-secret');
    });

    test('hashes domains consistently for blind metadata lookup', () {
      final crypto = CryptoService.to;
      final h1 = crypto.generateBlindDomainHash('https://Example.com/login');
      final h2 = crypto.generateBlindDomainHash('example.com/account');
      expect(h1, isNotEmpty);
      expect(h1, equals(h2));
    });
  });

  group('UnlockVaultDialog lifecycle', () {
    testWidgets('opens, accepts input, and closes cleanly without controller disposal errors', (tester) async {
      Get.testMode = true;
      bool? dialogResult;

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  dialogResult = await showUnlockVaultDialog();
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Unlock Your Vault'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'my-master-pass');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(dialogResult, isFalse);
      expect(find.text('Unlock Your Vault'), findsNothing);
    });
  });
}

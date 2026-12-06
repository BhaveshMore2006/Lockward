import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/services/auth_service.dart';
import '../../../data/services/crypto_service.dart';
import '../../../data/services/settings_service.dart';

/// Prompts the user for their master password to re-derive the 256-bit AES key in volatile RAM.
/// Returns true if the vault is unlocked after the dialog closes.
Future<bool> showUnlockVaultDialog() async {
  if (Get.isRegistered<CryptoService>() && CryptoService.to.hasMasterKey) {
    return true;
  }

  final passwordController = TextEditingController();
  final obscure = true.obs;
  final isLoading = false.obs;
  final errorText = ''.obs;

  final unlocked = await Get.dialog<bool>(
    Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Obx(
          () => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 40, color: Color(0xFF0057FF)),
              const SizedBox(height: 12),
              const Text(
                'Unlock Your Vault',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.black87),
              ),
              const SizedBox(height: 8),
              Text(
                'Enter your master password to derive your encryption key in volatile RAM.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passwordController,
                obscureText: obscure.value,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Master password',
                  errorText: errorText.value.isEmpty ? null : errorText.value,
                  suffixIcon: IconButton(
                    icon: Icon(
                      obscure.value ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                    ),
                    onPressed: () => obscure.value = !obscure.value,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isLoading.value ? null : () => Get.back(result: false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isLoading.value
                          ? null
                          : () async {
                              final pwd = passwordController.text.trim();
                              if (pwd.isEmpty) {
                                errorText.value = 'Enter your password';
                                return;
                              }
                              isLoading.value = true;
                              errorText.value = '';
                              final result = await Get.find<AuthService>().unlockVault(pwd);
                              isLoading.value = false;
                              if (result.success) {
                                if (Get.isRegistered<SettingsService>()) {
                                  SettingsService.to.resetAutoLockTimer();
                                }
                                Get.back(result: true);
                              } else {
                                errorText.value = result.message;
                              }
                            },
                      child: isLoading.value
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Unlock'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
    barrierDismissible: false,
  );

  passwordController.dispose();
  return unlocked ?? false;
}

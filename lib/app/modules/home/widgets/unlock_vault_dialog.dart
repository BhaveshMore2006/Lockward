import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/crypto_service.dart';
import '../../../data/services/settings_service.dart';

/// Prompts the user for their master password to re-derive the 256-bit AES key in volatile RAM.
/// Returns true if the vault is unlocked after the dialog closes.
Future<bool> showUnlockVaultDialog() async {
  if (Get.isRegistered<CryptoService>() && CryptoService.to.hasMasterKey) {
    return true;
  }

  final unlocked = await Get.dialog<bool>(
    const _UnlockVaultDialog(),
    barrierDismissible: false,
  );
  return unlocked ?? false;
}

class _UnlockVaultDialog extends StatefulWidget {
  const _UnlockVaultDialog();

  @override
  State<_UnlockVaultDialog> createState() => _UnlockVaultDialogState();
}

class _UnlockVaultDialogState extends State<_UnlockVaultDialog> {
  final TextEditingController _passwordController = TextEditingController();
  bool _obscure = true;
  bool _isLoading = false;
  String _errorText = '';

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleUnlock() async {
    final pwd = _passwordController.text.trim();
    if (pwd.isEmpty) {
      setState(() => _errorText = 'Enter your password');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorText = '';
    });

    final result = await Get.find<AuthService>().unlockVault(pwd);
    if (!mounted) return;

    if (result.success) {
      if (Get.isRegistered<SettingsService>()) {
        SettingsService.to.resetAutoLockTimer();
      }
      Get.back(result: true);
    } else {
      setState(() {
        _isLoading = false;
        _errorText = result.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryText = AppTheme.textPrimary(context);
    final secondaryText = AppTheme.textSecondary(context);
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Theme.of(context).cardColor,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.lock_outline_rounded, size: 40, color: primaryColor),
            const SizedBox(height: 12),
            Text(
              'Unlock Your Vault',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: primaryText),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter your master password to derive your encryption key in volatile RAM.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: secondaryText),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: _obscure,
              autofocus: true,
              onSubmitted: (_) => _isLoading ? null : _handleUnlock(),
              decoration: InputDecoration(
                hintText: 'Master password',
                errorText: _errorText.isEmpty ? null : _errorText,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : () => Get.back(result: false),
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
                    onPressed: _isLoading ? null : _handleUnlock,
                    child: _isLoading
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
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../data/models/vault_item.dart';
import '../../../data/services/crypto_service.dart';
import '../../../data/services/vault_service.dart';
import '../widgets/unlock_vault_dialog.dart';
import 'new_record_view.dart';

class PasswordDetailsView extends StatefulWidget {
  const PasswordDetailsView({super.key});

  @override
  State<PasswordDetailsView> createState() => _PasswordDetailsViewState();
}

class _PasswordDetailsViewState extends State<PasswordDetailsView> {
  final VaultService vaultService = Get.find<VaultService>();
  late String itemId;
  bool isPasswordVisible = false;
  Timer? _maskTimer;

  @override
  void dispose() {
    _maskTimer?.cancel();
    super.dispose();
  }

  void _togglePasswordVisibility() {
    setState(() {
      isPasswordVisible = !isPasswordVisible;
    });

    _maskTimer?.cancel();

    if (isPasswordVisible) {
      // 30 seconds auto-hide timer for shoulder-surfing defense
      _maskTimer = Timer(const Duration(seconds: 30), () {
        if (mounted && isPasswordVisible) {
          setState(() {
            isPasswordVisible = false;
          });
          Get.snackbar(
            'Password Auto-Masked',
            'Password hidden after 30 seconds for shoulder-surfing defense.',
            snackPosition: SnackPosition.BOTTOM,
            backgroundColor: Colors.black87,
            colorText: Colors.white,
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
            icon: const Icon(Icons.visibility_off_rounded, color: Colors.amberAccent),
          );
        }
      });
    }
  }

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is VaultItem) {
      itemId = args.id;
    } else {
      itemId = '0';
    }
  }

  void _deleteRecord(VaultItem item) {
    Get.defaultDialog(
      title: 'Delete Password',
      middleText: 'Are you sure you want to delete ${item.name} from your vault?',
      textConfirm: 'Delete',
      textCancel: 'Cancel',
      confirmTextColor: Colors.white,
      buttonColor: Colors.redAccent,
      onConfirm: () async {
        Get.back(); // close dialog
        Get.back(); // go back to previous screen
        try {
          await vaultService.deleteItem(item.id);
          Get.snackbar('Deleted', '${item.name} removed from vault',
              snackPosition: SnackPosition.BOTTOM);
        } catch (e) {
          Get.snackbar('Error', 'Failed to delete ${item.name}: $e',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.redAccent,
              colorText: Colors.white);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final item = vaultService.items.firstWhereOrNull((e) => e.id == itemId);
      if (item == null) {
        return Scaffold(
          appBar: AppBar(leading: const BackButton()),
          body: const Center(child: Text('Record not found')),
        );
      }
      final primaryText = AppTheme.textPrimary(context);
      final secondaryText = AppTheme.textSecondary(context);
      final border = AppTheme.border(context);
      final primaryColor = Theme.of(context).colorScheme.primary;

      return Scaffold(
        appBar: AppBar(
          leadingWidth: 100,
          leading: TextButton.icon(
            onPressed: () => Get.back(),
            icon: Icon(Icons.arrow_back_rounded, color: primaryText, size: 20),
            label: Text(
              'back',
              style: TextStyle(color: primaryText, fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          actions: [
            Obx(() {
              final isFav = vaultService.items.firstWhereOrNull((e) => e.id == item.id)?.isFavorite ?? false;
              return IconButton(
                icon: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  color: isFav ? Colors.redAccent : secondaryText,
                  size: 24,
                ),
                onPressed: () {
                  vaultService.toggleFavorite(item);
                },
                tooltip: 'Toggle Favourite',
              );
            }),
            IconButton(
              icon: Icon(Icons.edit_outlined, color: secondaryText, size: 24),
              onPressed: () {
                Get.to(() => NewRecordView(itemToEdit: item));
              },
              tooltip: 'Edit password',
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 24),
              onPressed: () => _deleteRecord(item),
              tooltip: 'Delete password',
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          children: [
            const SizedBox(height: 10),
            // Large Brand Card
            Center(
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: item.brandColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: item.brandColor.withValues(alpha: 0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      item.iconLetter,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    item.name,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.username,
                    style: TextStyle(
                      fontSize: 14,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),

            // Details & Settings Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Details & settings',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: primaryText,
                  ),
                ),
                Icon(Icons.keyboard_arrow_down_rounded, color: secondaryText),
              ],
            ),
            const SizedBox(height: 16),

            // Details Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.subtleSurface(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  // Link
                  _buildDetailRow(
                    context: context,
                    label: 'Link',
                    valueWidget: Text(
                      item.link,
                      style: TextStyle(
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  Divider(height: 24, color: border),

                  // User ID
                  _buildDetailRow(
                    context: context,
                    label: 'User id',
                    valueWidget: Text(
                      item.username,
                      style: TextStyle(color: secondaryText, fontWeight: FontWeight.w500),
                    ),
                  ),
                  Divider(height: 24, color: border),

                  // Password with reveal eye & 30s auto-mask
                  _buildDetailRow(
                    context: context,
                    label: 'Password',
                    valueWidget: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isPasswordVisible ? item.password : '••••••••••••',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            letterSpacing: 1.2,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: _togglePasswordVisibility,
                          child: Icon(
                            isPasswordVisible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                            size: 18,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 24, color: border),

                  // Autofill
                  _buildDetailRow(
                    context: context,
                    label: 'Autofill',
                    valueWidget: Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: item.autofill,
                        onChanged: (val) async {
                          if (!Get.isRegistered<CryptoService>() || !CryptoService.to.hasMasterKey) {
                            final unlocked = await showUnlockVaultDialog();
                            if (!unlocked) return;
                          }
                          final updated = item.copyWith(autofill: val);
                          await vaultService.updateItem(updated);
                        },
                        activeThumbColor: primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Action Buttons: Copy Password & Change Password
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => vaultService.copyPassword(item.password, title: item.name),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      'Copy password',
                      style: TextStyle(color: primaryText, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Get.to(() => NewRecordView(itemToEdit: item)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(
                      'Change password',
                      style: TextStyle(color: primaryText, fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _buildDetailRow({
    required BuildContext context,
    required String label,
    required Widget valueWidget,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppTheme.textPrimary(context),
          ),
        ),
        valueWidget,
      ],
    );
  }
}

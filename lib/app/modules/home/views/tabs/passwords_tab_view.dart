import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../data/models/vault_item.dart';
import '../../../../data/services/crypto_service.dart';
import '../../controllers/home_controller.dart';
import '../../widgets/swipeable_password_tile.dart';
import '../../widgets/unlock_vault_dialog.dart';

class PasswordsTabView extends GetView<HomeController> {
  const PasswordsTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final primaryText = AppTheme.textPrimary(context);
    final secondaryText = AppTheme.textSecondary(context);
    final border = AppTheme.border(context);
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: border, width: 1.2),
            ),
            child: Icon(Icons.person_outline_rounded, color: primaryText, size: 22),
          ),
          onPressed: controller.navigateToProfile,
        ),
        centerTitle: true,
        title: Text(
          'Passwords',
          style: TextStyle(
            color: primaryText,
            fontWeight: FontWeight.w700,
            fontSize: 22,
            letterSpacing: -0.3,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.add_rounded, color: primaryText, size: 30),
            onPressed: controller.navigateToNewRecord,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Obx(() {
        final items = controller.vaultService.items;
        final isUnlocked = Get.isRegistered<CryptoService>() && CryptoService.to.isUnlocked.value;

        if (items.isEmpty) {
          return HorizontalSwipeDetector(
            behavior: HitTestBehavior.opaque,
            onSwipeRight: controller.navigateToProfile,
            onSwipeLeft: controller.swipeToNextTab,
            child: SizedBox.expand(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 64, color: secondaryText),
                    const SizedBox(height: 16),
                    Text(
                      'No passwords yet',
                      style: TextStyle(fontSize: 18, color: secondaryText, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: controller.navigateToNewRecord,
                      child: const Text('Add your first record'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // Group by category
        final priorityItems = items.where((i) => i.category.toLowerCase() == 'priority').toList();
        final entertainmentItems = items.where((i) => i.category.toLowerCase() == 'entertainment').toList();
        final workItems = items.where((i) => i.category.toLowerCase() == 'work').toList();
        final otherItems = items.where((i) {
          final c = i.category.toLowerCase();
          return c != 'priority' && c != 'entertainment' && c != 'work';
        }).toList();

        return HorizontalSwipeDetector(
          behavior: HitTestBehavior.opaque,
          onSwipeRight: controller.navigateToProfile,
          onSwipeLeft: controller.swipeToNextTab,
          child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          children: [
            if (!isUnlocked)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF172554) : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF1E3A8A) : const Color(0xFFBFDBFE),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF0057FF),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Vault locked. Unlock to decrypt passwords.',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: primaryText),
                      ),
                    ),
                    TextButton(
                      onPressed: showUnlockVaultDialog,
                      child: const Text('Unlock'),
                    ),
                  ],
                ),
              ),
            if (priorityItems.isNotEmpty) ...[
              _buildCategoryHeader(context, 'Priority'),
              ...priorityItems.map((item) => _buildPasswordTile(context, item)),
              const SizedBox(height: 16),
            ],
            if (entertainmentItems.isNotEmpty) ...[
              _buildCategoryHeader(context, 'Entertainment'),
              ...entertainmentItems.map((item) => _buildPasswordTile(context, item)),
              const SizedBox(height: 16),
            ],
            if (workItems.isNotEmpty) ...[
              _buildCategoryHeader(context, 'Work'),
              ...workItems.map((item) => _buildPasswordTile(context, item)),
              const SizedBox(height: 16),
            ],
            if (otherItems.isNotEmpty) ...[
              _buildCategoryHeader(context, 'Other'),
              ...otherItems.map((item) => _buildPasswordTile(context, item)),
              const SizedBox(height: 16),
            ],
            const SizedBox(height: 24),
          ],
          ),
        );
      }),
    );
  }

  Widget _buildCategoryHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 12),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppTheme.textPrimary(context),
        ),
      ),
    );
  }

  Widget _buildPasswordTile(BuildContext context, VaultItem item) {
    final primaryText = AppTheme.textPrimary(context);
    final secondaryText = AppTheme.textSecondary(context);
    final border = AppTheme.border(context);

    return SwipeablePasswordTile(
      itemKey: ValueKey('passwords_tab_${item.id}'),
      onEdit: () => controller.navigateToEdit(item),
      onDelete: () => controller.confirmAndDeleteItem(context, item),
      child: InkWell(
        onTap: () => controller.navigateToDetails(item),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Row(
            children: [
              // Brand Logo / Initial
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: item.brandColor,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: item.brandColor.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  item.iconLetter,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Title & Username
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.username,
                      style: TextStyle(
                        fontSize: 13,
                        color: secondaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Copy Password Button
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: border, width: 1),
                  ),
                  child: Icon(
                    Icons.copy_rounded,
                    size: 18,
                    color: primaryText,
                  ),
                ),
                onPressed: () => controller.vaultService.copyPassword(item.password, title: item.name),
                tooltip: 'Copy password',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

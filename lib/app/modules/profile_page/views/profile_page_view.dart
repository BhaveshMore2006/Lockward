import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../routes/app_pages.dart';
import '../controllers/profile_page_controller.dart';

class ProfilePageView extends GetView<ProfilePageController> {
  const ProfilePageView({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = controller.authService;
    final primaryText = AppTheme.textPrimary(context);
    final secondaryText = AppTheme.textSecondary(context);
    final border = AppTheme.border(context);
    final mutedIcon = AppTheme.iconMuted(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: primaryText),
          onPressed: () => Get.back(),
        ),
        centerTitle: true,
        title: Text(
          'Profile',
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
            onPressed: () => Get.toNamed(Routes.NEW_RECORD),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Obx(() {
        final userName = authService.userName;
        final userEmail = authService.userEmail;
        final userPhone = authService.userPhone;
        final initial = userName.trim().isNotEmpty ? userName.trim()[0].toUpperCase() : 'U';

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          children: [
            const SizedBox(height: 10),
            // User Avatar & Info
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF10B981), width: 2.5),
                    ),
                    child: CircleAvatar(
                      radius: 36,
                      backgroundColor: AppTheme.isDark(context)
                          ? const Color(0xFF2E1065)
                          : const Color(0xFFF3E8FF),
                      child: Text(
                        initial,
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.isDark(context)
                              ? const Color(0xFFC4B5FD)
                              : const Color(0xFF7C3AED),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    userName,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (userEmail.isNotEmpty)
                    Text(
                      userEmail,
                      style: TextStyle(
                        fontSize: 13,
                        color: secondaryText,
                      ),
                    ),
                  if (userPhone.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      userPhone,
                      style: TextStyle(
                        fontSize: 12,
                        color: secondaryText,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () {
                      Get.snackbar(
                        'Account Info',
                        'Logged in as $userEmail',
                        snackPosition: SnackPosition.BOTTOM,
                        backgroundColor: Colors.black87,
                        colorText: Colors.white,
                        margin: const EdgeInsets.all(16),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      minimumSize: const Size(0, 32),
                      side: BorderSide(color: border),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    child: Text(
                      'Account Details',
                      style: TextStyle(fontSize: 12, color: primaryText, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 36),

            // Options List
            _buildActionTile(
              context: context,
              title: 'Switch account',
              trailingWidget: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "$userName's Vault",
                    style: TextStyle(fontSize: 13, color: secondaryText, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.keyboard_arrow_down_rounded, color: secondaryText, size: 18),
                ],
              ),
              onTap: () {},
            ),
            Divider(height: 24, color: border),

            _buildActionTile(
              context: context,
              title: 'Security',
              trailingWidget: Icon(Icons.chevron_right_rounded, color: mutedIcon, size: 24),
              onTap: () {
                Get.snackbar('Security', 'Your vault is encrypted with AES-256',
                    snackPosition: SnackPosition.BOTTOM);
              },
            ),
            Divider(height: 24, color: border),

            _buildActionTile(
              context: context,
              title: 'Change password',
              trailingWidget: Icon(Icons.chevron_right_rounded, color: mutedIcon, size: 24),
              onTap: () => Get.toNamed(Routes.CHANGE_PASSWORD),
            ),
            Divider(height: 24, color: border),

            _buildActionTile(
              context: context,
              title: 'Trusted devices',
              trailingWidget: Icon(Icons.chevron_right_rounded, color: mutedIcon, size: 24),
              onTap: () {},
            ),
            Divider(height: 24, color: border),

            _buildActionTile(
              context: context,
              title: 'Backup',
              trailingWidget: Icon(Icons.chevron_right_rounded, color: mutedIcon, size: 24),
              onTap: () {},
            ),
            Divider(height: 24, color: border),

            const SizedBox(height: 48),

            // Logout Button
            Center(
              child: SizedBox(
                width: 140,
                child: OutlinedButton(
                  onPressed: () async {
                    await authService.logout();
                    Get.offAllNamed(Routes.LOGIN);
                    Get.snackbar(
                      'Logged out',
                      'You have been logged out safely',
                      snackPosition: SnackPosition.BOTTOM,
                      backgroundColor: Colors.black87,
                      colorText: Colors.white,
                      margin: const EdgeInsets.all(16),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: const BorderSide(color: Color(0xFFEF4444), width: 1.2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  child: const Text(
                    'logout',
                    style: TextStyle(
                      color: Color(0xFFEF4444),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildActionTile({
    required BuildContext context,
    required String title,
    required Widget trailingWidget,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary(context),
              ),
            ),
            trailingWidget,
          ],
        ),
      ),
    );
  }
}

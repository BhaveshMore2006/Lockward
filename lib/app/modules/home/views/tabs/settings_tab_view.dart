import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../data/services/session_security_service.dart';
import '../../../../data/services/settings_service.dart';
import '../../controllers/home_controller.dart';

class SettingsTabView extends GetView<HomeController> {
  const SettingsTabView({super.key});

  void _showTimeoutSelectionDialog(BuildContext context) {
    final sessionService = SessionSecurityService.to;
    final options = [
      {'label': '30 Seconds (Default)', 'seconds': 30},
      {'label': '1 Minute', 'seconds': 60},
      {'label': '5 Minutes', 'seconds': 300},
      {'label': 'Immediate (5 Seconds)', 'seconds': 5},
    ];
    final activeColor = Theme.of(context).colorScheme.primary;
    final primaryText = AppTheme.textPrimary(context);

    Get.defaultDialog(
      title: 'Auto-Lock Timeout',
      backgroundColor: Theme.of(context).cardColor,
      titleStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: primaryText),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: options.map((opt) {
          final s = opt['seconds'] as int;
          return Obx(() {
            final isSelected = sessionService.autoLockTimeoutSeconds.value == s;
            return ListTile(
              title: Text(
                opt['label'] as String,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? activeColor : primaryText,
                ),
              ),
              trailing: isSelected ? Icon(Icons.check_circle, color: activeColor) : null,
              onTap: () {
                sessionService.setAutoLockTimeout(s);
                if (Get.isRegistered<SettingsService>()) {
                  SettingsService.to.setAutoLockTimeout(s);
                }
                Get.back();
              },
            );
          });
        }).toList(),
      ),
      textCancel: 'Close',
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryText = AppTheme.textPrimary(context);
    final secondaryText = AppTheme.textSecondary(context);
    final border = AppTheme.border(context);
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(4),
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
          'Setting',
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
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        children: [
          _buildNavTile(
            context: context,
            title: 'Profile',
            onTap: controller.navigateToProfile,
          ),
          _buildDivider(context),
          _buildNavTile(
            context: context,
            title: 'Permissions',
            onTap: () {
              Get.defaultDialog(
                title: 'Security & Permissions',
                backgroundColor: Theme.of(context).cardColor,
                titleStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: primaryText),
                content: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildPermissionRow(
                        context: context,
                        icon: Icons.shield_rounded,
                        color: Colors.green,
                        title: 'Screen Protection (FLAG_SECURE)',
                        desc: 'Screenshots & screen recordings are blocked to protect credentials.',
                      ),
                      const SizedBox(height: 12),
                      _buildPermissionRow(
                        context: context,
                        icon: Icons.timer_outlined,
                        color: Colors.orangeAccent,
                        title: 'Inactivity & Background Lock',
                        desc: 'Vault automatically locks after 30 seconds of inactivity or minimization.',
                      ),
                      const SizedBox(height: 12),
                      _buildPermissionRow(
                        context: context,
                        icon: Icons.lock_outline_rounded,
                        color: Colors.blueAccent,
                        title: 'Zero-Knowledge Storage',
                        desc: 'Secrets are encrypted on-device with AES-256-GCM before transmission.',
                      ),
                      const SizedBox(height: 12),
                      _buildPermissionRow(
                        context: context,
                        icon: Icons.block_rounded,
                        color: Colors.grey,
                        title: 'Least Privilege Guarantee',
                        desc: 'No access to Camera, Contacts, or Location.',
                      ),
                    ],
                  ),
                ),
                textConfirm: 'Understood',
                confirmTextColor: Colors.white,
                buttonColor: primaryColor,
                onConfirm: () => Get.back(),
              );
            },
          ),
          _buildDivider(context),
          Obx(
            () => _buildSwitchTile(
              context: context,
              title: 'Auto-Lock Vault',
              value: SessionSecurityService.to.autoLockEnabled.value,
              onChanged: (val) => SessionSecurityService.to.setAutoLockEnabled(val),
            ),
          ),
          _buildDivider(context),
          Obx(
            () => _buildNavTile(
              context: context,
              title: 'Auto-Lock Timeout',
              trailingWidget: Text(
                '${SessionSecurityService.to.autoLockTimeoutSeconds.value}s',
                style: TextStyle(
                  color: primaryColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => _showTimeoutSelectionDialog(context),
            ),
          ),
          _buildDivider(context),
          _buildNavTile(
            context: context,
            title: 'Lock Vault Now',
            leadingIcon: Icons.lock_outline_rounded,
            iconColor: Colors.blueAccent,
            titleColor: primaryColor,
            onTap: controller.lockVaultNow,
          ),
          _buildDivider(context),
          if (Get.isRegistered<SettingsService>()) ...[
            Obx(() {
              final s = SettingsService.to.settings.value;
              return _buildSwitchTile(
                context: context,
                title: 'Biometric Gate',
                value: s?.biometricEnabled ?? false,
                onChanged: (val) => SettingsService.to.toggleBiometric(val),
              );
            }),
            _buildDivider(context),
            Obx(() {
              final s = SettingsService.to.settings.value;
              return _buildSwitchTile(
                context: context,
                title: 'Auto Clear Clipboard',
                value: s?.clipboardClearEnabled ?? true,
                onChanged: (val) => SettingsService.to.toggleClipboardClear(val),
              );
            }),
            _buildDivider(context),
            Obx(() {
              final s = SettingsService.to.settings.value;
              final theme = s?.themeMode ?? 'Light';
              return _buildNavTile(
                context: context,
                title: 'Theme Preference',
                trailingWidget: Text(
                  theme,
                  style: TextStyle(fontWeight: FontWeight.w600, color: primaryText),
                ),
                onTap: () {
                  final newTheme = theme == 'Light' ? 'Dark' : 'Light';
                  SettingsService.to.setThemeMode(newTheme);
                },
              );
            }),
            _buildDivider(context),
          ],
          Obx(
            () => _buildSwitchTile(
              context: context,
              title: 'Sync (LWW Firestore)',
              value: controller.syncEnabled.value,
              onChanged: (val) => controller.syncEnabled.value = val,
            ),
          ),
          _buildDivider(context),
          Obx(
            () => _buildSwitchTile(
              context: context,
              title: 'Autofill',
              value: controller.autofillEnabled.value,
              onChanged: (val) => controller.autofillEnabled.value = val,
            ),
          ),
          _buildDivider(context),
          Obx(
            () => _buildSwitchTile(
              context: context,
              title: 'Allow Screenshots',
              value: controller.allowScreenshots.value,
              onChanged: (val) => controller.toggleAllowScreenshots(val),
            ),
          ),
          _buildDivider(context),
          _buildNavTile(
            context: context,
            title: 'About',
            onTap: () {
              Get.defaultDialog(
                title: 'Lockward',
                backgroundColor: Theme.of(context).cardColor,
                titleStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: primaryText),
                middleText:
                    'Lockward is a zero-knowledge, AES-256-GCM authenticated vault with device PBKDF2 RAM derivation and conflict-free LWW sync.',
                middleTextStyle: TextStyle(color: secondaryText, fontSize: 14),
                textConfirm: 'Got it',
                confirmTextColor: Colors.white,
                buttonColor: primaryColor,
                onConfirm: () => Get.back(),
              );
            },
          ),
          _buildDivider(context),
          _buildNavTile(
            context: context,
            title: 'Help',
            onTap: () {
              Get.snackbar('Help & Support', 'Reach out to support@lockward.app for assistance.',
                  snackPosition: SnackPosition.BOTTOM);
            },
          ),
          _buildDivider(context),
          _buildInfoTile(
            context: context,
            title: 'Version',
            info: '1.2.2 (Zero-Knowledge)',
          ),
          _buildDivider(context),
        ],
      ),
    );
  }

  Widget _buildPermissionRow({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required String title,
    required String desc,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: AppTheme.textPrimary(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: TextStyle(color: AppTheme.textSecondary(context), fontSize: 11.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNavTile({
    required BuildContext context,
    required String title,
    required VoidCallback onTap,
    Widget? trailingWidget,
    Color? titleColor,
    IconData? leadingIcon,
    Color? iconColor,
  }) {
    final primaryText = AppTheme.textPrimary(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                if (leadingIcon != null) ...[
                  Icon(leadingIcon, size: 20, color: iconColor ?? primaryText),
                  const SizedBox(width: 10),
                ],
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: titleColor ?? primaryText,
                  ),
                ),
              ],
            ),
            trailingWidget ??
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.iconMuted(context),
                  size: 24,
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required BuildContext context,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    return Padding(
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
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: primaryColor,
              activeTrackColor: primaryColor.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile({
    required BuildContext context,
    required String title,
    required String info,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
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
          Text(
            info,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(BuildContext context) {
    return Divider(height: 1, color: AppTheme.border(context));
  }
}

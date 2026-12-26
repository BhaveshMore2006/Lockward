import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../data/models/vault_item.dart';
import '../../../data/services/crypto_service.dart';
import '../../../data/services/vault_service.dart';
import '../../../data/services/category_service.dart';
import '../widgets/unlock_vault_dialog.dart';

class NewRecordView extends StatefulWidget {
  final VaultItem? itemToEdit;
  const NewRecordView({super.key, this.itemToEdit});

  @override
  State<NewRecordView> createState() => _NewRecordViewState();
}

class _NewRecordViewState extends State<NewRecordView> {
  final VaultService vaultService = Get.find<VaultService>();

  late final TextEditingController nameController;
  late final TextEditingController userIdController;
  late final TextEditingController passwordController;

  double passwordLength = 12;
  bool useNumbers = true;
  bool useSymbols = true;
  bool useLowercase = true;
  bool useUppercase = true;
  String selectedCategory = 'Priority';

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.itemToEdit?.name ?? '');
    userIdController = TextEditingController(text: widget.itemToEdit?.username ?? '');
    passwordController = TextEditingController(text: widget.itemToEdit?.password ?? '');
    
    if (widget.itemToEdit != null) {
      selectedCategory = widget.itemToEdit!.category;
      passwordLength = widget.itemToEdit!.password.length.toDouble().clamp(6, 32);
    } else {
      _regeneratePassword();
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    userIdController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _regeneratePassword() {
    final newPass = VaultService.generatePassword(
      length: passwordLength.round(),
      useNumbers: useNumbers,
      useSymbols: useSymbols,
      useLowercase: useLowercase,
      useUppercase: useUppercase,
    );
    setState(() {
      passwordController.text = newPass;
    });
  }

  Future<void> _saveRecord() async {
    final name = nameController.text.trim();
    final userId = userIdController.text.trim();
    final pass = passwordController.text.trim();

    if (name.isEmpty || userId.isEmpty || pass.isEmpty) {
      Get.snackbar('Error', 'Please fill in all fields',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.redAccent, colorText: Colors.white);
      return;
    }

    if (!Get.isRegistered<CryptoService>() || !CryptoService.to.hasMasterKey) {
      final unlocked = await showUnlockVaultDialog();
      if (!unlocked || !mounted) return;
    }

    final newItem = VaultItem(
      itemId: widget.itemToEdit?.itemId ?? '',
      websiteTitle: name,
      username: userId,
      password: pass,
      categoryName: selectedCategory,
      link: widget.itemToEdit?.link ?? '${name.toLowerCase().replaceAll(' ', '')}.com',
      autofill: widget.itemToEdit?.autofill ?? true,
      securityStatus: pass.length > 10 ? SecurityStatus.safe : SecurityStatus.weak,
      brandColor: widget.itemToEdit?.brandColor ?? _pickColor(name),
      iconLetter: widget.itemToEdit?.iconLetter ?? (name.isNotEmpty ? name.substring(0, name.length > 2 ? 2 : 1) : 'A'),
      isFavourite: widget.itemToEdit?.isFavourite ?? false,
    );

    try {
      if (widget.itemToEdit != null) {
        await vaultService.updateItem(newItem);
      } else {
        await vaultService.addItem(newItem);
      }
      if (!mounted) return;
      Get.back();
      Get.snackbar('Success', '$name saved to your zero-knowledge vault!',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.green, colorText: Colors.white);
    } catch (e) {
      if (!mounted) return;
      Get.snackbar('Error', 'Failed to encrypt and save record: $e',
          snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.redAccent, colorText: Colors.white);
    }
  }

  Color _pickColor(String name) {
    final colors = [
      const Color(0xFF0057FF),
      const Color(0xFFED2224),
      const Color(0xFF1DB954),
      const Color(0xFFF24E1E),
      const Color(0xFF171A21),
      const Color(0xFF555555),
    ];
    return colors[name.length % colors.length];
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
          icon: Icon(Icons.arrow_back_rounded, color: primaryText),
          onPressed: () => Get.back(),
        ),
        centerTitle: true,
        title: Text(
          widget.itemToEdit != null ? 'Edit record' : 'New record',
          style: TextStyle(
            color: primaryText,
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: -0.3,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        children: [
          // Name Field
          _buildInputField(
            context: context,
            controller: nameController,
            label: 'Name',
            hint: 'e.g. Apple, Google, Twitter',
          ),
          const SizedBox(height: 16),

          // User ID Field
          _buildInputField(
            context: context,
            controller: userIdController,
            label: 'User id',
            hint: 'e.g. user@gmail.com',
          ),
          const SizedBox(height: 16),

          // Category Selector
          Row(
            children: [
              Text(
                'Category:',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: primaryText),
              ),
              const SizedBox(width: 12),
              Obx(() {
                final catService = Get.find<CategoryService>();
                final catNames = catService.categories.map((c) => c.name).toSet().toList();
                if (!catNames.contains(selectedCategory) && catNames.isNotEmpty) {
                  selectedCategory = catNames.first;
                }
                return DropdownButton<String>(
                  value: selectedCategory,
                  dropdownColor: Theme.of(context).cardColor,
                  underline: const SizedBox.shrink(),
                  items: (catNames.isEmpty ? ['Logins', 'Cards', 'Notes', 'Priority', 'Work', 'Entertainment', 'Other'] : catNames)
                      .map((String val) {
                    return DropdownMenuItem<String>(
                      value: val,
                      child: Text(val, style: TextStyle(fontWeight: FontWeight.w500, color: primaryText)),
                    );
                  }).toList(),
                  onChanged: (newVal) {
                    if (newVal != null) {
                      setState(() => selectedCategory = newVal);
                    }
                  },
                );
              }),
            ],
          ),
          const SizedBox(height: 20),

          // Password Section Header
          Center(
            child: Text(
              'Password',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: primaryText,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Password display box with refresh button
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.mutedSurface(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: passwordController,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      color: primaryText,
                    ),
                    decoration: const InputDecoration(
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.refresh_rounded, color: primaryColor, size: 22),
                  onPressed: _regeneratePassword,
                  tooltip: 'Generate new password',
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Length slider
          Row(
            children: [
              Text(
                'Length',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: primaryText),
              ),
              const SizedBox(width: 16),
              Text(
                '${passwordLength.round()}',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: primaryText),
              ),
              Expanded(
                child: Slider(
                  value: passwordLength,
                  min: 6,
                  max: 32,
                  activeColor: primaryColor,
                  inactiveColor: border,
                  onChanged: (val) {
                    setState(() => passwordLength = val);
                    _regeneratePassword();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Checkbox grid
          Row(
            children: [
              Expanded(
                child: _buildCheckbox(
                  context: context,
                  label: 'Numbers',
                  value: useNumbers,
                  onChanged: (v) {
                    setState(() => useNumbers = v ?? true);
                    _regeneratePassword();
                  },
                ),
              ),
              Expanded(
                child: _buildCheckbox(
                  context: context,
                  label: 'Symbols',
                  value: useSymbols,
                  onChanged: (v) {
                    setState(() => useSymbols = v ?? true);
                    _regeneratePassword();
                  },
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _buildCheckbox(
                  context: context,
                  label: 'Lowercase',
                  value: useLowercase,
                  onChanged: (v) {
                    setState(() => useLowercase = v ?? true);
                    _regeneratePassword();
                  },
                ),
              ),
              Expanded(
                child: _buildCheckbox(
                  context: context,
                  label: 'Uppercase',
                  value: useUppercase,
                  onChanged: (v) {
                    setState(() => useUppercase = v ?? true);
                    _regeneratePassword();
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Buttons: Regenerate & Save Password
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _regeneratePassword,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: BorderSide(color: border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('Regenerate', style: TextStyle(color: primaryText, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: ElevatedButton(
                  onPressed: _saveRecord,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text('Save password', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // OR divider
          Row(
            children: [
              Expanded(child: Divider(color: border)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('OR', style: TextStyle(color: secondaryText, fontSize: 13, fontWeight: FontWeight.w500)),
              ),
              Expanded(child: Divider(color: border)),
            ],
          ),
          const SizedBox(height: 20),

          // Add manually button
          Center(
            child: TextButton(
              onPressed: () {
                setState(() {
                  passwordController.clear();
                });
                Get.snackbar('Manual Input', 'You can now type your custom password directly into the field.',
                    snackPosition: SnackPosition.BOTTOM);
              },
              child: Text(
                'Add manually',
                style: TextStyle(
                  color: primaryText,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildInputField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    final primaryText = AppTheme.textPrimary(context);
    final secondaryText = AppTheme.textSecondary(context);
    final border = AppTheme.border(context);
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: primaryText,
          ),
        ),
        const SizedBox(height: 6),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, child) {
            final hasText = value.text.isNotEmpty;
            return TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: TextStyle(color: secondaryText, fontSize: 14),
                filled: true,
                fillColor: AppTheme.subtleSurface(context),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: primaryColor, width: 1.5),
                ),
                suffixIcon: hasText
                    ? const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20)
                    : null,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCheckbox({
    required BuildContext context,
    required String label,
    required bool value,
    required ValueChanged<bool?> onChanged,
  }) {
    return Row(
      children: [
        Checkbox(
          value: value,
          onChanged: onChanged,
          activeColor: Theme.of(context).colorScheme.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppTheme.textPrimary(context)),
        ),
      ],
    );
  }
}

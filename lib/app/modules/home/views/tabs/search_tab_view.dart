import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../../../core/theme/app_theme.dart';
import '../../../../data/models/vault_item.dart';
import '../../controllers/home_controller.dart';
import '../../widgets/swipeable_password_tile.dart';

class SearchTabView extends GetView<HomeController> {
  const SearchTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final primaryText = AppTheme.textPrimary(context);
    final secondaryText = AppTheme.textSecondary(context);
    final border = AppTheme.border(context);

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
          'Search',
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
      body: Column(
        children: [
          // Search Input Field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.mutedSurface(context),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: controller.searchController,
                autofocus: false,
                decoration: InputDecoration(
                  filled: false,
                  hintText: 'search here...',
                  hintStyle: TextStyle(
                    color: secondaryText,
                    fontSize: 15,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: secondaryText,
                    size: 22,
                  ),
                  suffixIcon: Obx(() {
                    if (controller.searchQuery.value.isNotEmpty) {
                      return IconButton(
                        icon: Icon(Icons.close_rounded, size: 18, color: secondaryText),
                        onPressed: () => controller.searchController.clear(),
                      );
                    }
                    return const SizedBox.shrink();
                  }),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Search Results List
          Expanded(
            child: Obx(() {
              final results = controller.searchResults;

              if (results.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.search_off_rounded, size: 56, color: secondaryText),
                      const SizedBox(height: 12),
                      Text(
                        'No passwords found matching "${controller.searchQuery.value}"',
                        style: TextStyle(
                          color: secondaryText,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                itemCount: results.length,
                separatorBuilder: (_, __) => Divider(height: 1, color: border),
                itemBuilder: (context, index) {
                  final item = results[index];
                  return _buildSearchTile(context, item);
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchTile(BuildContext context, VaultItem item) {
    final primaryText = AppTheme.textPrimary(context);
    final secondaryText = AppTheme.textSecondary(context);
    final border = AppTheme.border(context);

    return SwipeablePasswordTile(
      itemKey: ValueKey('search_tab_${item.id}'),
      onEdit: () => controller.navigateToEdit(item),
      onDelete: () => controller.confirmAndDeleteItem(context, item),
      child: InkWell(
        onTap: () => controller.navigateToDetails(item),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Row(
            children: [
              // Brand Logo
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: item.brandColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  item.iconLetter,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 14),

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
                    const SizedBox(height: 2),
                    Text(
                      item.username,
                      style: TextStyle(
                        fontSize: 13,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),

              // Copy button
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

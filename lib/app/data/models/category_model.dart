/// Conceptual ERD: CATEGORIES Table (1:N with VAULT_ITEMS)
/// - category_id (PK): Unique category identifier
/// - name: Category label (Logins, Cards, Notes, etc.)
class CategoryModel {
  final String categoryId;
  final String name;

  CategoryModel({
    required this.categoryId,
    required this.name,
  });

  Map<String, dynamic> toMap() {
    return {
      'category_id': categoryId,
      'name': name,
    };
  }

  factory CategoryModel.fromMap(Map<String, dynamic> map, String docId) {
    return CategoryModel(
      categoryId: map['category_id'] ?? docId,
      name: map['name'] ?? '',
    );
  }

  // Predefined default categories matching normalized categories
  static List<CategoryModel> defaultCategories() {
    return [
      CategoryModel(categoryId: 'cat_logins', name: 'Logins'),
      CategoryModel(categoryId: 'cat_cards', name: 'Cards'),
      CategoryModel(categoryId: 'cat_notes', name: 'Notes'),
      CategoryModel(categoryId: 'cat_priority', name: 'Priority'),
      CategoryModel(categoryId: 'cat_entertainment', name: 'Entertainment'),
      CategoryModel(categoryId: 'cat_work', name: 'Work'),
      CategoryModel(categoryId: 'cat_other', name: 'Other'),
    ];
  }
}

/// Conceptual ERD: METADATA Table (1:1 with VAULT_ITEMS)
/// - meta_id (PK): Unique metadata identifier
/// - item_id (FK): References VAULT_ITEMS.item_id
/// - detected_package_name: Local / encrypted Android package
/// - detected_web_domain: Local / blind hash web domain
class MetadataModel {
  final String metaId;
  final String itemId;
  final String detectedPackageName;
  final String detectedWebDomain;

  MetadataModel({
    required this.metaId,
    required this.itemId,
    this.detectedPackageName = '',
    this.detectedWebDomain = '',
  });

  MetadataModel copyWith({
    String? metaId,
    String? itemId,
    String? detectedPackageName,
    String? detectedWebDomain,
  }) {
    return MetadataModel(
      metaId: metaId ?? this.metaId,
      itemId: itemId ?? this.itemId,
      detectedPackageName: detectedPackageName ?? this.detectedPackageName,
      detectedWebDomain: detectedWebDomain ?? this.detectedWebDomain,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'meta_id': metaId,
      'item_id': itemId,
      'detected_package_name': detectedPackageName,
      'detected_web_domain': detectedWebDomain,
    };
  }

  factory MetadataModel.fromMap(Map<String, dynamic> map, String docId) {
    return MetadataModel(
      metaId: map['meta_id'] ?? docId,
      itemId: map['item_id'] ?? '',
      detectedPackageName: map['detected_package_name'] ?? '',
      detectedWebDomain: map['detected_web_domain'] ?? '',
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'metadata_model.dart';

enum SecurityStatus { safe, weak, risk }

/// Conceptual ERD: VAULT_ITEMS Table
/// - item_id (PK): UUID v4
/// - user_id (FK): References USERS.user_id
/// - category_id (FK): References CATEGORIES.category_id
/// - website_title: Display title / service name
/// - encrypted_payload: AES-256-GCM ciphertext
/// - nonce: 12-byte initialization vector
/// - mac_tag: 16-byte GCM authentication tag
/// - is_favourite: Quick access / bookmark flag
/// - updated_at: LWW sync timestamp
class VaultItem {
  // Database fields matching ERD
  final String itemId;
  final String userId;
  final String categoryId;
  final String websiteTitle;
  final String encryptedPayload;
  final String nonce;
  final String macTag;
  final bool isFavourite;
  final DateTime updatedAt;

  // In-memory decrypted fields for UI presentation
  final String username;
  final String password;
  final String link;
  final String categoryName;
  final bool autofill;
  final SecurityStatus securityStatus;
  final Color brandColor;
  final String iconLetter;
  final IconData? iconData;
  final MetadataModel? metadata;

  VaultItem({
    String? itemId,
    this.userId = '',
    this.categoryId = 'cat_other',
    String? websiteTitle,
    this.encryptedPayload = '',
    this.nonce = '',
    this.macTag = '',
    bool? isFavourite,
    DateTime? updatedAt,
    // Decrypted / Presentation fields
    this.username = '',
    this.password = '',
    this.link = '',
    String? categoryName,
    this.autofill = true,
    this.securityStatus = SecurityStatus.weak,
    this.brandColor = const Color(0xFF0057FF),
    this.iconLetter = 'A',
    this.iconData,
    this.metadata,
    // Backward compatibility aliases
    String? id,
    String? name,
    String? category,
    bool? isFavorite,
  })  : itemId = itemId ?? id ?? '',
        websiteTitle = websiteTitle ?? name ?? '',
        categoryName = categoryName ?? category ?? 'Other',
        isFavourite = isFavourite ?? isFavorite ?? false,
        updatedAt = updatedAt ?? DateTime.now(),
        assert(id == null || itemId == null || id == itemId, 'id and itemId must match');

  // UI backward-compatibility getters
  String get id => itemId;
  String get name => websiteTitle;
  String get category => categoryName;
  bool get isFavorite => isFavourite;

  VaultItem copyWith({
    String? itemId,
    String? userId,
    String? categoryId,
    String? websiteTitle,
    String? encryptedPayload,
    String? nonce,
    String? macTag,
    bool? isFavourite,
    DateTime? updatedAt,
    String? username,
    String? password,
    String? link,
    String? categoryName,
    bool? autofill,
    SecurityStatus? securityStatus,
    Color? brandColor,
    String? iconLetter,
    IconData? iconData,
    MetadataModel? metadata,
    // Compatibility aliases
    String? id,
    String? name,
    String? category,
    bool? isFavorite,
  }) {
    return VaultItem(
      itemId: itemId ?? id ?? this.itemId,
      userId: userId ?? this.userId,
      categoryId: categoryId ?? this.categoryId,
      websiteTitle: websiteTitle ?? name ?? this.websiteTitle,
      encryptedPayload: encryptedPayload ?? this.encryptedPayload,
      nonce: nonce ?? this.nonce,
      macTag: macTag ?? this.macTag,
      isFavourite: isFavourite ?? isFavorite ?? this.isFavourite,
      updatedAt: updatedAt ?? this.updatedAt,
      username: username ?? this.username,
      password: password ?? this.password,
      link: link ?? this.link,
      categoryName: categoryName ?? category ?? this.categoryName,
      autofill: autofill ?? this.autofill,
      securityStatus: securityStatus ?? this.securityStatus,
      brandColor: brandColor ?? this.brandColor,
      iconLetter: iconLetter ?? this.iconLetter,
      iconData: iconData ?? this.iconData,
      metadata: metadata ?? this.metadata,
    );
  }

  /// Maps directly to the Firestore `vault_items` document structure
  Map<String, dynamic> toFirestoreMap() {
    return {
      'item_id': itemId,
      'user_id': userId,
      'category_id': categoryId,
      'website_title': websiteTitle,
      'encrypted_payload': encryptedPayload,
      'nonce': nonce,
      'mac_tag': macTag,
      'is_favourite': isFavourite,
      'updated_at': FieldValue.serverTimestamp(),
    };
  }

  /// Create a VaultItem from a Firestore document in `vault_items`
  factory VaultItem.fromFirestoreMap(Map<String, dynamic> map, String docId) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      return DateTime.now();
    }

    final title = map['website_title'] ?? map['name'] ?? '';
    final letter = title.isNotEmpty ? title.substring(0, title.length > 2 ? 2 : 1).toUpperCase() : 'A';

    return VaultItem(
      itemId: map['item_id'] ?? docId,
      userId: map['user_id'] ?? '',
      categoryId: map['category_id'] ?? 'cat_other',
      websiteTitle: title,
      encryptedPayload: map['encrypted_payload'] ?? '',
      nonce: map['nonce'] ?? '',
      macTag: map['mac_tag'] ?? '',
      isFavourite: map['is_favourite'] ?? map['isFavorite'] ?? false,
      updatedAt: parseDate(map['updated_at'] ?? map['updatedAt']),
      // Decrypted payload to be populated by VaultService
      username: map['username'] ?? '',
      password: map['password'] ?? '',
      link: map['link'] ?? '',
      categoryName: map['category'] ?? 'Other',
      autofill: map['autofill'] ?? true,
      securityStatus: SecurityStatus.values.firstWhere(
        (e) => e.name == map['securityStatus'],
        orElse: () => SecurityStatus.weak,
      ),
      brandColor: Color(map['brandColor'] ?? 0xFF0057FF),
      iconLetter: map['iconLetter'] ?? letter,
    );
  }

  // Legacy toMap for backward compatibility
  Map<String, dynamic> toMap() => toFirestoreMap();
  factory VaultItem.fromMap(Map<String, dynamic> map, String id) =>
      VaultItem.fromFirestoreMap(map, id);
}

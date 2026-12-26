import 'package:cloud_firestore/cloud_firestore.dart';

/// Conceptual ERD: USERS Table
/// - user_id (PK): Firebase UID
/// - email: User email address
/// - master_salt: Unique salt for PBKDF2 (generated on signup)
/// - created_at: Registration timestamp
/// - name, phone: Optional profile fields for ProfilePageView
class UserModel {
  final String userId;
  final String email;
  final String masterSalt;
  final DateTime createdAt;
  final String name;
  final String phone;

  UserModel({
    required this.userId,
    required this.email,
    required this.masterSalt,
    required this.createdAt,
    this.name = '',
    this.phone = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'email': email,
      'master_salt': masterSalt,
      'created_at': Timestamp.fromDate(createdAt),
      if (name.isNotEmpty) 'name': name,
      if (phone.isNotEmpty) 'phone': phone,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map, String docId) {
    DateTime parseDate(dynamic val) {
      if (val is Timestamp) return val.toDate();
      if (val is DateTime) return val;
      return DateTime.now();
    }

    return UserModel(
      userId: map['user_id'] ?? docId,
      email: map['email'] ?? '',
      masterSalt: map['master_salt'] ?? '',
      createdAt: parseDate(map['created_at'] ?? map['createdAt']),
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
    );
  }
}

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../models/category_model.dart';

class CategoryService extends GetxService {
  static CategoryService get to => Get.find();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _catSub;

  @override
  void onInit() {
    super.onInit();
    categories.assignAll(CategoryModel.defaultCategories());
    try {
      _authSub = _auth.authStateChanges().listen((User? user) {
        _catSub?.cancel();
        _catSub = null;
        if (user != null) {
          _listenToCategories();
          _seedDefaultCategoriesIfEmpty();
        } else {
          categories.assignAll(CategoryModel.defaultCategories());
        }
      });
    } catch (e) {
      debugPrint('CategoryService onInit warning: $e');
    }
  }

  @override
  void onClose() {
    _catSub?.cancel();
    _authSub?.cancel();
    super.onClose();
  }

  void _listenToCategories() {
    _catSub = _firestore.collection('categories').snapshots().listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final list = snapshot.docs
            .map((doc) => CategoryModel.fromMap(doc.data(), doc.id))
            .toList();
        categories.assignAll(list);
      } else {
        categories.assignAll(CategoryModel.defaultCategories());
      }
    }, onError: (e) {
      debugPrint('Error listening to categories: $e');
      categories.assignAll(CategoryModel.defaultCategories());
    });
  }

  Future<void> _seedDefaultCategoriesIfEmpty() async {
    try {
      final snap = await _firestore.collection('categories').limit(1).get();
      if (snap.docs.isEmpty) {
        final defaults = CategoryModel.defaultCategories();
        for (final cat in defaults) {
          await _firestore.collection('categories').doc(cat.categoryId).set(cat.toMap());
        }
      }
    } catch (e) {
      debugPrint('Categories seeding note: $e');
    }
  }

  String getCategoryName(String categoryId) {
    final cat = categories.firstWhereOrNull((c) => c.categoryId == categoryId);
    if (cat != null) return cat.name;
    // Fallback if passed a category name directly
    return categoryId;
  }

  String getCategoryIdByName(String name) {
    final cat = categories.firstWhereOrNull(
      (c) => c.name.toLowerCase() == name.toLowerCase(),
    );
    if (cat != null) return cat.categoryId;
    return 'cat_${name.toLowerCase().replaceAll(' ', '_')}';
  }
}

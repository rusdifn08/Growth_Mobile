import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class CategoryModel {
  final String id;
  final String feature; // 'habit', 'todo', 'money'
  final String name;
  final String icon;
  final Color color;

  CategoryModel({
    required this.id,
    required this.feature,
    required this.name,
    required this.icon,
    required this.color,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'],
      feature: json['feature'],
      name: json['name'],
      icon: json['icon'],
      color: Color(int.parse(json['color'].toString().replaceAll('#', '0xFF'))),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'feature': feature,
      'name': name,
      'icon': icon,
      'color': '#${color.value.toRadixString(16).substring(2)}',
      'createdAt': DateTime.now().toIso8601String(),
    };
  }
}

class CategoryNotifier extends StateNotifier<List<CategoryModel>> {
  CategoryNotifier() : super([]) {
    _loadFromDB();
  }

  Future<void> _loadFromDB() async {
    final db = await DatabaseHelper.instance.database;
    final data = await db.query('categories');
    state = data.map((item) => CategoryModel.fromJson(item)).toList();
  }

  Future<void> addCategory(CategoryModel category) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('categories', category.toMap());
    state = [...state, category];
  }

  Future<void> deleteCategory(String id) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
    state = state.where((cat) => cat.id != id).toList();
  }
  
  List<CategoryModel> getByFeature(String feature) {
    return state.where((cat) => cat.feature == feature).toList();
  }
}

final categoryProvider = StateNotifierProvider<CategoryNotifier, List<CategoryModel>>((ref) {
  return CategoryNotifier();
});

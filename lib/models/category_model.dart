import '../core/constants/app_constants.dart';

/// Model kategori barang hilang/temuan.
class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
  });

  final int id;
  final String name;
  final String icon;

  String get displayName => AppConstants.categoryLabel(name);

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String? ?? 'Others',
      icon: json['icon'] as String? ?? 'category',
    );
  }
}

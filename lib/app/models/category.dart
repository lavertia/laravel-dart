import 'package:laravel_dart_framework/database.dart';

final class Category {
  const Category({required this.id, required this.name});

  final int id;
  final String name;

  static final model = Model<Category>(
    table: 'categories',
    decode: Category.fromRow,
    fillable: ['name'],
  );

  factory Category.fromRow(Row row) =>
      Category(id: row['id'] as int, name: row['name'] as String);

  Map<String, Object?> toJson() => {'id': id, 'name': name};
}

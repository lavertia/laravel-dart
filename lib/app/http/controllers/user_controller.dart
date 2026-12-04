import 'package:laravel_dart_framework/laravel.dart';

final class UserController {
  static Response me(Request request) => Response.json({'demo': true});

  static Response show(Request request) {
    final id = int.tryParse(request.params['id'] ?? '');
    if (id == null || id <= 0) {
      throw const HttpFailure(404, 'User not found.');
    }
    return Response.json({'id': id, 'demo': true});
  }

  static Future<Response> store(Request request) async {
    final input = Input(await request.json());
    final name = input.string('name', min: 2, max: 120);
    final age = input.integer('age', min: 18, max: 120);
    input.validate();
    return Response.json({
      'name': name!,
      'age': age!,
      'demo': true,
    }, status: 201);
  }
}

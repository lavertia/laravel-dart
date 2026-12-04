import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/storage.dart';

StorageManager loadStorage(Environment env) => StorageManager({
  'private': LocalDisk(env.string('STORAGE_PRIVATE_PATH', fallback: 'storage/private'),
      maxBytes: env.integer('STORAGE_MAX_BYTES', fallback: 8388608)),
});

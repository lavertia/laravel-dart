import 'package:laravel_dart_framework/laravel.dart';
import 'package:laravel_dart_framework/storage.dart';

StorageManager loadStorage(Environment env, {bool local = false}) {
  final driver = env.string('STORAGE_DRIVER', fallback: 'local');
  final StorageDisk disk;
  if (driver == 'local') {
    disk = LocalDisk(
      env.string('STORAGE_PRIVATE_PATH', fallback: 'storage/private'),
      maxBytes: env.integer('STORAGE_MAX_BYTES', fallback: 8388608),
    );
  } else if (driver == 's3') {
    disk = S3Disk(S3Config.fromEnvironment(env, local: local));
  } else {
    throw const FormatException('STORAGE_DRIVER must be local or s3.');
  }
  return StorageManager({'private': disk});
}

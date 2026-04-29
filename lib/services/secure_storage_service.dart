import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final secureStorageProvider = Provider<SecureStorageService>(
      (ref) => SecureStorageService(),
);

class SecureStorageService {
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void>    saveAccessToken(String t)  => _storage.write(key: 'access_token',  value: t);
  Future<void>    saveRefreshToken(String t) => _storage.write(key: 'refresh_token', value: t);
  Future<void>    saveDeviceId(String t)     => _storage.write(key: 'device_id',     value: t);
  Future<String?> getAccessToken()           => _storage.read(key: 'access_token');
  Future<String?> getRefreshToken()          => _storage.read(key: 'refresh_token');
  Future<String?> getDeviceId()              => _storage.read(key: 'device_id');
  Future<void>    clearAll()                 => _storage.deleteAll();
  Future<bool>    isLoggedIn() async         => (await getAccessToken()) != null;
}
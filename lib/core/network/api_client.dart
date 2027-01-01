import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import '../services/local_storage_service.dart';

class ApiClient {
  // Local URL for emulator
  // static const String baseUrl = 'http://10.0.2.2:5050/api';
  // static const String baseUrl = 'http://localhost:5050/api';

  // Production URL on Render
  static const String baseUrl = 'https://rust-labs.onrender.com/api';

  static String? _cachedDeviceId;

  static Future<String> getOrCreateDeviceId() async {
    if (_cachedDeviceId != null && _cachedDeviceId!.isNotEmpty) {
      return _cachedDeviceId!;
    }
    try {
      final existing = LocalStorageService.getString('planner_device_id');
      if (existing != null && existing.isNotEmpty) {
        _cachedDeviceId = existing;
        return existing;
      }
      final generated = const Uuid().v7();
      await LocalStorageService.saveString('planner_device_id', generated);
      _cachedDeviceId = generated;
      return generated;
    } catch (_) {
      _cachedDeviceId = const Uuid().v7();
      return _cachedDeviceId!;
    }
  }

  static String? getAuthToken() {
    try {
      final token = LocalStorageService.getString('auth_token');
      if (token != null && token.isNotEmpty) {
        return token;
      }
    } catch (_) {}
    return null;
  }

  static final Dio dio = _createDio();

  static Dio _createDio() {
    final instance = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 60),
      receiveTimeout: const Duration(seconds: 60),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    instance.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = getAuthToken();
          if (token != null && !options.headers.containsKey('Authorization')) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          if (!options.headers.containsKey('X-Device-Id')) {
            options.headers['X-Device-Id'] = await getOrCreateDeviceId();
          }
          handler.next(options);
        },
      ),
    );

    return instance;
  }
}

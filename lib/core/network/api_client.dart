import 'package:dio/dio.dart';

class ApiClient {
  // Override with: flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://rust-labs.onrender.com/api',
  );

  static Uri websocketUri(String userId) {
    final uri = Uri.parse(baseUrl);
    final wsScheme = uri.scheme == 'https' ? 'wss' : 'ws';
    final apiPath = uri.path.endsWith('/')
        ? uri.path.substring(0, uri.path.length - 1)
        : uri.path;

    return uri.replace(
      scheme: wsScheme,
      path: '$apiPath/ws/chat/$userId',
      query: '',
    );
  }

  static final Dio dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 60),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));
}

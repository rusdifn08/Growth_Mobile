import 'package:dio/dio.dart';

class ApiClient {
  // Local URL for emulator
  // static const String baseUrl = 'http://10.0.2.2:5050/api';
  // static const String baseUrl = 'http://localhost:5050/api';
  
  // Production URL on Render
  static const String baseUrl = 'https://rust-labs.onrender.com/api';
  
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

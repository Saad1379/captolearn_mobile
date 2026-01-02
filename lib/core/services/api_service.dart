import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiService {
  late final Dio _dio;
  late final String baseUrl;

  // Singleton pattern
  static final ApiService _instance = ApiService._internal();

  factory ApiService() {
    return _instance;
  }

  ApiService._internal() {
    // Determine Base URL
    // Note: ensure dotenv.load() is called in main.dart before accessing this.
    // Fallback logic could be improved.
    // For Android emulator, localhost is 10.0.2.2.
    // We'll trust the .env file primarily.
    baseUrl =
        dotenv.env['EXPO_PUBLIC_API_URL'] ?? 'https://captolearn.onrender.com';

    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        headers: {'Content-Type': 'application/json'},
      ),
    );

    // Add interceptors if needed (e.g. for logging)
  }

  Dio get dio => _dio;

  Future<dynamic> request(
    String endpoint, {
    String method = 'GET',
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    String? token,
    Options? options,
  }) async {
    final requestOptions = options ?? Options();
    requestOptions.method = method;
    requestOptions.headers = requestOptions.headers ?? {};

    if (token != null) {
      requestOptions.headers!['Authorization'] = 'Bearer $token';
    }

    try {
      final response = await _dio.request(
        endpoint,
        data: data,
        queryParameters: queryParameters,
        options: requestOptions,
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Example Method: uploadCapture
  Future<dynamic> uploadCapture({
    required File imageFile,
    required String subject,
    required String userId,
    String? chapter,
    String? token,
  }) async {
    final map = <String, dynamic>{
      'file': await MultipartFile.fromFile(imageFile.path),
      'subject': subject,
      'user_id': userId,
    };

    if (chapter != null && chapter.trim().isNotEmpty) {
      map['chapter'] = chapter.trim();
    }

    final formData = FormData.fromMap(map);

    try {
      final response = await _dio.post(
        '/api/v1/capture/upload',
        data: formData,
        options: Options(
          headers: token != null ? {'Authorization': 'Bearer $token'} : {},
        ),
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> generateStudyTools(
    String captureId,
    String? token,
  ) async {
    try {
      final response = await _dio.post(
        '/api/v1/capture/$captureId/study-tools',
        options: Options(
          headers: token != null ? {'Authorization': 'Bearer $token'} : {},
        ),
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<List<dynamic>> getMessages(String captureId, String token) async {
    try {
      final response = await _dio.get(
        '/api/v1/capture/$captureId/messages',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return response.data as List<dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<void> chat(String captureId, String question, String token) async {
    try {
      final response = await _dio.post(
        '/api/v1/capture/$captureId/chat',
        data: {'question': question},
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          responseType:
              ResponseType.stream, // Consume stream to wait for completion
        ),
      );

      // Consume the stream to ensure request completes
      final stream = response.data.stream;
      await stream.forEach((_) {});
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // Quiz Methods
  Future<List<dynamic>> getQuizzes(String token) async {
    try {
      final response = await _dio.get(
        '/api/v1/quizzes/',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return response.data as List<dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> createQuiz(
    String topic,
    String difficulty,
    String token,
  ) async {
    try {
      final response = await _dio.post(
        '/api/v1/quizzes/',
        data: {'topic': topic, 'difficulty': difficulty},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> startAttempt(String quizId, String token) async {
    try {
      final response = await _dio.post(
        '/api/v1/quizzes/$quizId/attempts',
        data: {'action': 'start'},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> submitAttempt({
    required String quizId,
    required String attemptId,
    required List<Map<String, dynamic>> answers,
    required int clientDuration,
    required String token,
  }) async {
    try {
      final response = await _dio.post(
        '/api/v1/quizzes/$quizId/attempts',
        data: {
          'action': 'submit',
          'attempt_id': attemptId,
          'answers': answers,
          'client_duration': clientDuration,
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> getQuiz(String quizId, String token) async {
    try {
      final response = await _dio.get(
        '/api/v1/quizzes/$quizId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<List<dynamic>> getQuizAttempts(String quizId, String token) async {
    try {
      final response = await _dio.get(
        '/api/v1/quizzes/$quizId/attempts',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return response.data as List<dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<Map<String, dynamic>> retakeQuiz(String quizId, String token) async {
    try {
      final response = await _dio.post(
        '/api/v1/quizzes/$quizId/retake',
        data: {},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return response.data;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Exception _handleError(DioException e) {
    // Simplify error message extraction similar to RN
    String message = e.message ?? 'Unknown Error';
    if (e.response?.data != null) {
      final data = e.response?.data;
      if (data is Map && data['detail'] != null) {
        message = data['detail'].toString();
      }
    }
    return Exception("API Error: $message");
  }
}

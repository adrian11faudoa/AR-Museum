import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../auth/auth_state.dart';

const _kTokenKey = 'access_token';

class ApiClient {
  ApiClient._();
  static final ApiClient _instance = ApiClient._();
  static ApiClient get instance => _instance;

  late final Dio _dio;
  final _storage = const FlutterSecureStorage();

  void init(String baseUrl) {
    _dio = Dio(BaseOptions(
      baseUrl:        baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      headers:        {'Content-Type': 'application/json'},
    ));

    _dio.interceptors.addAll([
      _AuthInterceptor(_storage),
      if (kDebugMode) LogInterceptor(requestBody: true, responseBody: true),
    ]);
  }

  // ── Exhibits ────────────────────────────────────────────────
  Future<Map<String, dynamic>> getExhibits({
    required String museumId,
    String? galleryId, String? lang, int page = 1, int limit = 20,
  }) async {
    final res = await _dio.get('/exhibits', queryParameters: {
      if (galleryId != null) 'galleryId': galleryId,
      if (lang != null) 'lang': lang,
      'page': page, 'limit': limit,
    }, options: Options(headers: {'X-Museum-ID': museumId}));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> getExhibit(String id, String museumId, {String lang = 'en'}) async {
    final res = await _dio.get('/exhibits/$id',
      options: Options(headers: {'X-Museum-ID': museumId, 'Accept-Language': lang}));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> recognizeExhibit(List<int> imageBytes, String museumId) async {
    final res = await _dio.post('/exhibits/recognize',
      data: {
        'imageBase64': Uri.dataFromBytes(imageBytes).data?.contentText ?? '',
        'museumId':    museumId,
      },
      options: Options(headers: {'X-Museum-ID': museumId}),
    );
    return res.data as Map<String, dynamic>;
  }

  // ── AR Assets ───────────────────────────────────────────────
  Future<Map<String, dynamic>> getArAssets(String exhibitId, String museumId, {String? platform}) async {
    final res = await _dio.get('/ar-assets/exhibit/$exhibitId',
      queryParameters: { if (platform != null) 'platform': platform },
      options: Options(headers: {'X-Museum-ID': museumId}),
    );
    return res.data as Map<String, dynamic>;
  }

  // ── Visits ──────────────────────────────────────────────────
  Future<Map<String, dynamic>> startVisit(String museumId, Map<String, dynamic> data) async {
    final res = await _dio.post('/visits', data: data,
      options: Options(headers: {'X-Museum-ID': museumId}));
    return res.data as Map<String, dynamic>;
  }

  Future<void> endVisit(String visitId, String museumId) async {
    await _dio.patch('/visits/$visitId/end',
      options: Options(headers: {'X-Museum-ID': museumId}));
  }

  Future<void> logInteraction(String museumId, Map<String, dynamic> data) async {
    try {
      await _dio.post('/analytics/interactions', data: data,
        options: Options(headers: {'X-Museum-ID': museumId}));
    } catch (_) { /* fire-and-forget */ }
  }

  // ── Tours ───────────────────────────────────────────────────
  Future<List<dynamic>> getTours(String museumId, {String? audience}) async {
    final res = await _dio.get('/tours',
      queryParameters: { if (audience != null) 'audience': audience },
      options: Options(headers: {'X-Museum-ID': museumId}),
    );
    return (res.data as Map<String, dynamic>)['data'] as List<dynamic>;
  }

  // ── Navigation ──────────────────────────────────────────────
  Future<Map<String, dynamic>> getRoute(String museumId, String from, String exhibitId) async {
    final res = await _dio.get('/navigation/route',
      queryParameters: {'from': from, 'exhibitId': exhibitId},
      options: Options(headers: {'X-Museum-ID': museumId}),
    );
    return res.data as Map<String, dynamic>;
  }
}

class _AuthInterceptor extends Interceptor {
  final FlutterSecureStorage _storage;
  _AuthInterceptor(this._storage);

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _storage.read(key: _kTokenKey);
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401) {
      // Token expired — Amplify handles refresh automatically
    }
    handler.next(err);
  }
}

final apiClientProvider = Provider<ApiClient>((ref) {
  final client = ApiClient.instance;
  // Base URL injected via --dart-define at build time
  const baseUrl = String.fromEnvironment('API_BASE_URL',
    defaultValue: 'http://localhost:3000/api/v1');
  client.init(baseUrl);
  return client;
});

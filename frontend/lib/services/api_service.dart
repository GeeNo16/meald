import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter/foundation.dart';

import '../models/post.dart';
import '../models/user.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});
  @override
  String toString() => message;
}

class ApiService {
  static String get _baseUrl {
    if (kIsWeb) {
      final host = Uri.base.host;
      final port = Uri.base.port;
      if (port == 3000) return 'http://$host:8000/api';
      return '/api';
    }
    return 'http://localhost:8000/api';
  }

  late final Dio _dio;
  late final CookieJar _cookieJar;

  ApiService() {
    _cookieJar = CookieJar();
    _dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      headers: {'Content-Type': 'application/json'},
      extra: {'withCredentials': true},
    ));

    if (!kIsWeb) {
      _dio.interceptors.add(CookieManager(_cookieJar));
    }

    _dio.interceptors.add(InterceptorsWrapper(
      onError: (error, handler) {
        if (error.response != null) {
          final data = error.response?.data;
          String message;
          if (data is Map) {
            final detail = data['detail'];
            message = detail is String ? detail : detail?.toString() ?? 'Ошибка сервера';
          } else {
            message = 'Ошибка ${error.response?.statusCode}';
          }
          handler.reject(DioException(
            requestOptions: error.requestOptions,
            error: ApiException(message, statusCode: error.response?.statusCode),
            response: error.response,
            type: error.type,
          ));
        } else {
          handler.reject(DioException(
            requestOptions: error.requestOptions,
            error: ApiException('Нет соединения с сервером'),
            type: error.type,
          ));
        }
      },
    ));
  }

  ApiException _wrap(dynamic e) {
    if (e is DioException && e.error is ApiException) return e.error as ApiException;
    return ApiException(e.toString());
  }

  Future<User> getMe() async {
    try {
      final r = await _dio.get('/auth/me');
      return User.fromJson(r.data as Map<String, dynamic>);
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<User> login(String login, String password) async {
    try {
      final r = await _dio.post(
        '/auth/login',
        data: {'login': login, 'password': password},
      );
      return User.fromJson(r.data as Map<String, dynamic>);
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<int> register(Map<String, dynamic> data) async {
    try {
      final r = await _dio.post('/auth/register', data: data);
      return r.data as int;
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } catch (_) {}
    if (!kIsWeb) await _cookieJar.deleteAll();
  }

  Future<User> getUser(int id) async {
    try {
      final r = await _dio.get('/users/$id');
      return User.fromJson(r.data as Map<String, dynamic>);
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<User> updateUser(int id, Map<String, dynamic> data) async {
    try {
      final r = await _dio.patch('/users/$id', data: data);
      return User.fromJson(r.data as Map<String, dynamic>);
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> deleteUser(int id) async {
    try {
      await _dio.delete('/users/$id');
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<List<User>> getTrainees(int trainerId) async {
    try {
      final r = await _dio.get('/users/$trainerId/trainees');
      return (r.data as List).map((e) => User.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<Uint8List?> getAvatar(int id) async {
    try {
      final r =
          await _dio.get('/users/$id/avatar', options: Options(responseType: ResponseType.bytes));
      return r.data as Uint8List;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw _wrap(e);
    }
  }

  Future<void> uploadAvatar(int id, Uint8List bytes, String filename) async {
    try {
      await _dio.post('/users/$id/avatar',
          data: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: filename)}));
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> updateAvatar(int id, Uint8List bytes, String filename) async {
    try {
      await _dio.put('/users/$id/avatar',
          data: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: filename)}));
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> deleteAvatar(int id) async {
    try {
      await _dio.delete('/users/$id/avatar');
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<int> createPost(Map<String, dynamic> data) async {
    try {
      final r = await _dio.post('/posts/', data: data);
      return r.data as int;
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<List<Post>> getMyPosts() async {
    try {
      final r = await _dio.get('/posts/me');
      return (r.data as List).map((e) => Post.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<List<Post>> getTraineePosts(int traineeId) async {
    try {
      final r = await _dio.get('/posts/trainee/$traineeId');
      return (r.data as List).map((e) => Post.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<Post> getPost(int id) async {
    try {
      final r = await _dio.get('/posts/$id');
      return Post.fromJson(r.data as Map<String, dynamic>);
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<Post> updatePost(int id, Map<String, dynamic> data) async {
    try {
      final r = await _dio.patch('/posts/$id', data: data);
      return Post.fromJson(r.data as Map<String, dynamic>);
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> deletePost(int id) async {
    try {
      await _dio.delete('/posts/$id');
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<Post> reviewPost(int id, {String? comment, int? grade}) async {
    try {
      final r = await _dio.post('/posts/$id/review', data: {
        if (comment != null) 'trainer_comment': comment,
        if (grade != null) 'trainer_grade': grade,
      });
      return Post.fromJson(r.data as Map<String, dynamic>);
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<Uint8List?> getPostPicture(int id) async {
    try {
      final r =
          await _dio.get('/posts/$id/picture', options: Options(responseType: ResponseType.bytes));
      return r.data as Uint8List;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw _wrap(e);
    }
  }

  Future<void> uploadPostPicture(int id, Uint8List bytes, String filename) async {
    try {
      await _dio.post('/posts/$id/picture',
          data: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: filename)}));
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> updatePostPicture(int id, Uint8List bytes, String filename) async {
    try {
      await _dio.put('/posts/$id/picture',
          data: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: filename)}));
    } catch (e) {
      throw _wrap(e);
    }
  }

  Future<void> deletePostPicture(int id) async {
    try {
      await _dio.delete('/posts/$id/picture');
    } catch (e) {
      throw _wrap(e);
    }
  }
}

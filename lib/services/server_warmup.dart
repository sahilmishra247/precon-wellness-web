import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'api_config.dart';

/// The backend runs on a host that puts it to sleep after ~15 minutes without
/// traffic, and the first request after that can take 30-60 seconds. While it
/// starts, requests fail with a network error or a 502/503 from the host.
///
/// [ServerWarmup] pings the health check (`GET /`) as early as possible so the
/// server is starting while the person types, and lets screens wait for it.
class ServerWarmup {
  ServerWarmup._();

  /// How long to keep trying before telling the person something is wrong.
  static const Duration maxWait = Duration(seconds: 90);

  /// True once the health check has answered at least once.
  static final ValueNotifier<bool> ready = ValueNotifier(false);

  static Future<bool>? _pending;

  static Dio _pingDio() => Dio(
        BaseOptions(
          baseUrl: ApiConfig.baseUrl,
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 20),
        ),
      );

  /// Starts waking the server, if it isn't already known to be awake.
  /// Safe to call many times: only one wake-up runs at once.
  static Future<bool> wake({Duration timeout = maxWait}) {
    if (ready.value) return Future.value(true);
    return _pending ??= _poll(timeout).whenComplete(() => _pending = null);
  }

  static Future<bool> _poll(Duration timeout) async {
    final dio = _pingDio();
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      try {
        final res = await dio.get('/');
        if (res.statusCode != null && res.statusCode! < 500) {
          ready.value = true;
          return true;
        }
      } on DioException catch (e) {
        // Any real answer from our server (even a 404) means it is up.
        final code = e.response?.statusCode;
        if (code != null && code < 500) {
          ready.value = true;
          return true;
        }
      } catch (_) {}
      if (DateTime.now().isBefore(deadline)) {
        await Future.delayed(const Duration(seconds: 2));
      }
    }
    return false;
  }

  /// Whether [e] looks like the server is still starting (or briefly
  /// unreachable), rather than a real answer such as wrong password.
  static bool isWakingError(Object e) {
    if (e is! DioException) return false;
    switch (e.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return true;
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode ?? 0;
        return code == 502 || code == 503 || code == 504;
      case DioExceptionType.unknown:
        return e.response == null;
      default:
        return false;
    }
  }

  /// Runs [request], and if it fails because the server is asleep, waits for
  /// the server to wake and tries again, until [maxWait] has passed.
  static Future<T> run<T>(Future<T> Function() request) async {
    final deadline = DateTime.now().add(maxWait);
    while (true) {
      try {
        final result = await request();
        ready.value = true;
        return result;
      } catch (e) {
        final left = deadline.difference(DateTime.now());
        if (!isWakingError(e) || left <= Duration.zero) rethrow;
        ready.value = false;
        final awake = await wake(timeout: left);
        if (!awake) rethrow;
      }
    }
  }
}

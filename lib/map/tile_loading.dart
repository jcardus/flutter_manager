import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cache/flutter_map_cache.dart';
import 'package:http/http.dart' as http;
import 'package:http_cache_file_store/http_cache_file_store.dart';
import 'package:path_provider/path_provider.dart';

/// Provides disk-cached tile loading with automatic retries.
///
/// Tile requests are cached to disk so previously visited map areas load
/// instantly without hitting the network. Transient failures (timeouts,
/// 429/5xx) are retried at the HTTP layer; flutter_map also reloads failed
/// tiles via [onTileError].
///
/// Cancellation-on-scroll is disabled: cancelling mid-flight left transparent
/// "success" tiles that never retried and appeared as permanent blanks.
class TileLoading {
  TileLoading._();

  static CacheStore? _store;
  static Dio? _dio;
  static final _attempts = Expando<int>('tileRetryAttempts');
  static const _tileRetryDelays = [
    Duration(seconds: 2),
    Duration(seconds: 5),
    Duration(seconds: 15),
    Duration(seconds: 30),
  ];

  static const _hitCacheOnErrorCodes = [
    404,
    408,
    429,
    500,
    502,
    503,
    504,
  ];

  /// Initialize the disk cache store during app startup.
  static Future<void> init() async {
    if (kIsWeb) {
      _store = MemCacheStore();
      return;
    }
    try {
      final cacheDir = await getApplicationCacheDirectory();
      final tilesDir = Directory('${cacheDir.path}/map_tiles');
      if (!tilesDir.existsSync()) {
        tilesDir.createSync(recursive: true);
      }
      _store = FileCacheStore(tilesDir.path);
    } catch (e) {
      debugPrint('Failed to initialize FileCacheStore: $e');
      _store = MemCacheStore();
    }
  }

  static Dio _sharedDio() {
    if (_dio != null) return _dio!;
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {
          'User-Agent': 'com.fleetmap.fleetmanager',
        },
      ),
    );
    dio.interceptors.add(_TileRetryInterceptor(dio));
    _dio = dio;
    return dio;
  }

  /// Returns a [CachedTileProvider] with persistent disk cache.
  static TileProvider provider() {
    final store = _store ?? MemCacheStore();
    return _StableCachedTileProvider(
      store: store,
      dio: _sharedDio(),
      cachePolicy: CachePolicy.forceCache,
      maxStale: const Duration(days: 30),
      hitCacheOnNetworkFailure: true,
      hitCacheOnErrorCodes: _hitCacheOnErrorCodes,
      keyBuilder: ({
        required Uri url,
        Map<String, String>? headers,
        Object? body,
      }) {
        // Normalize Google mt0–mt3 subdomains so tiles are shared.
        final host = url.host.replaceAll(
          RegExp(r'mt[0-3]\.google\.com'),
          'mt.google.com',
        );
        final normalized = url.replace(host: host);
        return CacheOptions.defaultCacheKeyBuilder(
          url: normalized,
          headers: headers,
          body: body,
        );
      },
    );
  }

  @visibleForTesting
  static bool isRetryableStatus(int status) =>
      status == 408 || status == 429 || status >= 500;

  @visibleForTesting
  static bool isRetryableError(Object error) {
    if (error is DioException) return isRetryableDioError(error);
    return error is! http.RequestAbortedException &&
        (error is TimeoutException ||
            error is SocketException ||
            error is HttpException ||
            error is http.ClientException);
  }

  @visibleForTesting
  static bool isRetryableDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.cancel:
        return false;
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode;
        return status != null && isRetryableStatus(status);
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return true;
    }
  }

  /// Reloads a failed tile after a delay, a few times.
  static void onTileError(TileImage tile, Object error, StackTrace? stackTrace) {
    final attempt = _attempts[tile] ?? 0;
    if (attempt >= _tileRetryDelays.length) return;
    _attempts[tile] = attempt + 1;
    Timer(_tileRetryDelays[attempt], () {
      if (tile.cancelLoading.isCompleted || !tile.loadError) return;
      tile.load();
    });
  }
}

/// Same as [CachedTileProvider] but keeps in-flight loads when tiles briefly
/// leave the viewport, avoiding cancel→transparent blanks that never retry.
class _StableCachedTileProvider extends CachedTileProvider {
  _StableCachedTileProvider({
    required super.store,
    super.dio,
    super.cachePolicy,
    super.maxStale,
    super.hitCacheOnNetworkFailure,
    super.hitCacheOnErrorCodes,
    super.keyBuilder,
  });

  /// flutter_map requires [getImage] when this is false. We disable cancel so
  /// prune does not abort Dio mid-flight (which paints a permanent blank tile).
  @override
  bool get supportsCancelLoading => false;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    // Never-completing future: CachedImageProvider only cancels when this
    // resolves, so scroll/prune cannot abort the request.
    return getImageWithCancelLoadingSupport(
      coordinates,
      options,
      Completer<void>().future,
    );
  }
}

/// Retries transient Dio failures a few times before failing the tile load.
class _TileRetryInterceptor extends Interceptor {
  _TileRetryInterceptor(this._dio, {this.maxRetries = 3});

  final Dio _dio;
  final int maxRetries;
  static const _extraKey = 'tileRetry';

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final attempt = err.requestOptions.extra[_extraKey] as int? ?? 0;
    if (attempt >= maxRetries || !TileLoading.isRetryableDioError(err)) {
      return handler.next(err);
    }

    err.requestOptions.extra[_extraKey] = attempt + 1;
    await Future<void>.delayed(Duration(milliseconds: 200 * (1 << attempt)));

    try {
      final response = await _dio.fetch<dynamic>(err.requestOptions);
      return handler.resolve(response);
    } on DioException catch (retryError) {
      return handler.next(retryError);
    }
  }
}

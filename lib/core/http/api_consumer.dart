import 'dart:convert';
import 'dart:developer';

import 'package:bayaa_delivery/extensions/context_extension.dart';
import 'package:dio/dio.dart';

import '../../main.dart';
import '../helpers/logger.dart';
import 'either.dart';
import 'failure.dart';
import 'interceptors.dart';

abstract final class ApiConsumer {
  Future<Either<Failure, Map<String, dynamic>>> get(
    String url, {
    Map<String, dynamic>? headers,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? data,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  });

  Future<Either<Failure, Map<String, dynamic>>> post(
    String url, {
    Map<String, dynamic>? data,
    FormData? formData,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  });

  Future<Either<Failure, Map<String, dynamic>>> postFormData(
    String url, {
    Map<String, dynamic>? data,
    FormData? formData,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  });

  Future<Either<Failure, Map<String, dynamic>>> patch(
    String url, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  });

  Future<Either<Failure, Map<String, dynamic>>> put(
    String url, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    bool formData = false,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  });

  Future<Either<Failure, Map<String, dynamic>>> delete(
    String url, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
  });

  Future<Either<Failure, String>> downloadFile({
    required String url,
    required String savePath,
    ProgressCallback? onReceiveProgress,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  });

  Future<Either<Failure, Map<String, dynamic>>> head(
    String url, {
    Map<String, dynamic>? headers,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  });

  Future<Either<Failure, Map<String, dynamic>>> uploadFile(
    String url, {
    required Map<String, dynamic> formData,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  });

  void addInterceptor(Interceptor interceptor);

  void removeAllInterceptors();

  void updateHeader(Map<String, dynamic> headers);

  Future<Either<Failure, Map<String, dynamic>>> retryApiCall(
    Future<Either<Failure, Map<String, dynamic>>> Function() apiCall, {
    int retryCount = 0,
  });
}

final class BaseApiConsumer implements ApiConsumer {
  final Dio _dio;
  final int maxRetries;
  final Duration retryDelay;

  BaseApiConsumer({
    required Dio dio,
    int maxRetries = 5,
    Duration retryDelay = const Duration(seconds: 2),
  }) : _dio = dio,
       maxRetries = 2,
       retryDelay = const Duration(seconds: 5);

  @override
  Future<Either<Failure, Map<String, dynamic>>> retryApiCall(
    Future<Either<Failure, Map<String, dynamic>>> Function() apiCall, {
    int retryCount = 2,
  }) async {
    final result = await apiCall();
    return result.fold((failure) async {
      if (retryCount < maxRetries) {
        log("API failed, retrying attempt #${retryCount + 1}");
        await Future.delayed(retryDelay);
        return retryApiCall(apiCall, retryCount: retryCount + 1);
      } else {
        log("Max retries reached, API failed: ${failure.message}");
        return Left(failure);
      }
    }, (success) => Right(success));
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> get(
    String url, {
    Map<String, dynamic>? headers,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? data,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    apiCall() async {
      try {
        final response = await _dio.get(
          url,
          queryParameters: queryParameters,
          options: Options(headers: headers),
          cancelToken: cancelToken,
          data: data,
          onReceiveProgress: onReceiveProgress,
        );
        if (response.data is Map<String, dynamic>) {
          return Right<Failure, Map<String, dynamic>>(
            response.data as Map<String, dynamic>,
          );
        } else {
          return Right<Failure, Map<String, dynamic>>({"data": response.data});
        }
      } on DioException catch (e) {
        loggerError(e.toString());
        final failure = _handleDioError(e);
        return Left<Failure, Map<String, dynamic>>(failure);
      } catch (e) {
        return Left<Failure, Map<String, dynamic>>(
          UnknownFailure(message: 'An unexpected error occurred: $e'),
        );
      }
    }

    return await retryApiCall(apiCall);
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> head(
    String url, {
    Map<String, dynamic>? headers,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await _dio.head(
        url,
        queryParameters: queryParameters,
        options: Options(headers: headers),
        cancelToken: cancelToken,
      );
      return Right<Failure, Map<String, dynamic>>(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      loggerError(e.toString());
      final failure = _handleDioError(e);
      return Left<Failure, Map<String, dynamic>>(failure);
    } catch (e) {
      return Left<Failure, Map<String, dynamic>>(
        UnknownFailure(message: 'An unexpected error occurred: $e'),
      );
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> patch(
    String url, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      Response response = await _dio.patch(
        url,
        queryParameters: queryParameters,
        options: Options(headers: headers),
        cancelToken: cancelToken,
        data: data,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );

      return Right(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      loggerError(e.toString());
      final failure = _handleDioError(e);
      return Left(failure);
    } catch (e) {
      return Left(
        UnknownFailure(message: 'An unexpected error occurred${e.toString()}'),
      );
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> post(
    String url, {
    Map<String, dynamic>? data,
    FormData? formData,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      Response response = await _dio.post(
        url,
        queryParameters: queryParameters,
        options: Options(headers: headers),
        data: data,
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
      log('right');
      return Right(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      log('left $e');
      loggerError(e.toString());
      final failure = _handleDioError(e);
      return Left(failure);
    } catch (e) {
      return Left(
        UnknownFailure(message: 'An unexpected error occurred${e.toString()}'),
      );
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> put(
    String url, {
    Object? data,
    bool formData = false,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      Response response = await _dio.put(
        url,
        queryParameters: queryParameters,
        options: Options(headers: headers),
        cancelToken: cancelToken,
        data: data,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );

      return Right(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      loggerError(e.toString());
      final failure = _handleDioError(e);
      return Left(failure);
    } catch (e) {
      return Left(
        UnknownFailure(message: 'An unexpected error occurred${e.toString()}'),
      );
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> delete(
    String url, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      Response response = await _dio.delete(
        url,
        queryParameters: queryParameters,
        data: data,
        options: Options(headers: headers),
        cancelToken: cancelToken,
      );

      return Right(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      loggerError(e.toString());
      final failure = _handleDioError(e);
      return Left(failure);
    } catch (e) {
      return Left(
        UnknownFailure(message: 'An unexpected error occurred${e.toString()}'),
      );
    }
  }

  @override
  Future<Either<Failure, String>> downloadFile({
    required String url,
    required String savePath,
    ProgressCallback? onReceiveProgress,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    try {
      await _dio.download(
        url,
        savePath,
        onReceiveProgress: onReceiveProgress,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );

      return Right(savePath);
    } on DioException catch (e) {
      loggerError(e.toString());
      return Left(_handleDioError(e));
    } catch (e) {
      return Left(
        UnknownFailure(message: 'An unexpected error occurred ${e.toString()}'),
      );
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> uploadFile(
    String url, {
    required Map<String, dynamic> formData,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      Response response = await _dio.post(
        url,
        data: FormData.fromMap(formData),
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );

      return Right(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      loggerError(e.toString());
      return Left(_handleDioError(e));
    } catch (e) {
      return Left(
        UnknownFailure(message: 'An unexpected error occurred${e.toString()}'),
      );
    }
  }

  @override
  void removeAllInterceptors() {
    _dio.options.headers.clear();
  }

  @override
  void updateHeader(Map<String, dynamic> headers) {
    _dio.options.headers.addAll(headers);
  }

  @override
  void addInterceptor(Interceptor interceptor) {
    _dio.interceptors.add(interceptor);
  }

  Failure _handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.cancel:
        navigatorKey.currentContext?.showErrorMessage('تم الغاء الطلب ');
        return ServerFailure(message: 'تم إلغاء الطلب ');

      case DioExceptionType.connectionTimeout:
        navigatorKey.currentContext?.showErrorMessage('انتهت مهلة الاتصال ');
        return ServerFailure(message: 'انتهت مهلة الاتصال ');

      case DioExceptionType.receiveTimeout:
        navigatorKey.currentContext?.showErrorMessage('انتهت مهلة الاتصال ');
        return ServerFailure(message: 'انتهت مهلة الاستقبال في الاتصال ');

      case DioExceptionType.sendTimeout:
        navigatorKey.currentContext?.showErrorMessage('انتهت مهلة الاتصال ');
        return ServerFailure(message: 'انتهت مهلة الإرسال في الاتصال ');

      case DioExceptionType.badResponse:
        if (error.response?.data != null) {
          try {
            final res = error.response!;
            final data = res.data;
            loggerFatal(res);
            logger(data);
            Map<String, dynamic>? decoded;
            String? textMessage;

            if (data is Map<String, dynamic>) {
              decoded = data;
            } else if (data is String) {
              try {
                decoded = json.decode(data) as Map<String, dynamic>;
              } catch (_) {
                textMessage = data.trim();
              }
            }

            final status = res.statusCode ?? 0;

            // if(status ==400){
            //   return ValidationFailure(message: decoded.toString(), errors: []);
            // }
            if (status == 503) {
              return ServerFailure(message: 'network failure ${error.message}');
            }
            if (status == 401) {
              final msg =
                  decoded?['message']?.toString() ??
                  decoded?['Message']?.toString() ??
                  textMessage ??
                  error.message ??
                  'غير مصرح لك';
              // Expired session: AuthInterceptor already logs out and informs the user.
              if (AuthInterceptor.isSessionExpiry(error)) {
                return UnauthorizedFailure(message: msg);
              }
              navigatorKey.currentContext?.showErrorMessage(msg);
              return ValidationFailure(
                message: msg,
                errors: [msg],
                statusCode: 401,
              );
            }
            if (status == 403 && AuthInterceptor.isSessionExpiry(error)) {
              // Suspended account: AuthInterceptor already logs out and shows
              // the server message.
              return UnauthorizedFailure(
                message:
                    AuthInterceptor.serverMessage(decoded ?? textMessage) ??
                    'حسابك موقوف',
              );
            }
            if (status == 413) {
              navigatorKey.currentContext?.showErrorMessage('حجم الملف كبير');
              return ServerFailure(message: 'حجم الملف كبير');
            }
            if (status == 404) {
              // Not shown here: callers decide (e.g. "number not registered",
              // or "order reassigned"). Keep the server's message when sent.
              return NotFoundFailure(
                message:
                    AuthInterceptor.serverMessage(decoded ?? textMessage) ??
                    'لا توجد نتائج',
              );
            }
            if (status == 429) {
              final msg =
                  AuthInterceptor.serverMessage(decoded ?? textMessage) ??
                  'طلبات كتير ورا بعض، استنى شوية وجرّب تاني';
              navigatorKey.currentContext?.showErrorMessage(msg);
              return ValidationFailure(
                message: msg,
                errors: [msg],
                statusCode: 429,
              );
            }
            if (status == 407) {
              loggerWarn('APP IS OPENED IN ANOTHER DEVICE');
              return SyncAppFailure(message: 'تم فتح التطبيق في جهاز آخر');
            }
            if (status == 402) {
              return PaymentFailure(message: error.message ?? "");
            }
            if (status == 409) {
              // Not shown here: the caller decides (e.g. "الطلب ده اتاخد").
              return ConflictFailure(
                message:
                    AuthInterceptor.serverMessage(decoded ?? textMessage) ??
                    'للأسف الطلب ده اتاخد',
              );
            }

            String? message =
                decoded?['message']?.toString() ??
                decoded?['Message']?.toString() ??
                textMessage;

            // ASP.NET ProblemDetails: { title, status, errors: { Field: [..] } }
            if (decoded != null && decoded['errors'] is Map) {
              final errors = decoded['errors'] as Map;
              final messages = <String>[];
              errors.forEach((key, value) {
                if (value is List) {
                  messages.addAll(value.map((e) => e.toString()));
                } else if (value != null) {
                  messages.add(value.toString());
                }
              });
              if (messages.isNotEmpty) {
                navigatorKey.currentContext?.showErrorMessage(messages.first);
                return ValidationFailure(
                  message: messages.first,
                  errors: messages,
                );
              }
            }
            message ??= decoded?['title']?.toString();

            if (decoded != null &&
                decoded.containsKey('result') &&
                decoded['result'] is Map) {
              final errors = decoded['result'] as Map<String, dynamic>;
              List<String> messages = [];

              errors.forEach((key, value) {
                if (value is List) {
                  messages.addAll(value.map((e) => '$key: $e'));
                } else if (value is String) {
                  messages.add('$key: $value');
                }
              });

              if (messages.isNotEmpty) {
                navigatorKey.currentContext?.showErrorMessage(messages.first);
                return ValidationFailure(
                  message: messages.first,
                  errors: messages,
                );
              }
            }

            if (message != null && message.isNotEmpty) {
              navigatorKey.currentContext?.showErrorMessage(message);
              if (status >= 400 && status < 500) {
                return ValidationFailure(
                  message: message,
                  errors: [message],
                  statusCode: status,
                );
              }
              return ServerFailure(message: message);
            }

            return ServerFailure(
              message: 'Received invalid status code: $status',
            );
          } catch (e) {
            return ServerFailure(
              message:
                  'Received invalid status code: ${error.response?.statusCode}',
            );
          }
        }
        // Same handling for bodiless responses.
        if (error.response?.statusCode == 404) {
          return NotFoundFailure(message: 'لا توجد نتائج');
        }
        if (error.response?.statusCode == 409) {
          return ConflictFailure(message: 'للأسف الطلب ده اتاخد');
        }
        if (error.response?.statusCode == 429) {
          const msg = 'طلبات كتير ورا بعض، استنى شوية وجرّب تاني';
          navigatorKey.currentContext?.showErrorMessage(msg);
          return ValidationFailure(message: msg, errors: const [msg]);
        }
        if (AuthInterceptor.isSessionExpiry(error)) {
          return UnauthorizedFailure(message: 'انتهت الجلسة');
        }
        return ServerFailure(
          message:
              'Received invalid status code: ${error.response?.statusCode}',
        );

      case DioExceptionType.badCertificate:
        return ServerFailure(message: 'تعذر الاتصال ');

      case DioExceptionType.connectionError:
        navigatorKey.currentContext?.showErrorMessage('تعذر الاتصال ');
        return NetworkFailure(message: 'تعذر الاتصال ');

      case DioExceptionType.unknown:
      default:
        return UnknownFailure(message: 'Unexpected error: ${error.message}');
    }
  }

  @override
  Future<Either<Failure, Map<String, dynamic>>> postFormData(
    String url, {
    Map<String, dynamic>? data,
    FormData? formData,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) async {
    try {
      Response response = await _dio.post(
        url,
        queryParameters: queryParameters,
        options: Options(headers: headers),
        data: formData,
        onSendProgress: onSendProgress,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
      log('right');
      return Right(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      log('left $e');
      loggerError(e.toString());
      final failure = _handleDioError(e);
      return Left(failure);
    } catch (e) {
      return Left(
        UnknownFailure(message: 'An unexpected error occurred${e.toString()}'),
      );
    }
  }
}

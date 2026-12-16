// Dio's request methods are generic; responses here are untyped JSON.
// ignore_for_file: inference_failure_on_function_invocation

import 'package:dio/dio.dart';
import 'package:mostaqem/src/core/dio/apis.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'dio_helper.g.dart';

@Riverpod(keepAlive: true)
DioHelper dioHelper(Ref ref) => DioHelper();

bool isProduction = const bool.fromEnvironment('dart.vm.product');

class DioHelper {
  // receiveTimeout is per byte event: slow but moving responses still finish.
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  Future<Response<dynamic>> getHTTP(
    String url, {
    Options? options,
    String? baseAPI,
  }) async {
    final uri = baseAPI ?? APIs.baseAPIURL;
    final path = '$uri$url';

    final response = await dio.get(path, options: options);
    return response;
  }

  Future<Response<dynamic>> postHTTP(
    String url,
    Map<String, dynamic> data,
    String? baseAPI,
  ) async {
    final uri = baseAPI ?? APIs.baseAPIURL;
    final path = '$uri$url';
    final response = await dio.post(path, data: data);
    return response;
  }
}

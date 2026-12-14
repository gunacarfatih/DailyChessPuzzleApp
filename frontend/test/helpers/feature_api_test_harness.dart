import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:daily_chess_puzzle/core/storage/auth_storage.dart';

class FeatureApiTestAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  int statusCode = 200;

  Object? response = <String, dynamic>{'success': true, 'data': null};

  Future<void> Function()? beforeResponse;

  RequestOptions get lastRequest => requests.last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);

    await beforeResponse?.call();

    return ResponseBody.fromString(
      jsonEncode(response),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  void success(Object? data) {
    statusCode = 200;
    response = {'success': true, 'status': 200, 'data': data};
  }

  void failure(int status, String code) {
    statusCode = status;
    response = {
      'success': false,
      'status': status,
      'errorCode': code,
      'message': 'Test failure',
      'data': null,
    };
  }

  @override
  void close({bool force = false}) {}
}

class FeatureApiTestHarness {
  FeatureApiTestHarness() {
    dio.httpClientAdapter = adapter;
  }

  final adapter = FeatureApiTestAdapter();

  final dio = Dio(
    BaseOptions(baseUrl: 'https://example.test', validateStatus: (_) => true),
  );

  Future<void> resetSession() async {
    FlutterSecureStorage.setMockInitialValues({});
    await AuthStorage.instance.beginSessionChange();
  }

  void dispose() {
    dio.close(force: true);
  }
}

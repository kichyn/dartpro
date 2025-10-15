import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import '../core/application.dart';
import '../core/request.dart';
import '../core/response.dart';
import '../core/context.dart';

class TestResponse {
  final int statusCode;
  final Map<String, String> headers;
  final String body;

  TestResponse(this.statusCode, this.headers, this.body);

  Map<String, dynamic> get json => jsonDecode(body);

  bool get isOk => statusCode >= 200 && statusCode < 300;
  bool get isClientError => statusCode >= 400 && statusCode < 500;
  bool get isServerError => statusCode >= 500;
}

class TestRequest {
  final String method;
  final String path;
  final Map<String, String> headers = {};
  final Map<String, String> query = {};
  String? _body;
  String? _authToken;

  TestRequest(this.method, this.path);

  TestRequest header(String name, String value) {
    headers[name.toLowerCase()] = value;
    return this;
  }

  TestRequest authenticate(String token) {
    _authToken = token;
    return this;
  }

  TestRequest json(Map<String, dynamic> data) {
    _body = jsonEncode(data);
    header('content-type', 'application/json');
    return this;
  }

  TestRequest form(Map<String, String> data) {
    _body = data.entries
        .map((e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
    header('content-type', 'application/x-www-form-urlencoded');
    return this;
  }

  TestRequest queryParam(String key, String value) {
    query[key] = value;
    return this;
  }

  Future<TestResponse> send(Application app) async {
    if (_authToken != null) {
      header('authorization', 'Bearer $_authToken');
    }

    // Create mock HTTP request
    final uri = Uri.parse('http://localhost$path')
        .replace(queryParameters: query.isNotEmpty ? query : null);
    final mockRequest = MockHttpRequest(method, uri, headers, _body);

    // Process through application
    final mockResponse = MockHttpResponse();
    final appRequest = AppRequest.fromHttpRequest(mockRequest);
    final appResponse = AppResponse(mockResponse);
    final context = Context(appRequest, appResponse);

    try {
      // Execute middlewares and route
      await app.executeMiddlewares(context, 0);
    } catch (e) {
      // Handle errors appropriately
      context.response.status(500).json({'error': 'Internal Server Error'});
    }

    return TestResponse(
      mockResponse.statusCode,
      mockResponse.headersMap,
      mockResponse.body,
    );
  }
}

class TestClient {
  final Application app;

  TestClient(this.app);

  TestRequest get(String path) => TestRequest('GET', path);
  TestRequest post(String path) => TestRequest('POST', path);
  TestRequest put(String path) => TestRequest('PUT', path);
  TestRequest delete(String path) => TestRequest('DELETE', path);
  TestRequest patch(String path) => TestRequest('PATCH', path);
  TestRequest head(String path) => TestRequest('HEAD', path);
  TestRequest options(String path) => TestRequest('OPTIONS', path);
}

// Mock classes for testing
class MockHttpRequest implements HttpRequest {
  @override
  final String method;

  @override
  final Uri uri;

  final Map<String, String> _headers;
  final String? _body;

  MockHttpRequest(this.method, this.uri, this._headers, this._body);

  @override
  HttpHeaders get headers => MockHttpHeaders(_headers);

  @override
  List<Cookie> get cookies => [];

  @override
  Stream<List<int>> get stream async* {
    if (_body != null) {
      yield utf8.encode(_body!);
    }
  }

  @override
  Future<T> fold<T>(T initialValue, T Function(T, Uint8List) combine) async {
    if (_body != null) {
      return combine(initialValue, Uint8List.fromList(utf8.encode(_body!)));
    }
    return initialValue;
  }

  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  HttpResponse get response => throw UnimplementedError();

  // Implement other required methods as needed
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockHttpResponse implements HttpResponse {
  int _statusCode = 200;
  final Map<String, String> _headers = {};
  final StringBuffer _buffer = StringBuffer();

  @override
  int get statusCode => _statusCode;

  @override
  set statusCode(int value) => _statusCode = value;

  @override
  HttpHeaders get headers => MockHttpHeaders(_headers);

  Map<String, String> get headersMap => Map<String, String>.from(_headers);
  String get body => _buffer.toString();

  @override
  void write(Object? object) {
    _buffer.write(object?.toString() ?? '');
  }

  @override
  void add(List<int> data) {
    _buffer.write(utf8.decode(data));
  }

  @override
  Future<void> close() async {}

  @override
  List<Cookie> get cookies => [];

  // Implement other required methods as needed
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockHttpHeaders implements HttpHeaders {
  final Map<String, String> _headers;

  MockHttpHeaders(this._headers);

  @override
  List<String>? operator [](String name) {
    final value = _headers[name.toLowerCase()];
    return value != null ? [value] : null;
  }

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _headers[name.toLowerCase()] = value.toString();
  }

  @override
  String? value(String name) => _headers[name.toLowerCase()];

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _headers.forEach((name, value) => action(name, [value]));
  }

  // Implement other required methods as needed
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

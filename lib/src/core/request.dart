import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

class AppRequest {
  final HttpRequest _httpRequest;
  Map<String, dynamic>? _body;
  Map<String, String>? _query;
  Map<String, String>? _headers;

  AppRequest._(this._httpRequest);

  factory AppRequest.fromHttpRequest(HttpRequest request) {
    return AppRequest._(request);
  }

  String get method => _httpRequest.method;
  Uri get uri => _httpRequest.uri;

  Map<String, String> get query {
    _query ??= Map<String, String>.from(_httpRequest.uri.queryParameters);
    return _query!;
  }

  Map<String, String> get headers {
    if (_headers == null) {
      _headers = <String, String>{};
      _httpRequest.headers.forEach((name, values) {
        _headers![name.toLowerCase()] = values.join(', ');
      });
    }
    return _headers!;
  }

  String? header(String name) => headers[name.toLowerCase()];

  Future<String> text() async {
    final bytes = await _httpRequest
        .fold<List<int>>([], (previous, element) => previous..addAll(element));
    return utf8.decode(bytes);
  }

  Future<Map<String, dynamic>> json() async {
    if (_body != null) return _body!;

    final contentType = header('content-type') ?? '';
    if (!contentType.contains('application/json')) {
      throw ArgumentError('Request is not JSON');
    }

    final text = await this.text();
    _body = jsonDecode(text);
    return _body!;
  }

  Future<Uint8List> bytes() async {
    final bytes = await _httpRequest
        .fold<List<int>>([], (previous, element) => previous..addAll(element));
    return Uint8List.fromList(bytes);
  }

  Future<Map<String, String>> formData() async {
    final contentType = header('content-type') ?? '';
    if (!contentType.contains('application/x-www-form-urlencoded')) {
      throw ArgumentError('Request is not form data');
    }

    final text = await this.text();
    final data = <String, String>{};

    for (final pair in text.split('&')) {
      final parts = pair.split('=');
      if (parts.length == 2) {
        data[Uri.decodeComponent(parts[0])] = Uri.decodeComponent(parts[1]);
      }
    }

    return data;
  }

  bool get isJson =>
      (header('content-type') ?? '').contains('application/json');
  bool get isFormData => (header('content-type') ?? '')
      .contains('application/x-www-form-urlencoded');
  bool get isMultipart =>
      (header('content-type') ?? '').contains('multipart/form-data');

  String? get contentType => header('content-type');
  int? get contentLength {
    final length = header('content-length');
    return length != null ? int.tryParse(length) : null;
  }

  String get userAgent => header('user-agent') ?? '';
  String get host => header('host') ?? '';
  String? get authorization => header('authorization');

  List<Cookie> get cookies => _httpRequest.cookies;

  String? cookie(String name) {
    for (final cookie in cookies) {
      if (cookie.name == name) return cookie.value;
    }
    return null;
  }

  bool get isSecure =>
      _httpRequest.connectionInfo?.remoteAddress.isLoopback == false;
  InternetAddress? get remoteAddress =>
      _httpRequest.connectionInfo?.remoteAddress;
  int? get remotePort => _httpRequest.connectionInfo?.remotePort;
}

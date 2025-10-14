import 'dart:io';
import 'dart:convert';

class AppResponse {
  final HttpResponse _httpResponse;
  bool _headersSent = false;

  AppResponse(this._httpResponse);

  AppResponse status(int statusCode) {
    if (!_headersSent) {
      _httpResponse.statusCode = statusCode;
    }
    return this;
  }

  int get statusCode => _httpResponse.statusCode;

  AppResponse header(String name, String value) {
    if (!_headersSent) {
      _httpResponse.headers.set(name, value);
    }
    return this;
  }

  AppResponse headers(Map<String, String> headers) {
    if (!_headersSent) {
      headers.forEach((name, value) {
        _httpResponse.headers.set(name, value);
      });
    }
    return this;
  }

  AppResponse contentType(String type) {
    return header('content-type', type);
  }

  Future<void> json(dynamic data) async {
    contentType('application/json; charset=utf-8');
    await send(jsonEncode(data));
  }

  Future<void> badRequest([dynamic message]) async {
    status(400);
    if (message is Map<String, List<String>>) {
      await json({'errors': message});
    } else if (message is String) {
      await json({'error': message});
    } else {
      await json({'error': 'Bad Request'});
    }
  }

  Future<void> unauthorized([String? message]) async {
    status(401);
    await json({'error': message ?? 'Unauthorized'});
  }

  Future<void> forbidden([String? message]) async {
    status(403);
    await json({'error': message ?? 'Forbidden'});
  }

  Future<void> notFound([String? message]) async {
    status(404);
    await json({'error': message ?? 'Not Found'});
  }

  Future<void> created([dynamic data]) async {
    status(201);
    if (data != null) {
      await json(data);
    } else {
      await send('');
    }
  }

  Future<void> ok([dynamic data]) async {
    status(200);
    if (data != null) {
      await json(data);
    } else {
      await send('');
    }
  }

  Future<void> send(String data) async {
    if (!_headersSent) {
      _headersSent = true;
      _httpResponse.write(data);
    }
    await _httpResponse.close();
  }

  Future<void> sendBytes(List<int> bytes) async {
    if (!_headersSent) {
      _headersSent = true;
      _httpResponse.add(bytes);
    }
    await _httpResponse.close();
  }

  Future<void> sendFile(File file) async {
    if (!await file.exists()) {
      status(404);
      await json({'error': 'File not found'});
      return;
    }

    final stat = await file.stat();
    final mimeType = _getMimeType(file.path);
    
    contentType(mimeType);
    header('content-length', stat.size.toString());
    header('last-modified', HttpDate.format(stat.modified));

    if (!_headersSent) {
      _headersSent = true;
      await file.openRead().pipe(_httpResponse);
    }
  }

  AppResponse cookie(String name, String value, {
    int? maxAge,
    DateTime? expires,
    String? domain,
    String? path,
    bool secure = false,
    bool httpOnly = true,
    String? sameSite,
  }) {
    final cookie = Cookie(name, value);
    if (maxAge != null) cookie.maxAge = maxAge;
    if (expires != null) cookie.expires = expires;
    if (domain != null) cookie.domain = domain;
    if (path != null) cookie.path = path;
    cookie.secure = secure;
    cookie.httpOnly = httpOnly;
    if (sameSite != null) {
      // Note: Dart's Cookie class doesn't have sameSite property
      // This would need to be handled manually in production
    }
    
    _httpResponse.cookies.add(cookie);
    return this;
  }

  AppResponse clearCookie(String name, {String? domain, String? path}) {
    final cookie = Cookie(name, '');
    cookie.expires = DateTime.fromMillisecondsSinceEpoch(0);
    if (domain != null) cookie.domain = domain;
    if (path != null) cookie.path = path;
    
    _httpResponse.cookies.add(cookie);
    return this;
  }

  Future<void> redirect(String location, [int statusCode = 302]) async {
    status(statusCode);
    header('location', location);
    await send('');
  }

  String _getMimeType(String path) {
    final extension = path.split('.').last.toLowerCase();
    const mimeTypes = {
      'html': 'text/html',
      'css': 'text/css',
      'js': 'application/javascript',
      'json': 'application/json',
      'png': 'image/png',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'gif': 'image/gif',
      'svg': 'image/svg+xml',
      'pdf': 'application/pdf',
      'txt': 'text/plain',
    };
    
    return mimeTypes[extension] ?? 'application/octet-stream';
  }
}
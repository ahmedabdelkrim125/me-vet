import 'package:http/http.dart' as http;

class CachedHttpClient extends http.BaseClient {
  CachedHttpClient._();

  static final CachedHttpClient instance = CachedHttpClient._();

  static const Duration _ttl = Duration(minutes: 3);
  static const List<String> _liveResources = [
    '/rest/v1/notifications',
    '/rest/v1/device_push_tokens',
    '/rest/v1/profiles',
  ];
  static const List<String> _silentCalls = [
    '/rpc/generate_today_visits',
    '/rpc/admin_verify_delete_password',
  ];

  final http.Client _inner = http.Client();
  final Map<String, _CacheEntry> _entries = {};
  int _generation = 0;

  void clear() {
    _generation++;
    _entries.clear();
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final path = request.url.path;
    final isRest = path.contains('/rest/v1/');
    final isFunction = path.contains('/functions/v1/');
    if (!isRest && !isFunction) return _inner.send(request);
    if (_liveResources.any(path.contains) || _silentCalls.any(path.endsWith)) {
      return _inner.send(request);
    }
    if (isRest && _isRead(request)) return _read(request);

    clear();
    try {
      return await _inner.send(request);
    } finally {
      clear();
    }
  }

  bool _isRead(http.BaseRequest request) {
    if (request.method == 'GET' || request.method == 'HEAD') return true;
    final path = request.url.path;
    return path.contains('/rpc/get_') || path.contains('/rpc/search_');
  }

  Future<http.StreamedResponse> _read(http.BaseRequest request) async {
    final key = [
      request.method,
      request.url,
      request.headers['authorization'],
      request.headers['accept'],
      request.headers['prefer'],
      request.headers['range'],
      if (request is http.Request) request.body,
    ].join('|');

    final cached = _entries[key];
    if (cached != null && DateTime.now().difference(cached.savedAt) < _ttl) {
      return cached.toResponse(request);
    }

    final generation = _generation;
    final response = await http.Response.fromStream(await _inner.send(request));
    final entry = _CacheEntry(response);
    final succeeded = response.statusCode >= 200 && response.statusCode < 300;
    if (succeeded && generation == _generation) _entries[key] = entry;
    return entry.toResponse(request);
  }
}

class _CacheEntry {
  _CacheEntry(this.response) : savedAt = DateTime.now();

  final http.Response response;
  final DateTime savedAt;

  http.StreamedResponse toResponse(http.BaseRequest request) {
    return http.StreamedResponse(
      http.ByteStream.fromBytes(response.bodyBytes),
      response.statusCode,
      contentLength: response.bodyBytes.length,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
      request: request,
    );
  }
}

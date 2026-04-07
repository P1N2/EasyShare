import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import '../models/transfer_file.dart';
import 'easy_share_paths.dart';

enum _MpPhase { seekBoundary, headers, body, done }

class ServerService {
  static const int defaultPort = 3000;

  HttpServer? _server;
  bool _isRunning = false;
  String? _localIp;
  int _port = defaultPort;

  final StreamController<TransferFile> _fileController =
      StreamController<TransferFile>.broadcast();
  final StreamController<bool> _statusController =
      StreamController<bool>.broadcast();

  Stream<TransferFile> get fileStream => _fileController.stream;
  Stream<bool> get statusStream => _statusController.stream;

  bool get isRunning => _isRunning;
  String? get localIp => _localIp;
  int get port => _port;

  String get serverUrl =>
      _localIp != null ? 'http://$_localIp:$_port' : 'http://localhost:$_port';

  Future<void> start({int port = defaultPort}) async {
    if (_isRunning) return;
    _port = port;
    _localIp = await _getLocalIp();

    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, _port);
      _isRunning = true;
      _statusController.add(true);
      _handleRequests();
    } catch (e) {
      throw Exception('Failed to start server on port $_port: $e');
    }
  }

  Future<void> stop() async {
    if (!_isRunning) return;
    await _server?.close(force: true);
    _server = null;
    _isRunning = false;
    _statusController.add(false);
  }

  Future<String?> _getLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: false,
      );
      for (var interface in interfaces) {
        for (var addr in interface.addresses) {
          final ip = addr.address;
          if (ip.startsWith('192.168.') ||
              ip.startsWith('10.') ||
              ip.startsWith('172.')) {
            return ip;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  void _handleRequests() {
    _server?.listen((HttpRequest request) async {
      _addCorsHeaders(request.response);

      if (request.method == 'OPTIONS') {
        request.response.statusCode = HttpStatus.ok;
        await request.response.close();
        return;
      }

      final path = request.uri.path;

      if (path == '/' || path == '/index.html') {
        await _serveWebInterface(request);
      } else if (path == '/upload' && request.method == 'POST') {
        await _handleUpload(request);
      } else if (path == '/api/files' && request.method == 'GET') {
        await _handleListFiles(request);
      } else if (path == '/download' && request.method == 'GET') {
        await _handleDownload(request);
      } else if (path == '/status') {
        await _serveStatus(request);
      } else {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
      }
    });
  }

  void _addCorsHeaders(HttpResponse response) {
    response.headers.add('Access-Control-Allow-Origin', '*');
    response.headers.add(
      'Access-Control-Allow-Methods',
      'GET, POST, OPTIONS',
    );
    response.headers.add('Access-Control-Allow-Headers', '*');
  }

  Future<void> _serveWebInterface(HttpRequest request) async {
    try {
      final html = await rootBundle.loadString('assets/web/index.html');
      request.response.headers.contentType = ContentType.html;
      request.response.write(html);
    } catch (e) {
      request.response.statusCode = HttpStatus.internalServerError;
      request.response.write('Error loading interface: $e');
    }
    await request.response.close();
  }

  Future<void> _serveStatus(HttpRequest request) async {
    request.response.headers.contentType = ContentType.json;
    request.response.write(
      jsonEncode({'status': 'online', 'device': 'EasyShare'}),
    );
    await request.response.close();
  }

  Future<void> _handleListFiles(HttpRequest request) async {
    try {
      final dir = await getEasyShareSaveDirectory();
      final list = <Map<String, dynamic>>[];
      if (await dir.exists()) {
        await for (final entity in dir.list(followLinks: false)) {
          if (entity is! File) continue;
          try {
            final st = await entity.stat();
            final name = entity.uri.pathSegments.isNotEmpty
                ? entity.uri.pathSegments.last
                : entity.path.split(Platform.pathSeparator).last;
            list.add({
              'name': name,
              'size': st.size,
              'modified': st.modified.millisecondsSinceEpoch,
            });
          } catch (_) {}
        }
      }
      list.sort(
        (a, b) => (b['modified'] as int).compareTo(a['modified'] as int),
      );
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode({'files': list}));
    } catch (e) {
      request.response.statusCode = HttpStatus.internalServerError;
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode({'error': '$e', 'files': []}));
    }
    await request.response.close();
  }

  Future<void> _handleDownload(HttpRequest request) async {
    final rawName = request.uri.queryParameters['name'];
    if (rawName == null || rawName.isEmpty) {
      request.response.statusCode = HttpStatus.badRequest;
      await request.response.close();
      return;
    }

    late final String safeName;
    try {
      safeName = _safeDownloadBasename(rawName);
    } catch (_) {
      request.response.statusCode = HttpStatus.badRequest;
      await request.response.close();
      return;
    }

    final dir = await getEasyShareSaveDirectory();
    final file = File('${dir.path}/$safeName');

    if (!await file.exists()) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }

    final rootAbs = dir.absolute.path;
    final fileAbs = file.absolute.path;
    if (!_isPathInsideRoot(rootAbs, fileAbs)) {
      request.response.statusCode = HttpStatus.forbidden;
      await request.response.close();
      return;
    }

    try {
      final len = await file.length();
      request.response.headers.contentType = ContentType.binary;
      request.response.contentLength = len;
      request.response.headers.set(
        'Content-Disposition',
        'attachment; filename="${_escapeDispositionFilename(safeName)}"',
      );
      await request.response.addStream(file.openRead());
    } catch (_) {
      request.response.statusCode = HttpStatus.internalServerError;
    }
    await request.response.close();
  }

  static bool _isPathInsideRoot(String rootAbs, String fileAbs) {
    final sep = Platform.pathSeparator;
    final root = rootAbs.endsWith(sep) ? rootAbs : '$rootAbs$sep';
    if (fileAbs == rootAbs) return false;
    return fileAbs.startsWith(root);
  }

  static String _safeDownloadBasename(String raw) {
    final decoded = Uri.decodeQueryComponent(raw);
    if (decoded.contains('/') || decoded.contains('\\')) {
      throw const FormatException('invalid path');
    }
    final base = decoded.split(RegExp(r'[/\\]')).last;
    if (base.isEmpty || base == '..' || base.contains('..')) {
      throw const FormatException('invalid name');
    }
    return base;
  }

  static String _escapeDispositionFilename(String name) {
    return name.replaceAll('"', '');
  }

  Future<void> _handleUpload(HttpRequest request) async {
    try {
      final contentType = request.headers.contentType;

      if (contentType == null ||
          !contentType.mimeType.contains('multipart/form-data')) {
        request.response.statusCode = HttpStatus.badRequest;
        request.response.write('Expected multipart/form-data');
        await request.response.close();
        return;
      }

      final boundary = contentType.parameters['boundary'];
      if (boundary == null) {
        request.response.statusCode = HttpStatus.badRequest;
        await request.response.close();
        return;
      }

      final files = await _parseMultipartStreaming(request, boundary);

      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'success': true,
          'files': files.map((f) => {'name': f.name, 'size': f.size}).toList(),
        }),
      );
    } catch (e) {
      request.response.statusCode = HttpStatus.internalServerError;
      request.response.write(jsonEncode({'success': false, 'error': '$e'}));
    }
    await request.response.close();
  }

  Future<List<TransferFile>> _parseMultipartStreaming(
    HttpRequest request,
    String boundary,
  ) async {
    final saveDir = await getEasyShareSaveDirectory();
    if (!await saveDir.exists()) {
      await saveDir.create(recursive: true);
    }

    final results = <TransferFile>[];
    final openBoundary = utf8.encode('--$boundary');
    final partEnd = utf8.encode('\r\n--$boundary');
    final overlap = partEnd.isEmpty ? 0 : partEnd.length - 1;

    var phase = _MpPhase.seekBoundary;
    final buf = <int>[];
    IOSink? sink;
    File? outFile;

    Future<void> finishFilePart() async {
      if (sink == null) return;
      await sink!.flush();
      await sink!.close();
      sink = null;
      if (outFile != null && await outFile!.exists()) {
        final st = await outFile!.stat();
        final name = outFile!.uri.pathSegments.isNotEmpty
            ? outFile!.uri.pathSegments.last
            : outFile!.path.split(Platform.pathSeparator).last;
        final tf = TransferFile(
          id: '${DateTime.now().microsecondsSinceEpoch}_${results.length}',
          name: name,
          size: st.size,
          timestamp: DateTime.now(),
          status: TransferStatus.completed,
          localPath: outFile!.path,
          bytesReceived: st.size,
        );
        results.add(tf);
        _fileController.add(tf);
        await notifyAndroidMediaScanner(outFile!.path);
      }
      outFile = null;
    }

    Future<void> processBuffer() async {
      while (true) {
        if (phase == _MpPhase.done) return;

        if (phase == _MpPhase.seekBoundary) {
          final i = _indexOfSublist(buf, openBoundary);
          if (i == null) {
            _trimPrefixKeepingSuffix(buf, openBoundary.length + 4);
            return;
          }
          buf.removeRange(0, i + openBoundary.length);
          if (buf.length >= 2 && buf[0] == 13 && buf[1] == 10) {
            buf.removeRange(0, 2);
          }
          if (buf.length >= 2 && buf[0] == 45 && buf[1] == 45) {
            phase = _MpPhase.done;
            buf.clear();
            return;
          }
          phase = _MpPhase.headers;
          continue;
        }

        if (phase == _MpPhase.headers) {
          final he = _indexOfDoubleCrlf(buf);
          if (he == null) {
            _trimPrefixKeepingSuffix(buf, 65536);
            return;
          }
          final headerBytes = buf.sublist(0, he);
          buf.removeRange(0, he + 4);
          final headers = utf8.decode(headerBytes);
          final filename = _filenameFromDisposition(headers);
          if (filename != null && filename.isNotEmpty) {
            outFile = await uniqueFileInDirectory(saveDir, filename);
            sink = outFile!.openWrite();
          } else {
            outFile = null;
            sink = null;
          }
          phase = _MpPhase.body;
          continue;
        }

        if (phase == _MpPhase.body) {
          final i = _indexOfSublist(buf, partEnd);
          if (i != null) {
            if (sink != null && i > 0) {
              sink!.add(buf.sublist(0, i));
            }
            await finishFilePart();
            buf.removeRange(0, i + partEnd.length);

            if (buf.length >= 2 && buf[0] == 45 && buf[1] == 45) {
              phase = _MpPhase.done;
              buf.clear();
              return;
            }
            if (buf.length >= 2 && buf[0] == 13 && buf[1] == 10) {
              buf.removeRange(0, 2);
              phase = _MpPhase.headers;
              continue;
            }
            phase = _MpPhase.done;
            buf.clear();
            return;
          }

          if (buf.length > overlap) {
            final n = buf.length - overlap;
            if (sink != null) {
              sink!.add(buf.sublist(0, n));
            }
            buf.removeRange(0, n);
          }
          return;
        }
      }
    }

    try {
      await for (final chunk in request) {
        buf.addAll(chunk);
        await processBuffer();
        if (phase == _MpPhase.done) break;
      }
      await processBuffer();
    } finally {
      if (sink != null) {
        try {
          await sink!.flush();
          await sink!.close();
        } catch (_) {}
        sink = null;
        if (outFile != null) {
          try {
            if (await outFile!.exists()) await outFile!.delete();
          } catch (_) {}
          outFile = null;
        }
      }
    }

    return results;
  }

  static int? _indexOfSublist(List<int> data, List<int> pattern) {
    if (pattern.isEmpty || data.length < pattern.length) return null;
    outer:
    for (var i = 0; i <= data.length - pattern.length; i++) {
      for (var j = 0; j < pattern.length; j++) {
        if (data[i + j] != pattern[j]) continue outer;
      }
      return i;
    }
    return null;
  }

  static int? _indexOfDoubleCrlf(List<int> buf) {
    for (var i = 0; i < buf.length - 3; i++) {
      if (buf[i] == 13 &&
          buf[i + 1] == 10 &&
          buf[i + 2] == 13 &&
          buf[i + 3] == 10) {
        return i;
      }
    }
    return null;
  }

  static void _trimPrefixKeepingSuffix(List<int> buf, int maxTail) {
    if (buf.length > maxTail) {
      buf.removeRange(0, buf.length - maxTail);
    }
  }

  static String? _filenameFromDisposition(String headers) {
    final quoted = RegExp(
      r'filename="([^"]*)"',
      caseSensitive: false,
    ).firstMatch(headers);
    if (quoted != null) {
      final v = quoted.group(1);
      if (v != null && v.isNotEmpty) return v;
    }
    final plain = RegExp(
      r'filename=([^;\r\n]+)',
      caseSensitive: false,
    ).firstMatch(headers);
    if (plain != null) {
      var v = plain.group(1)?.trim();
      if (v != null && v.startsWith('"') && v.endsWith('"') && v.length >= 2) {
        v = v.substring(1, v.length - 1);
      }
      if (v != null && v.isNotEmpty) return v;
    }
    return null;
  }

  void dispose() {
    stop();
    _fileController.close();
    _statusController.close();
  }
}

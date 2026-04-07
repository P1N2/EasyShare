import 'package:flutter/foundation.dart';
import '../models/transfer_file.dart';
import 'server_service.dart';

class AppState extends ChangeNotifier {
  final ServerService _serverService = ServerService();

  bool _isServerRunning = false;
  String? _localIp;
  int _port = ServerService.defaultPort;
  final List<TransferFile> _transfers = [];
  String? _errorMessage;
  bool _isStarting = false;

  bool get isServerRunning => _isServerRunning;
  String? get localIp => _localIp;
  int get port => _port;
  List<TransferFile> get transfers => List.unmodifiable(_transfers);
  String? get errorMessage => _errorMessage;
  bool get isStarting => _isStarting;
  String get serverUrl => _serverService.serverUrl;

  int get completedCount =>
      _transfers.where((f) => f.status == TransferStatus.completed).length;

  AppState() {
    _serverService.fileStream.listen(_onFileReceived);
    _serverService.statusStream.listen(_onStatusChanged);
  }

  void _onFileReceived(TransferFile file) {
    _transfers.insert(0, file);
    notifyListeners();
  }

  void _onStatusChanged(bool running) {
    _isServerRunning = running;
    notifyListeners();
  }

  Future<void> startServer() async {
    if (_isStarting || _isServerRunning) return;
    _isStarting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _serverService.start(port: _port);
      _localIp = _serverService.localIp;
      _isServerRunning = true;
    } catch (e) {
      _errorMessage = e.toString();
      _isServerRunning = false;
    } finally {
      _isStarting = false;
      notifyListeners();
    }
  }

  Future<void> stopServer() async {
    await _serverService.stop();
    _isServerRunning = false;
    notifyListeners();
  }

  void clearTransfers() {
    _transfers.clear();
    notifyListeners();
  }

  void setPort(int port) {
    _port = port;
    notifyListeners();
  }

  @override
  void dispose() {
    _serverService.dispose();
    super.dispose();
  }
}

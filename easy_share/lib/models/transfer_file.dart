enum TransferStatus { receiving, completed, failed }

class TransferFile {
  final String id;
  final String name;
  final int size;
  final DateTime timestamp;
  TransferStatus status;
  String? localPath;
  int bytesReceived;

  TransferFile({
    required this.id,
    required this.name,
    required this.size,
    required this.timestamp,
    this.status = TransferStatus.receiving,
    this.localPath,
    this.bytesReceived = 0,
  });

  double get progress => size > 0 ? bytesReceived / size : 0.0;

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    if (size < 1024 * 1024 * 1024) {
      return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(size / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  String get fileExtension {
    final parts = name.split('.');
    return parts.length > 1 ? parts.last.toLowerCase() : '';
  }

  bool get isImage => ['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'bmp'].contains(fileExtension);
  bool get isVideo => ['mp4', 'mov', 'avi', 'mkv', 'webm'].contains(fileExtension);
  bool get isAudio => ['mp3', 'wav', 'aac', 'flac', 'm4a', 'ogg'].contains(fileExtension);
  bool get isPdf => fileExtension == 'pdf';
  bool get isDocument => ['doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'csv'].contains(fileExtension);

  String get typeIcon {
    if (isImage) return '🖼️';
    if (isVideo) return '🎬';
    if (isAudio) return '🎵';
    if (isPdf) return '📄';
    if (isDocument) return '📝';
    return '📁';
  }
}

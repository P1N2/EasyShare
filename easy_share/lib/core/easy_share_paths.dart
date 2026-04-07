import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const _mediaScanChannel = MethodChannel('com.izzi.easy_share/files');

Future<Directory> getEasyShareSaveDirectory() async {
  if (Platform.isAndroid) {
    return Directory('/storage/emulated/0/Download/EasyShare');
  }
  final docs = await getApplicationDocumentsDirectory();
  return Directory('${docs.path}/EasyShare');
}

/// Évite les collisions de noms dans [dir].
Future<File> uniqueFileInDirectory(Directory dir, String filename) async {
  var finalName = filename;
  var file = File('${dir.path}/$finalName');
  if (await file.exists()) {
    final nameParts = filename.split('.');
    final base = nameParts.length > 1
        ? nameParts.sublist(0, nameParts.length - 1).join('.')
        : filename;
    final ext = nameParts.length > 1 ? '.${nameParts.last}' : '';
    finalName = '${base}_${DateTime.now().millisecondsSinceEpoch}$ext';
    file = File('${dir.path}/$finalName');
  }
  return file;
}

/// Notifie le scanner média Android pour que le fichier apparaisse tout de suite
/// dans Fichiers / Téléchargements.
Future<void> notifyAndroidMediaScanner(String filePath) async {
  if (!Platform.isAndroid) return;
  try {
    await _mediaScanChannel.invokeMethod<void>('scanFile', {'path': filePath});
  } catch (_) {}
}

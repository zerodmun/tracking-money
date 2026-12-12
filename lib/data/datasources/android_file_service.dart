import 'package:flutter/services.dart';

class PickedFileData {
  final String name;
  final Uint8List bytes;

  const PickedFileData({required this.name, required this.bytes});
}

class AndroidFileService {
  static const MethodChannel _channel =
      MethodChannel('com.trackingmoney.app/files');

  Future<PickedFileData?> pickSpreadsheet() async {
    final result =
        await _channel.invokeMapMethod<String, dynamic>('pickSpreadsheet');
    if (result == null) return null;
    final name = result['name'] as String? ?? 'imported_file';
    final bytes = result['bytes'] as Uint8List?;
    if (bytes == null) return null;
    return PickedFileData(name: name, bytes: bytes);
  }

  Future<String?> saveFileToUserLocation({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    return _channel.invokeMethod<String>('saveFileToUserLocation', {
      'fileName': fileName,
      'mimeType': mimeType,
      'bytes': bytes,
    });
  }

  Future<String?> shareFile({
    required String fileName,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    return _channel.invokeMethod<String>('shareFile', {
      'fileName': fileName,
      'mimeType': mimeType,
      'bytes': bytes,
    });
  }
}

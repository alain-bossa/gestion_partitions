import 'dart:typed_data';

/// Version utilisée hors Web : ne fait rien.
/// Le dépôt ne l'instancie jamais, car il teste `kIsWeb`.
class WebBinaryStore {
  Future<void> writeBytes(String key, Uint8List bytes) async {}
  Future<Uint8List?> readBytes(String key) async => null;
  Future<void> deleteBytes(String key) async {}
  Future<void> clearAll() async {}
}

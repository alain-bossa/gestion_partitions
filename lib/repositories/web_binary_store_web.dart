import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart' as web;

/// Stockage IndexedDB dédié aux octets binaires (PDF / images) sur Flutter Web.
class WebBinaryStore {
  static const _dbName = 'gestion_partitions_db';
  static const _storeName = 'score_binaries';
  static const _version = 1;

  web.IDBDatabase? _db;

  Future<web.IDBDatabase?> _openDb() async {
    if (_db != null) return _db;

    final completer = Completer<web.IDBDatabase?>();
    final request = web.window.indexedDB.open(_dbName, _version);

    request.onupgradeneeded = ((web.IDBVersionChangeEvent event) {
      final db = request.result as web.IDBDatabase;
      if (!db.objectStoreNames.contains(_storeName)) {
        db.createObjectStore(_storeName);
      }
    }).toJS;

    request.onsuccess = ((web.Event _) {
      _db = request.result as web.IDBDatabase;
      completer.complete(_db);
    }).toJS;

    request.onerror = ((web.Event _) {
      completer.complete(null);
    }).toJS;

    return completer.future;
  }

  Future<void> writeBytes(String key, Uint8List bytes) async {
    final db = await _openDb();
    if (db == null) return;

    final completer = Completer<void>();
    final tx = db.transaction(_storeName.toJS, 'readwrite');
    final store = tx.objectStore(_storeName);
    final req = store.put(bytes.toJS, key.toJS);

    req.onsuccess = ((web.Event _) {
      if (!completer.isCompleted) completer.complete();
    }).toJS;
    req.onerror = ((web.Event _) {
      if (!completer.isCompleted) completer.completeError('IndexedDB write failed');
    }).toJS;

    return completer.future;
  }

  Future<Uint8List?> readBytes(String key) async {
    final db = await _openDb();
    if (db == null) return null;

    final completer = Completer<Uint8List?>();
    final tx = db.transaction(_storeName.toJS, 'readonly');
    final store = tx.objectStore(_storeName);
    final req = store.get(key.toJS);

    req.onsuccess = ((web.Event _) {
      final raw = req.result;
      if (raw == null) {
        completer.complete(null);
        return;
      }
      if (raw.isA<JSUint8Array>()) {
        completer.complete((raw as JSUint8Array).toDart);
        return;
      }
      if (raw.isA<JSArrayBuffer>()) {
        completer.complete((raw as JSArrayBuffer).toDart.asUint8List());
        return;
      }
      completer.complete(null);
    }).toJS;

    req.onerror = ((web.Event _) {
      completer.complete(null);
    }).toJS;

    return completer.future;
  }

  Future<void> deleteBytes(String key) async {
    final db = await _openDb();
    if (db == null) return;

    final completer = Completer<void>();
    final tx = db.transaction(_storeName.toJS, 'readwrite');
    final store = tx.objectStore(_storeName);
    final req = store.delete(key.toJS);

    req.onsuccess = ((web.Event _) {
      if (!completer.isCompleted) completer.complete();
    }).toJS;
    req.onerror = ((web.Event _) {
      if (!completer.isCompleted) completer.complete();
    }).toJS;

    return completer.future;
  }

  Future<void> clearAll() async {
    final db = await _openDb();
    if (db == null) return;

    final completer = Completer<void>();
    final tx = db.transaction(_storeName.toJS, 'readwrite');
    final store = tx.objectStore(_storeName);
    final req = store.clear();

    req.onsuccess = ((web.Event _) {
      if (!completer.isCompleted) completer.complete();
    }).toJS;
    req.onerror = ((web.Event _) {
      if (!completer.isCompleted) completer.complete();
    }).toJS;

    return completer.future;
  }
}

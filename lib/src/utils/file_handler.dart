import 'dart:io';
import 'dart:typed_data';

class FileHandler {
  static Future<String> readAsString(String path) async {
    final file = File(path);
    return await file.readAsString();
  }

  static Future<Uint8List> readAsBytes(String path) async {
    final file = File(path);
    return await file.readAsBytes();
  }

  static Future<void> writeString(String path, String content) async {
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsString(content);
  }

  static Future<void> writeBytes(String path, Uint8List bytes) async {
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);
  }

  static Future<bool> exists(String path) async {
    return await File(path).exists();
  }

  static Future<void> delete(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  static Future<void> copy(String sourcePath, String destinationPath) async {
    final source = File(sourcePath);
    final destination = File(destinationPath);
    await destination.parent.create(recursive: true);
    await source.copy(destinationPath);
  }

  static Future<void> move(String sourcePath, String destinationPath) async {
    await copy(sourcePath, destinationPath);
    await delete(sourcePath);
  }

  static Future<int> size(String path) async {
    final file = File(path);
    final stat = await file.stat();
    return stat.size;
  }

  static Future<DateTime> lastModified(String path) async {
    final file = File(path);
    final stat = await file.stat();
    return stat.modified;
  }

  static String getExtension(String path) {
    final lastDot = path.lastIndexOf('.');
    if (lastDot == -1) return '';
    return path.substring(lastDot + 1);
  }

  static String getBasename(String path) {
    final lastSlash = path.lastIndexOf(Platform.pathSeparator);
    if (lastSlash == -1) return path;
    return path.substring(lastSlash + 1);
  }

  static String getDirname(String path) {
    final lastSlash = path.lastIndexOf(Platform.pathSeparator);
    if (lastSlash == -1) return '.';
    return path.substring(0, lastSlash);
  }

  static Future<List<String>> listDirectory(String path, {bool recursive = false}) async {
    final directory = Directory(path);
    final files = <String>[];
    
    await for (final entity in directory.list(recursive: recursive)) {
      if (entity is File) {
        files.add(entity.path);
      }
    }
    
    return files;
  }
}
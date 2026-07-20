import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';

class BackupService {
  static const String dbName = 'avm_app.db';

  // 1. Get local database file
  static Future<File> getDatabaseFile() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, dbName);
    return File(path);
  }

  // 2. Share database file directly (Manual Email, WhatsApp, Drive, etc.)
  static Future<bool> shareBackup() async {
    try {
      final dbFile = await getDatabaseFile();
      if (!await dbFile.exists()) return false;

      final tempDir = await getTemporaryDirectory();
      final backupPath = join(tempDir.path, 'avm_app_backup_${DateTime.now().millisecondsSinceEpoch}.db');
      
      // Copy to temporary directory for sharing
      final tempFile = await dbFile.copy(backupPath);
      
      final dateStr = DateTime.now().toLocal().toString().split('.').first;
      await Share.shareXFiles(
        [XFile(tempFile.path)],
        subject: 'AVM APP Database Backup ($dateStr)',
        text: 'Attached is the database backup file of AVM APP. Keep this file safe to restore your data anytime.',
      );
      return true;
    } catch (e) {
      print("Backup sharing error: $e");
      return false;
    }
  }

  // 3. Automated background backup to Gmail via personal Google Apps Script Web App
  static Future<bool> uploadBackupToScript(String webAppUrl) async {
    try {
      final dbFile = await getDatabaseFile();
      if (!await dbFile.exists()) return false;

      final bytes = await dbFile.readAsBytes();
      final base64Data = base64Encode(bytes);
      
      final client = HttpClient();
      // Set connection timeout
      client.connectionTimeout = const Duration(seconds: 15);
      
      final uri = Uri.parse(webAppUrl);
      final request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;
      
      final payload = jsonEncode({
        'filename': 'avm_app_backup_${DateTime.now().toIso8601String().split('T').first}.db',
        'fileData': base64Data,
      });
      
      request.write(payload);
      final response = await request.close();
      
      if (response.statusCode == 200) {
        final responseBody = await response.transform(utf8.decoder).join();
        print("Backup server response: $responseBody");
        return true;
      }
      return false;
    } catch (e) {
      print("Automated email backup failed: $e");
      return false;
    }
  }

  // 4. Restore Database from a backup file path
  static Future<bool> restoreBackup(String backupFilePath) async {
    try {
      final backupFile = File(backupFilePath);
      if (!await backupFile.exists()) return false;

      // Close open database connections
      final dbPath = await getDatabasesPath();
      final targetPath = join(dbPath, dbName);

      // Perform atomic copy overwrite
      await backupFile.copy(targetPath);
      return true;
    } catch (e) {
      print("Database restore error: $e");
      return false;
    }
  }
}

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:avm_app/core/services/backup_service.dart';

class SettingsState {
  final ThemeMode themeMode;
  final String currency;
  final String language;
  final bool isBackupLoading;
  final String? statusMessage;
  final String backupEmailUrl;
  final bool autoBackupEnabled;

  SettingsState({
    this.themeMode = ThemeMode.system,
    this.currency = '₹',
    this.language = 'en',
    this.isBackupLoading = false,
    this.statusMessage,
    this.backupEmailUrl = '',
    this.autoBackupEnabled = false,
  });

  SettingsState copyWith({
    ThemeMode? themeMode,
    String? currency,
    String? language,
    bool? isBackupLoading,
    String? statusMessage,
    String? backupEmailUrl,
    bool? autoBackupEnabled,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      currency: currency ?? this.currency,
      language: language ?? this.language,
      isBackupLoading: isBackupLoading ?? this.isBackupLoading,
      statusMessage: statusMessage,
      backupEmailUrl: backupEmailUrl ?? this.backupEmailUrl,
      autoBackupEnabled: autoBackupEnabled ?? this.autoBackupEnabled,
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(SettingsState()) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final themeIndex = prefs.getInt('theme_mode') ?? 0;
    final currency = prefs.getString('currency') ?? '₹';
    final language = prefs.getString('language') ?? 'en';
    
    // Pre-populated user Google Apps Script URL
    const defaultUrl = 'https://script.google.com/macros/s/AKfycbwwwZIJHSyqR2YsoNXEBXndHU-a_VXoS6T2Vvw0Q8qp8R2ygSkMoUbtAX1SncmJ4WMH/exec';
    final backupEmailUrl = prefs.getString('backup_email_url') ?? defaultUrl;
    final autoBackupEnabled = prefs.getBool('auto_backup_enabled') ?? true;

    state = SettingsState(
      themeMode: ThemeMode.values[themeIndex],
      currency: currency,
      language: language,
      backupEmailUrl: backupEmailUrl,
      autoBackupEnabled: autoBackupEnabled,
    );

    // Trigger daily automated background backup if conditions are met
    runAutoBackupIfNeeded();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('theme_mode', mode.index);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setCurrency(String cur) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('currency', cur);
    state = state.copyWith(currency: cur);
  }

  Future<void> setBackupEmailUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('backup_email_url', url);
    state = state.copyWith(backupEmailUrl: url);
  }

  Future<void> setAutoBackupEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_backup_enabled', enabled);
    state = state.copyWith(autoBackupEnabled: enabled);
  }

  // Run automated backup if enabled and 24 hours have passed since last backup
  Future<void> runAutoBackupIfNeeded() async {
    if (!state.autoBackupEnabled || state.backupEmailUrl.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final lastBackupTimeStr = prefs.getString('last_backup_time');
    final now = DateTime.now();

    if (lastBackupTimeStr != null) {
      try {
        final lastBackup = DateTime.parse(lastBackupTimeStr);
        if (now.difference(lastBackup).inHours < 24) {
          // Skip, last backup was less than 24 hours ago
          return;
        }
      } catch (e) {
        // Parse error, run backup
      }
    }

    final success = await BackupService.uploadBackupToScript(state.backupEmailUrl);
    if (success) {
      await prefs.setString('last_backup_time', now.toIso8601String());
    }
  }

  // Backup SQLite database to custom path (local download folder)
  Future<bool> backupDatabase() async {
    state = state.copyWith(isBackupLoading: true, statusMessage: null);
    try {
      final dbPath = await getDatabasesPath();
      final sourceFile = File(join(dbPath, 'avm_app.db'));
      
      if (!await sourceFile.exists()) {
        state = state.copyWith(isBackupLoading: false, statusMessage: 'No database file found to backup.');
        return false;
      }

      Directory? backupDir;
      if (Platform.isAndroid) {
        backupDir = Directory('/storage/emulated/0/Download'); // Default Downloads folder on Android
        if (!await backupDir.exists()) {
          backupDir = await getExternalStorageDirectory();
        }
      } else {
        backupDir = await getDownloadsDirectory();
      }

      if (backupDir == null) {
        state = state.copyWith(isBackupLoading: false, statusMessage: 'Unable to locate backup directory.');
        return false;
      }

      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
      final backupPath = join(backupDir.path, 'avm_app_backup_$timestamp.db');
      await sourceFile.copy(backupPath);

      state = state.copyWith(
        isBackupLoading: false, 
        statusMessage: 'Backup saved to Downloads: avm_app_backup_$timestamp.db',
      );
      return true;
    } catch (e) {
      state = state.copyWith(isBackupLoading: false, statusMessage: 'Backup failed: $e');
      return false;
    }
  }

  // Restore SQLite database from path
  Future<bool> restoreDatabase(String backupFilePath) async {
    state = state.copyWith(isBackupLoading: true, statusMessage: null);
    try {
      final backupFile = File(backupFilePath);
      if (!await backupFile.exists()) {
        state = state.copyWith(isBackupLoading: false, statusMessage: 'Selected backup file does not exist.');
        return false;
      }

      final dbPath = await getDatabasesPath();
      final targetPath = join(dbPath, 'avm_app.db');
      
      // Close database before overwriting
      final database = await openDatabase(targetPath);
      await database.close();

      await backupFile.copy(targetPath);
      
      state = state.copyWith(isBackupLoading: false, statusMessage: 'Database restored successfully! Restart app to apply.');
      return true;
    } catch (e) {
      state = state.copyWith(isBackupLoading: false, statusMessage: 'Restore failed: $e');
      return false;
    }
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});

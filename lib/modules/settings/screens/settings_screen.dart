import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:avm_app/modules/settings/providers/settings_provider.dart';
import 'package:avm_app/modules/auth/providers/auth_provider.dart';
import 'package:avm_app/core/services/bluetooth_service.dart';
import 'package:avm_app/core/services/backup_service.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _printerService = BluetoothPrinterService.instance;
  List<ScanResult> _scanResults = [];
  bool _isBluetoothScanning = false;
  bool _isTestingScriptBackup = false;

  void _startBluetoothScan() async {
    setState(() {
      _isBluetoothScanning = true;
      _scanResults = [];
    });
    
    await _printerService.startScan();
    
    _printerService.scanResults.listen((results) {
      if (mounted) {
        setState(() {
          _scanResults = results.where((r) => r.device.platformName.isNotEmpty).toList();
        });
      }
    });

    await Future.delayed(const Duration(seconds: 4));
    if (mounted) {
      setState(() {
        _isBluetoothScanning = false;
      });
    }
  }

  void _connectPrinter(BluetoothDevice device) async {
    final success = await _printerService.connectToDevice(device);
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(success ? 'Connected to ${device.platformName}!' : 'Connection failed.')),
    );
    setState(() {}); // refresh UI
  }

  void _disconnectPrinter() async {
    await _printerService.disconnect();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Printer disconnected.')));
    setState(() {});
  }

  void _exportBackup() async {
    final success = await ref.read(settingsProvider.notifier).backupDatabase();
    final message = ref.read(settingsProvider).statusMessage;
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message ?? (success ? 'Backup saved successfully!' : 'Backup failed.'))),
    );
  }

  void _importBackup() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
    );

    if (result != null && result.files.single.path != null) {
      // Confirm before restoring
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirm Database Restore'),
          content: const Text('WARNING: Restoring database will overwrite all your current data! This action cannot be undone. Do you want to proceed?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Overwrite Data'),
            ),
          ],
        ),
      );

      if (confirm == true) {
        final success = await ref.read(settingsProvider.notifier).restoreDatabase(result.files.single.path!);
        final message = ref.read(settingsProvider).statusMessage;
        if (!mounted) return;
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message ?? (success ? 'Database restored! Please restart the app.' : 'Restore failed.'))),
        );
      }
    }
  }

  void _shareBackupEmail() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Preparing database backup file...')),
    );
    final success = await BackupService.shareBackup();
    if (!mounted) return;
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to share backup.')),
      );
    }
  }

  void _testScriptBackup(String url) async {
    if (url.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid Google Script Web App URL first.')),
      );
      return;
    }

    setState(() {
      _isTestingScriptBackup = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sending backup file to Gmail via script...')),
    );

    final success = await BackupService.uploadBackupToScript(url.trim());

    if (mounted) {
      setState(() {
        _isTestingScriptBackup = false;
      });

      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(success ? 'Backup Successful' : 'Backup Failed'),
          content: Text(success
              ? 'Database backup was successfully sent and emailed to your Gmail account! Check your inbox/spam folder.'
              : 'Failed to upload backup. Please verify your Google Apps Script URL is deployed correctly and has permissions set to "Anyone".'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
          ],
        ),
      );
    }
  }

  void _showScriptSetupInstructions() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Setup Daily Auto Backup to Gmail'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'You can configure AVM APP to automatically email your database backup to your Gmail account every 24 hours for free using Google Apps Script. Follow these simple steps:',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 12),
              _buildStepRow('1', 'Open script.google.com in a web browser and sign in with your Google account.'),
              _buildStepRow('2', 'Click "New Project" to open the code editor.'),
              _buildStepRow('3', 'Delete all existing default code and paste the script below:'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                color: Colors.grey.shade200,
                child: SelectableText(
                  'function doPost(e) {\n'
                  '  var data = JSON.parse(e.postData.contents);\n'
                  '  var attachment = Utilities.newBlob(Utilities.base64Decode(data.fileData), "application/octet-stream", data.filename);\n'
                  '  MailApp.sendEmail({\n'
                  '    to: Session.getActiveUser().getEmail(),\n'
                  '    subject: "AVM APP - Auto Database Backup",\n'
                  '    body: "Attached is the scheduled offline database backup for your AVM APP.",\n'
                  '    attachments: [attachment]\n'
                  '  });\n'
                  '  return ContentService.createTextOutput(JSON.stringify({status: "success"})).setMimeType(ContentService.MimeType.JSON);\n'
                  '}',
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 10, color: Colors.black87),
                ),
              ),
              const SizedBox(height: 8),
              _buildStepRow('4', 'Click "Deploy" (top right) -> "New Deployment".'),
              _buildStepRow('5', 'Click the gear icon next to Select type, select "Web App".'),
              _buildStepRow('6', 'Set "Execute as" to "Me" and "Who has access" to "Anyone" (essential so the app can submit backups). Click "Deploy".'),
              _buildStepRow('7', 'Authorize access permissions if prompted, then copy the generated Web App URL and paste it in settings.'),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _buildStepRow(String stepNumber, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 8,
            backgroundColor: Colors.blueGrey,
            child: Text(stepNumber, style: const TextStyle(fontSize: 8, color: Colors.white)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 11))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('SETTINGS'),
      ),
      body: ListView(
        children: [
          // Theme Settings
          _buildSectionTitle('Theme & Style'),
          ListTile(
            title: const Text('App Theme'),
            subtitle: Text('Current: ${settings.themeMode.toString().split('.').last.toUpperCase()}'),
            leading: const Icon(Icons.palette),
            trailing: DropdownButton<ThemeMode>(
              value: settings.themeMode,
              onChanged: (ThemeMode? mode) {
                if (mode != null) {
                  ref.read(settingsProvider.notifier).setThemeMode(mode);
                }
              },
              items: const [
                DropdownMenuItem(value: ThemeMode.system, child: Text('System Default')),
                DropdownMenuItem(value: ThemeMode.light, child: Text('Light Mode')),
                DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark Mode')),
              ],
            ),
          ),
          
          // Currency Settings
          ListTile(
            title: const Text('Currency symbol'),
            subtitle: Text('Current symbol: ${settings.currency}'),
            leading: const Icon(Icons.currency_rupee),
            trailing: DropdownButton<String>(
              value: settings.currency,
              onChanged: (String? symbol) {
                if (symbol != null) {
                  ref.read(settingsProvider.notifier).setCurrency(symbol);
                }
              },
              items: const [
                DropdownMenuItem(value: '₹', child: Text('INR (₹)')),
                DropdownMenuItem(value: '\$', child: Text('USD (\$)')),
                DropdownMenuItem(value: '€', child: Text('EUR (€)')),
                DropdownMenuItem(value: '£', child: Text('GBP (£)')),
              ],
            ),
          ),
          
          const Divider(),
          
          // Security Settings
          _buildSectionTitle('Security & Lock'),
          SwitchListTile(
            title: const Text('Enable Biometric Authentication'),
            subtitle: const Text('Fingerprint / Face unlock for AVM APP'),
            value: authState.isBiometricEnabled,
            secondary: const Icon(Icons.fingerprint),
            onChanged: (val) {
              ref.read(authProvider.notifier).setBiometricsEnabled(val);
            },
          ),
          
          ListTile(
            title: const Text('Change Access PIN'),
            subtitle: const Text('Reset your 4-digit security PIN lock'),
            leading: const Icon(Icons.lock),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              _showChangePinDialog();
            },
          ),

          if (authState.hasPin)
            ListTile(
              title: const Text('Disable App PIN', style: TextStyle(color: Colors.red)),
              subtitle: const Text('Remove PIN lock — app will open without a password'),
              leading: const Icon(Icons.lock_open, color: Colors.red),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Disable PIN Lock'),
                    content: const Text('Are you sure you want to remove the PIN? The app will open without any password protection.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Disable PIN'),
                      ),
                    ],
                  ),
                );
                if (confirm == true && mounted) {
                  await ref.read(authProvider.notifier).removePin();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('PIN lock disabled. App will open without PIN.')),
                  );
                }
              },
            ),

          const Divider(),

          // Backup and Restore
          _buildSectionTitle('Database Backup & Restore'),
          
          ListTile(
            title: const Text('Email Backup (Manual Share)'),
            subtitle: const Text('Send database file directly to Gmail or Drive'),
            leading: const Icon(Icons.mail_outline),
            trailing: const Icon(Icons.send),
            onTap: _shareBackupEmail,
          ),
          
          SwitchListTile(
            title: const Text('Daily Auto Backup to Gmail'),
            subtitle: const Text('Uploads database to Gmail via script every 24h'),
            value: settings.autoBackupEnabled,
            secondary: const Icon(Icons.autorenew),
            onChanged: (val) {
              ref.read(settingsProvider.notifier).setAutoBackupEnabled(val);
            },
          ),

          if (settings.autoBackupEnabled) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: TextFormField(
                initialValue: settings.backupEmailUrl,
                decoration: const InputDecoration(
                  labelText: 'Google Apps Script URL',
                  hintText: 'https://script.google.com/macros/s/.../exec',
                  prefixIcon: Icon(Icons.link),
                ),
                onChanged: (val) {
                  ref.read(settingsProvider.notifier).setBackupEmailUrl(val.trim());
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _showScriptSetupInstructions,
                      icon: const Icon(Icons.help_outline, size: 16),
                      label: const Text('Setup Instructions', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isTestingScriptBackup
                          ? null
                          : () => _testScriptBackup(settings.backupEmailUrl),
                      icon: _isTestingScriptBackup
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.bug_report, size: 16),
                      label: const Text('Test Backup Now', style: TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          ListTile(
            title: const Text('Export Backup (Downloads Folder)'),
            subtitle: const Text('Save copy of SQL database to local storage downloads'),
            leading: const Icon(Icons.backup),
            trailing: settings.isBackupLoading ? const CircularProgressIndicator() : const Icon(Icons.download),
            onTap: _exportBackup,
          ),
          ListTile(
            title: const Text('Restore Database from Backup'),
            subtitle: const Text('Restore SQL database from local file picker'),
            leading: const Icon(Icons.settings_backup_restore),
            trailing: const Icon(Icons.upload_file),
            onTap: _importBackup,
          ),

          const Divider(),

          // Bluetooth Printer
          _buildSectionTitle('Thermal Printer Management (BLE)'),
          ListTile(
            title: const Text('Scan & Pair Printer'),
            subtitle: Text(_printerService.connectedDevice == null
                ? 'Discover 58mm / 80mm ESC/POS hardware'
                : 'Connected to: ${_printerService.connectedDevice!.platformName}'),
            leading: const Icon(Icons.print),
            trailing: _isBluetoothScanning
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                : IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _startBluetoothScan,
                  ),
          ),
          
          if (_printerService.connectedDevice != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: _disconnectPrinter,
                child: const Text('Disconnect Thermal Printer'),
              ),
            ),

          // Print Results list
          if (_scanResults.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text('Available Devices:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _scanResults.length,
              itemBuilder: (context, index) {
                final result = _scanResults[index];
                return ListTile(
                  title: Text(result.device.platformName),
                  subtitle: Text(result.device.remoteId.toString()),
                  trailing: const Icon(Icons.bluetooth_connected),
                  onTap: () => _connectPrinter(result.device),
                );
              },
            ),
          ],
          
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blueGrey),
      ),
    );
  }

  void _showChangePinDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change Security PIN'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 4,
          decoration: const InputDecoration(labelText: 'Enter new 4-digit PIN'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (controller.text.length == 4) {
                ref.read(authProvider.notifier).setPin(controller.text);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN changed successfully!')));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

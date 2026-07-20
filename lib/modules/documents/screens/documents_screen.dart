import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:avm_app/modules/documents/models/app_document.dart';
import 'package:avm_app/modules/documents/providers/document_provider.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();

  String _searchQuery = '';
  String _selectedDocType = 'Aadhaar';
  String? _filePath;

  final List<String> _docTypes = [
    'Aadhaar', 'PAN', 'Passport', 'Driving Licence', 'RC', 
    'Insurance', 'Rental Agreement', 'Salary Slip', 'Bill', 'Invoice', 'Other'
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _pickDocument() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        _filePath = result.files.single.path;
        if (_nameController.text.isEmpty) {
          // Auto-fill name with filename without extension
          _nameController.text = result.files.single.name.split('.').first;
        }
      });
    }
  }

  void _showAddDocumentSheet() {
    _nameController.clear();
    _notesController.clear();
    _selectedDocType = 'Aadhaar';
    _filePath = null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 16,
                right: 16,
                top: 16,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Upload Document', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                      ],
                    ),
                    const Divider(),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: 'Document Title *'),
                      validator: (val) => val == null || val.trim().isEmpty ? 'Title is required' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _selectedDocType,
                      decoration: const InputDecoration(labelText: 'Document Category'),
                      items: _docTypes.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                      onChanged: (val) => setModalState(() => _selectedDocType = val ?? 'Other'),
                    ),
                    const SizedBox(height: 12),
                    
                    // Pick File Button
                    ListTile(
                      title: Text(_filePath == null ? 'Select PDF or Image' : 'File Selected!'),
                      subtitle: _filePath != null ? Text(_filePath!.split('\\').last, style: const TextStyle(fontSize: 10)) : null,
                      leading: const Icon(Icons.attach_file),
                      trailing: const Icon(Icons.folder_open),
                      tileColor: Colors.grey.shade100,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      onTap: () async {
                        final result = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
                        );
                        if (result != null && result.files.single.path != null) {
                          setModalState(() {
                            _filePath = result.files.single.path;
                            if (_nameController.text.isEmpty) {
                              _nameController.text = result.files.single.name.split('.').first;
                            }
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesController,
                      decoration: const InputDecoration(labelText: 'Optional Notes / Details'),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => _saveDocument(context),
                      child: const Text('Save to Vault'),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _saveDocument(BuildContext modalContext) {
    if (!_formKey.currentState!.validate()) return;
    if (_filePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please attach a document file.')));
      return;
    }

    final doc = AppDocument(
      name: _nameController.text.trim(),
      type: _selectedDocType,
      filePath: _filePath!,
      uploadDate: DateTime.now(),
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
    );

    ref.read(documentProvider.notifier).addDocument(doc);
    Navigator.pop(modalContext);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Document encrypted & stored.')));
  }

  void _openDocument(AppDocument doc) async {
    try {
      await OpenFilex.open(doc.filePath);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open file: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final docState = ref.watch(documentProvider);
    final theme = Theme.of(context);

    // Apply search filter locally
    final filteredDocs = docState.documents.where((doc) {
      final query = _searchQuery.toLowerCase();
      final nameMatch = doc.name.toLowerCase().contains(query);
      final typeMatch = doc.type.toLowerCase().contains(query);
      final notesMatch = (doc.notes ?? '').toLowerCase().contains(query);
      return nameMatch || typeMatch || notesMatch;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('SECURE DOCUMENT VAULT'),
      ),
      body: Column(
        children: [
          // Search Input
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Search Document Vault',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
            ),
          ),
          
          // Vault Listing
          Expanded(
            child: docState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredDocs.isEmpty
                    ? const Center(child: Text('Vault is empty. Upload items.'))
                    : ListView.builder(
                        itemCount: filteredDocs.length,
                        itemBuilder: (context, index) {
                          final doc = filteredDocs[index];
                          final filename = doc.filePath.split('\\').last;
                          
                          return Dismissible(
                            key: Key(doc.id.toString()),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Colors.red,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            onDismissed: (_) {
                              if (doc.id != null) {
                                ref.read(documentProvider.notifier).deleteDocument(doc.id!);
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Document deleted')));
                              }
                            },
                            child: Card(
                              child: ListTile(
                                leading: Icon(
                                  filename.endsWith('.pdf') ? Icons.picture_as_pdf : Icons.image,
                                  color: filename.endsWith('.pdf') ? Colors.red : Colors.teal,
                                  size: 32,
                                ),
                                title: Text(doc.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text('Category: ${doc.type}\nFile: $filename'),
                                trailing: const Icon(Icons.open_in_new, size: 20),
                                onTap: () => _openDocument(doc),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddDocumentSheet,
        child: const Icon(Icons.upload_file),
      ),
    );
  }
}

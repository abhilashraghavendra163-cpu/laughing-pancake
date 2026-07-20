import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/core/database/db_helper.dart';
import 'package:avm_app/modules/documents/models/app_document.dart';

class DocumentState {
  final List<AppDocument> documents;
  final bool isLoading;

  DocumentState({
    this.documents = const [],
    this.isLoading = false,
  });

  DocumentState copyWith({
    List<AppDocument>? documents,
    bool? isLoading,
  }) {
    return DocumentState(
      documents: documents ?? this.documents,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class DocumentNotifier extends StateNotifier<DocumentState> {
  final _dbHelper = DatabaseHelper.instance;

  DocumentNotifier() : super(DocumentState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'documents',
      orderBy: 'upload_date DESC',
    );
    final documents = maps.map((m) => AppDocument.fromMap(m)).toList();

    state = DocumentState(
      documents: documents,
      isLoading: false,
    );
  }

  Future<void> addDocument(AppDocument document) async {
    final db = await _dbHelper.database;
    await db.insert('documents', document.toMap());
    await refresh();
  }

  Future<void> deleteDocument(int id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'documents',
      where: 'id = ?',
      whereArgs: [id],
    );
    await refresh();
  }

  Future<List<AppDocument>> searchDocuments(String query) async {
    if (query.isEmpty) return state.documents;
    
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'documents',
      where: 'name LIKE ? OR type LIKE ? OR notes LIKE ?',
      whereArgs: ['%$query%', '%$query%', '%$query%'],
      orderBy: 'upload_date DESC',
    );
    
    return maps.map((m) => AppDocument.fromMap(m)).toList();
  }
}

final documentProvider = StateNotifierProvider<DocumentNotifier, DocumentState>((ref) {
  return DocumentNotifier();
});

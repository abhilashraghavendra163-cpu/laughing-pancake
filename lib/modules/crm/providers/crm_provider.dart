import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/core/database/db_helper.dart';
import 'package:avm_app/modules/crm/models/client.dart';

class CrmState {
  final List<Client> clients;
  final bool isLoading;

  CrmState({
    this.clients = const [],
    this.isLoading = false,
  });

  CrmState copyWith({
    List<Client>? clients,
    bool? isLoading,
  }) {
    return CrmState(
      clients: clients ?? this.clients,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class CrmNotifier extends StateNotifier<CrmState> {
  final _dbHelper = DatabaseHelper.instance;

  CrmNotifier() : super(CrmState()) {
    refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    final db = await _dbHelper.database;

    final List<Map<String, dynamic>> maps = await db.query(
      'crm_clients',
      orderBy: 'name ASC',
    );
    final clients = maps.map((m) => Client.fromMap(m)).toList();

    state = CrmState(
      clients: clients,
      isLoading: false,
    );
  }

  Future<void> addClient(Client client) async {
    final db = await _dbHelper.database;
    await db.insert('crm_clients', client.toMap());
    await refresh();
  }

  Future<void> updateClient(Client client) async {
    if (client.id == null) return;
    final db = await _dbHelper.database;
    await db.update(
      'crm_clients',
      client.toMap(),
      where: 'id = ?',
      whereArgs: [client.id],
    );
    await refresh();
  }

  Future<void> deleteClient(int id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'crm_clients',
      where: 'id = ?',
      whereArgs: [id],
    );
    await refresh();
  }
}

final crmProvider = StateNotifierProvider<CrmNotifier, CrmState>((ref) {
  return CrmNotifier();
});

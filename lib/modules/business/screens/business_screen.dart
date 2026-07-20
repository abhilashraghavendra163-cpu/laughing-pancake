import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/core/widgets/custom_card.dart';
import 'package:avm_app/modules/business/models/business_account.dart';
import 'package:avm_app/modules/business/providers/business_provider.dart';
import 'package:avm_app/modules/business/screens/journal_entry_screen.dart';
import 'package:avm_app/modules/business/screens/reports_screen.dart';
import 'package:avm_app/modules/settings/providers/settings_provider.dart';

class BusinessScreen extends ConsumerWidget {
  const BusinessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businessState = ref.watch(businessProvider);
    final settings = ref.watch(settingsProvider);
    
    final theme = Theme.of(context);
    final cur = settings.currency;

    // Group accounts by type
    final Map<String, List<BusinessAccount>> groupedAccounts = {};
    for (var acc in businessState.accounts) {
      groupedAccounts.putIfAbsent(acc.type, () => []).add(acc);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('BUSINESS ACCOUNTING'),
        actions: [
          IconButton(
            icon: const Icon(Icons.analytics_outlined),
            tooltip: 'Financial Reports',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ReportsScreen()),
              );
            },
          ),
        ],
      ),
      body: businessState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Top Action Buttons
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const JournalEntryScreen()),
                            );
                          },
                          icon: const Icon(Icons.add_card),
                          label: const Text('Post Voucher / JV'),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                
                // Chart of Accounts List
                Expanded(
                  child: ListView(
                    children: groupedAccounts.entries.map((entry) {
                      return _buildAccountGroup(context, ref, entry.key, entry.value, cur, theme);
                    }).toList(),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildAccountGroup(
    BuildContext context,
    WidgetRef ref,
    String groupName,
    List<BusinessAccount> accounts,
    String cur,
    ThemeData theme,
  ) {
    // Map group names to beautiful icons and colors
    IconData icon;
    Color color;
    switch (groupName) {
      case 'Asset':
        icon = Icons.account_balance;
        color = Colors.blue;
        break;
      case 'Liability':
        icon = Icons.credit_score;
        color = Colors.red;
        break;
      case 'Equity':
        icon = Icons.pie_chart;
        color = Colors.purple;
        break;
      case 'Revenue':
        icon = Icons.trending_up;
        color = Colors.green;
        break;
      case 'Expense':
        icon = Icons.trending_down;
        color = Colors.orange;
        break;
      default:
        icon = Icons.folder;
        color = Colors.grey;
    }

    return ExpansionTile(
      leading: Icon(icon, color: color),
      title: Text(
        '${groupName.toUpperCase()} ACCOUNTS',
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1),
      ),
      initiallyExpanded: true,
      children: accounts.map((acc) {
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: ListTile(
            title: Text(acc.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Code: ${acc.code} ${acc.description != null ? "• ${acc.description}" : ""}'),
            trailing: Text(
              '$cur ${acc.balance.toStringAsFixed(2)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: acc.balance >= 0 ? Colors.green.shade800 : Colors.red.shade800,
              ),
            ),
            onTap: () => _showLedgerStatement(context, ref, acc, cur),
          ),
        );
      }).toList(),
    );
  }

  void _showLedgerStatement(BuildContext context, WidgetRef ref, BusinessAccount account, String cur) async {
    final ledgerEntries = await ref.read(businessProvider.notifier).getLedgerReport(account.id!);

    if (!context.mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.name.toUpperCase(),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text('General Ledger Statement • Code: ${account.code}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 8),
              
              // Ledger details table headers
              const Row(
                children: [
                  Expanded(flex: 2, child: Text('Date', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                  Expanded(flex: 3, child: Text('Voucher / Notes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                  Expanded(flex: 2, child: Text('Debit', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.right)),
                  Expanded(flex: 2, child: Text('Credit', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.right)),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),
              
              // Transactions list
              Expanded(
                child: ledgerEntries.isEmpty
                    ? const Center(child: Text('No transactions posted in this account ledger.', style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        itemCount: ledgerEntries.length,
                        itemBuilder: (context, index) {
                          final entry = ledgerEntries[index];
                          final dateStr = (entry['date'] as String).split('T').first;
                          final type = entry['voucher_type'] as String;
                          final number = entry['voucher_number'] as String;
                          final desc = entry['description'] as String? ?? '';
                          final debit = (entry['debit'] as num).toDouble();
                          final credit = (entry['credit'] as num).toDouble();

                          return Container(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: Colors.black12, width: 0.5)),
                            ),
                            child: Row(
                              children: [
                                Expanded(flex: 2, child: Text(dateStr, style: const TextStyle(fontSize: 12))),
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('$type #$number', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                      if (desc.isNotEmpty) Text(desc, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    debit > 0 ? '$cur${debit.toStringAsFixed(0)}' : '-',
                                    style: const TextStyle(fontSize: 12, color: Colors.green),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    credit > 0 ? '$cur${credit.toStringAsFixed(0)}' : '-',
                                    style: const TextStyle(fontSize: 12, color: Colors.red),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const Divider(),
              // Footer balance
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('CLOSING BALANCE:', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    '$cur ${account.balance.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: account.balance >= 0 ? Colors.green.shade800 : Colors.red.shade800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

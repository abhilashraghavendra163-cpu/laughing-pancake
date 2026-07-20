import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import 'package:avm_app/modules/crm/models/client.dart';
import 'package:avm_app/modules/crm/providers/crm_provider.dart';
import 'package:avm_app/modules/crm/screens/add_client_screen.dart';

class CrmScreen extends ConsumerStatefulWidget {
  const CrmScreen({super.key});

  @override
  ConsumerState<CrmScreen> createState() => _CrmScreenState();
}

class _CrmScreenState extends ConsumerState<CrmScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final crmState = ref.watch(crmProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final filteredClients = crmState.clients.where((client) {
      final query = _searchQuery.toLowerCase();
      final nameMatch = client.name.toLowerCase().contains(query);
      final serviceMatch = (client.serviceTaken ?? '').toLowerCase().contains(query);
      final phoneMatch = (client.phone ?? '').toLowerCase().contains(query);
      return nameMatch || serviceMatch || phoneMatch;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('CLIENT CRM'),
        actions: [
          // Export All Clients as text report
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share All Clients Report',
            onPressed: filteredClients.isEmpty
                ? null
                : () => _shareAllClientsText(filteredClients),
          ),
          IconButton(
            icon: const Icon(Icons.person_add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AddClientScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              decoration: InputDecoration(
                labelText: 'Search Clients',
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
              ),
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
            ),
          ),
          
          // Clients list
          Expanded(
            child: crmState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredClients.isEmpty
                    ? Center(
                        child: Text(
                          'No clients found.',
                          style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                        ),
                      )
                    : ListView.builder(
                        itemCount: filteredClients.length,
                        itemBuilder: (context, index) {
                          final client = filteredClients[index];
                          return _buildClientCard(client, theme, isDark);
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddClientScreen()),
          );
        },
        child: const Icon(Icons.person_add),
      ),
    );
  }

  String _buildClientReportText(Client client) {
    final followUpStr = client.followUpDate != null
        ? DateFormat('dd-MM-yyyy').format(client.followUpDate!)
        : 'Not Set';

    final buf = StringBuffer();
    buf.writeln('====================================');
    buf.writeln('  AVM APP — CLIENT PROFILE REPORT');
    buf.writeln('====================================');
    buf.writeln('Name         : ${client.name}');
    buf.writeln('Phone        : ${client.phone ?? "N/A"}');
    buf.writeln('Email        : ${client.email ?? "N/A"}');
    buf.writeln('Address      : ${client.address ?? "N/A"}');
    buf.writeln('------------------------------------');
    buf.writeln('SERVICE & INVESTMENTS');
    buf.writeln('Service Taken : ${client.serviceTaken ?? "None"}');
    buf.writeln('SIP/MF        : ${client.sipDetails ?? "None"}');
    buf.writeln('Insurance     : ${client.insuranceDetails ?? "None"}');
    buf.writeln('FD Details    : ${client.fdDetails ?? "None"}');
    buf.writeln('------------------------------------');
    buf.writeln('MEETINGS & FOLLOW UP');
    buf.writeln('Meeting Notes : ${client.meetingNotes ?? "None"}');
    buf.writeln('Follow-up On  : $followUpStr');
    if (client.customNotes != null && client.customNotes!.isNotEmpty) {
      buf.writeln('------------------------------------');
      buf.writeln('ADDITIONAL NOTES');
      buf.writeln(client.customNotes!);
    }
    buf.writeln('====================================');
    return buf.toString();
  }

  void _shareClientText(Client client) {
    Share.share(_buildClientReportText(client), subject: 'Client Report: ${client.name}');
  }

  void _shareAllClientsText(List<Client> clients) {
    final buf = StringBuffer();
    buf.writeln('====================================');
    buf.writeln(' AVM APP — ALL CLIENTS REPORT');
    buf.writeln(' Generated: ${DateFormat('dd-MM-yyyy HH:mm').format(DateTime.now())}');
    buf.writeln('====================================\n');
    for (var c in clients) {
      buf.writeln(_buildClientReportText(c));
      buf.writeln();
    }
    Share.share(buf.toString(), subject: 'All Clients Report — AVM APP');
  }

  void _shareClientWhatsApp(Client client) async {
    final text = _buildClientReportText(client);
    final phone = client.phone;
    if (phone != null && phone.trim().isNotEmpty) {
      var cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
      if (cleanPhone.length == 10) cleanPhone = '91$cleanPhone';
      final url = 'whatsapp://send?phone=$cleanPhone&text=${Uri.encodeComponent(text)}';
      try {
        const platform = MethodChannel('com.avmapp/upi');
        await platform.invokeMethod('launchUrl', {'uri': url});
        return;
      } catch (_) {}
    }
    Share.share(text);
  }

  Widget _buildClientCard(Client client, ThemeData theme, bool isDark) {
    final followUpStr = client.followUpDate != null
        ? DateFormat('dd-MM-yyyy').format(client.followUpDate!)
        : 'None';

    final labelColor = isDark ? Colors.cyan.shade200 : Colors.blueGrey.shade700;
    final valueColor = isDark ? Colors.white : Colors.black87;

    return Card(
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary.withOpacity(0.15),
          child: Text(
            client.name.substring(0, 1).toUpperCase(),
            style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          client.name,
          style: TextStyle(fontWeight: FontWeight.bold, color: valueColor),
        ),
        subtitle: Text(
          'Service: ${client.serviceTaken ?? "N/A"} • Follow-up: $followUpStr',
          style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.black54),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoLine('Phone', client.phone ?? 'N/A', Icons.phone, labelColor, valueColor),
                _buildInfoLine('Email', client.email ?? 'N/A', Icons.email, labelColor, valueColor),
                _buildInfoLine('Address', client.address ?? 'N/A', Icons.location_on, labelColor, valueColor),
                const Divider(),
                _buildInfoLine('SIP Holdings', client.sipDetails ?? 'None', Icons.trending_up, labelColor, valueColor),
                _buildInfoLine('Insurance Policies', client.insuranceDetails ?? 'None', Icons.shield, labelColor, valueColor),
                _buildInfoLine('FD Details', client.fdDetails ?? 'None', Icons.savings, labelColor, valueColor),
                const Divider(),
                _buildInfoLine('Meeting Notes', client.meetingNotes ?? 'None', Icons.edit_note, labelColor, valueColor),
                if (client.customNotes != null && client.customNotes!.isNotEmpty) ...[
                  const Divider(),
                  _buildInfoLine('Custom Notes', client.customNotes!, Icons.notes, labelColor, valueColor),
                ],
                const SizedBox(height: 16),

                // Action buttons row 1
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _shareClientText(client),
                        icon: const Icon(Icons.description_outlined, size: 16),
                        label: const Text('Text Report', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _shareClientWhatsApp(client),
                        icon: const Icon(Icons.chat_outlined, size: 16),
                        label: const Text('WhatsApp', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Action buttons row 2
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => AddClientScreen(client: client),
                          ),
                        );
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Edit Profile'),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: () => _confirmDelete(client.id!),
                      icon: const Icon(Icons.delete, color: Colors.red),
                      label: const Text('Delete', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoLine(String label, String value, IconData icon, Color labelColor, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: labelColor),
          const SizedBox(width: 8),
          Text('$label: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: labelColor)),
          Expanded(child: Text(value, style: TextStyle(fontSize: 12, color: valueColor))),
        ],
      ),
    );
  }

  void _confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Client'),
        content: const Text('Are you sure you want to delete this client profile?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              ref.read(crmProvider.notifier).deleteClient(id);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

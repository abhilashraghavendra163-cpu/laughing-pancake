import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/core/widgets/custom_card.dart';
import 'package:avm_app/modules/rental/models/rental_room.dart';
import 'package:avm_app/modules/rental/providers/rental_provider.dart';
import 'package:avm_app/modules/rental/screens/room_detail_screen.dart';
import 'package:avm_app/modules/settings/providers/settings_provider.dart';

class RentalScreen extends ConsumerWidget {
  const RentalScreen({super.key});

  void _showAddRoomDialog(BuildContext context, WidgetRef ref) {
    final formKey = GlobalKey<FormState>();
    final roomNumController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add New Room'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: roomNumController,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Room Number',
              hintText: 'Enter room number (e.g. 101)',
              prefixIcon: Icon(Icons.meeting_room),
            ),
            validator: (val) {
              if (val == null || val.isEmpty) {
                return 'Enter a room number';
              }
              final num = int.tryParse(val);
              if (num == null || num <= 0) {
                return 'Enter a valid positive number';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final roomNum = int.parse(roomNumController.text.trim());
              final success = await ref.read(rentalProvider.notifier).addRoom(roomNum);
              if (!context.mounted) return;
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Room $roomNum added!')),
                );
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Room $roomNum already exists!')),
                );
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rentalState = ref.watch(rentalProvider);
    final settings = ref.watch(settingsProvider);
    
    final theme = Theme.of(context);
    final cur = settings.currency;

    return Scaffold(
      appBar: AppBar(
        title: const Text('RENTAL MANAGEMENT'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(rentalProvider.notifier).refresh();
            },
          ),
        ],
      ),
      body: rentalState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : rentalState.rooms.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.house_outlined, size: 72, color: theme.colorScheme.primary.withOpacity(0.4)),
                      const SizedBox(height: 16),
                      Text('No Rooms Configured', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Text('Add your first rental room to start tracking tenants.', style: TextStyle(color: Colors.grey, fontSize: 13)),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () => _showAddRoomDialog(context, ref),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Room'),
                      ),
                    ],
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: [
                      // Status Counter Row
                      _buildStatusCounterRow(rentalState.rooms),
                      const SizedBox(height: 12),
                      // Grid of Rooms
                      Expanded(
                        child: GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.95,
                          ),
                          itemCount: rentalState.rooms.length,
                          itemBuilder: (context, index) {
                            final room = rentalState.rooms[index];
                            return _buildRoomCard(context, room, cur, theme);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddRoomDialog(context, ref),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildStatusCounterRow(List<RentalRoom> rooms) {
    final occupied = rooms.where((r) => r.isOccupied).length;
    final vacant = rooms.where((r) => !r.isOccupied).length;
    final pending = rooms.where((r) => r.isOccupied && r.paymentStatus == 'Pending').length;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildCounterChip('Total: ${rooms.length}', Colors.blue),
        _buildCounterChip('Occupied: $occupied', Colors.green),
        _buildCounterChip('Vacant: $vacant', Colors.grey),
        _buildCounterChip('Pending: $pending', Colors.orange),
      ],
    );
  }

  Widget _buildCounterChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildRoomCard(BuildContext context, RentalRoom room, String cur, ThemeData theme) {
    Color cardColor;
    Color textColor;
    IconData icon;
    String statusText;

    if (!room.isOccupied) {
      cardColor = Colors.grey.shade100;
      textColor = Colors.grey.shade600;
      icon = Icons.meeting_room_outlined;
      statusText = 'VACANT';
    } else if (room.paymentStatus == 'Paid') {
      cardColor = Colors.green.shade50;
      textColor = Colors.green.shade800;
      icon = Icons.check_circle_outline;
      statusText = 'PAID';
    } else {
      cardColor = Colors.orange.shade50;
      textColor = Colors.orange.shade800;
      icon = Icons.pending_actions;
      statusText = 'PENDING';
    }

    // Apply dark theme adjustments
    if (theme.brightness == Brightness.dark) {
      if (!room.isOccupied) {
        cardColor = Colors.grey.shade900;
        textColor = Colors.grey.shade400;
      } else if (room.paymentStatus == 'Paid') {
        cardColor = Colors.green.withOpacity(0.12);
        textColor = Colors.green.shade300;
      } else {
        cardColor = Colors.orange.withOpacity(0.12);
        textColor = Colors.orange.shade300;
      }
    }

    return CustomCard(
      color: cardColor,
      padding: EdgeInsets.zero,
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RoomDetailScreen(room: room),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  backgroundColor: textColor.withOpacity(0.1),
                  radius: 18,
                  child: Text(
                    '${room.roomNumber}',
                    style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Icon(icon, color: textColor, size: 20),
              ],
            ),
            const SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  room.isOccupied ? (room.tenantName ?? 'Unlabeled') : 'No Tenant',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: theme.brightness == Brightness.dark ? Colors.white : Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  statusText,
                  style: TextStyle(color: textColor, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  room.isOccupied ? 'Due Total:' : 'Rent Rate:',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
                Text(
                  room.isOccupied
                      ? '$cur ${room.totalAmount.toStringAsFixed(0)}'
                      : '$cur ${room.rentAmount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: room.isOccupied && room.paymentStatus == 'Pending' ? Colors.red : textColor,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

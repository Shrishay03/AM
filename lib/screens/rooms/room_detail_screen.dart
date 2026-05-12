// lib/screens/rooms/room_detail_screen.dart
// Full room detail: walls, ceiling, deductions, net area

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/project_model.dart';
import '../../models/room_model.dart';
import '../../models/deduction_model.dart';
import '../../providers/project_provider.dart';
import '../../utils/app_theme.dart';
import '../deductions/deduction_form.dart';

class RoomDetailScreen extends StatelessWidget {
  final Room room;
  final Project project;

  const RoomDetailScreen({super.key, required this.room, required this.project});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(room.roomName),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: Consumer<ProjectProvider>(
        builder: (ctx, provider, _) {
          // Get fresh room from provider
          final rooms = provider.getRooms(room.projectId);
          final currentRoom =
              rooms.firstWhere((r) => r.id == room.id, orElse: () => room);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Dimensions card
              _SectionCard(
                title: 'Room Dimensions',
                child: Column(
                  children: [
                    _InfoRow('Unit', currentRoom.unit),
                    _InfoRow('Length',
                        '${currentRoom.length} → ${currentRoom.lengthFt.toStringAsFixed(2)} ft'),
                    _InfoRow('Width',
                        '${currentRoom.width} → ${currentRoom.widthFt.toStringAsFixed(2)} ft'),
                    _InfoRow('Height',
                        '${currentRoom.height} → ${currentRoom.heightFt.toStringAsFixed(2)} ft'),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Wall entries
              _SectionCard(
                title: 'Wall Entries',
                action: Row(
                  children: [
                    // Generate auto-walls button
                    if (currentRoom.walls.isEmpty)
                      TextButton.icon(
                        onPressed: () =>
                            provider.generateWallsForRoom(currentRoom),
                        icon: const Icon(Icons.auto_fix_high, size: 16),
                        label: const Text('Auto-Generate'),
                        style: TextButton.styleFrom(
                            foregroundColor: AppTheme.primary),
                      ),
                    TextButton.icon(
                      onPressed: () => _addCustomWall(context, currentRoom),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Custom'),
                      style: TextButton.styleFrom(
                          foregroundColor: AppTheme.primary),
                    ),
                  ],
                ),
                child: currentRoom.walls.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline,
                                size: 16, color: AppTheme.textSecondary),
                            const SizedBox(width: 6),
                            Text(
                              'Auto wall area: ${currentRoom.autoWallArea.toStringAsFixed(2)} sqft',
                              style: const TextStyle(
                                  color: AppTheme.textSecondary, fontSize: 13),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        children: currentRoom.walls
                            .asMap()
                            .entries
                            .map((e) => _WallEntryRow(
                                  entry: e.value,
                                  index: e.key,
                                  room: currentRoom,
                                ))
                            .toList(),
                      ),
              ),
              const SizedBox(height: 14),

              // Ceiling
              _SectionCard(
                title: 'Ceiling',
                child: _InfoRow(
                  currentRoom.includeCeiling
                      ? 'Ceiling Area'
                      : 'Ceiling (excluded)',
                  currentRoom.includeCeiling
                      ? '${currentRoom.ceilingArea.toStringAsFixed(2)} sqft'
                      : '—',
                ),
              ),
              const SizedBox(height: 14),

              // Deductions
              _SectionCard(
                title: 'Deductions',
                action: TextButton.icon(
                  onPressed: () => _addDeduction(context, currentRoom),
                  icon: const Icon(Icons.remove_circle_outline, size: 16),
                  label: const Text('Add'),
                  style:
                      TextButton.styleFrom(foregroundColor: AppTheme.error),
                ),
                child: currentRoom.deductions.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text('No deductions added',
                            style: TextStyle(
                                color: AppTheme.textSecondary, fontSize: 13)),
                      )
                    : Column(
                        children: currentRoom.deductions
                            .asMap()
                            .entries
                            .map((e) => _DeductionRow(
                                  deduction: e.value,
                                  index: e.key,
                                  room: currentRoom,
                                ))
                            .toList(),
                      ),
              ),
              const SizedBox(height: 14),

              // Net area summary
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    _SummaryRow('Wall Area',
                        '${currentRoom.totalWallArea.toStringAsFixed(2)} sqft',
                        light: true),
                    _SummaryRow('Ceiling Area',
                        '${currentRoom.ceilingArea.toStringAsFixed(2)} sqft',
                        light: true),
                    _SummaryRow(
                        '(-) Deductions',
                        '${currentRoom.totalDeductionArea.toStringAsFixed(2)} sqft',
                        light: true),
                    const Divider(color: Colors.white24, height: 16),
                    _SummaryRow(
                      'Net Plaster Area',
                      '${currentRoom.netArea.toStringAsFixed(2)} sqft',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  void _addCustomWall(BuildContext context, Room currentRoom) {
    showDialog(
      context: context,
      builder: (ctx) => _WallDialog(room: currentRoom),
    );
  }

  void _addDeduction(BuildContext context, Room currentRoom) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => DeductionForm(room: currentRoom),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Room?'),
        content: Text('Delete "${room.roomName}" and all its data?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () async {
              await context
                  .read<ProjectProvider>()
                  .deleteRoom(room.id, room.projectId);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? action;

  const _SectionCard({required this.title, required this.child, this.action});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                    letterSpacing: 1.0,
                  ),
                ),
                const Spacer(),
                if (action != null) action!,
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 13, color: AppTheme.textSecondary)),
          Text(value,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool light;

  const _SummaryRow(this.label, this.value, {this.light = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                fontSize: light ? 13 : 15,
                color: light ? Colors.white70 : Colors.white,
                fontWeight: light ? FontWeight.normal : FontWeight.w700,
              )),
          Text(value,
              style: TextStyle(
                fontSize: light ? 13 : 15,
                color: Colors.white,
                fontWeight: light ? FontWeight.w500 : FontWeight.w700,
              )),
        ],
      ),
    );
  }
}

class _WallEntryRow extends StatelessWidget {
  final WallEntry entry;
  final int index;
  final Room room;

  const _WallEntryRow(
      {required this.entry, required this.index, required this.room});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.label,
                    style: const TextStyle(fontSize: 13)),
                Text(
                    '${entry.widthFt.toStringAsFixed(1)} × ${entry.heightFt.toStringAsFixed(1)} ft',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          Text('${entry.area.toStringAsFixed(2)} sqft',
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w500)),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18),
            color: AppTheme.error,
            onPressed: () =>
                context.read<ProjectProvider>().deleteWall(room, index),
          ),
        ],
      ),
    );
  }
}

class _DeductionRow extends StatelessWidget {
  final Deduction deduction;
  final int index;
  final Room room;

  const _DeductionRow(
      {required this.deduction, required this.index, required this.room});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${deduction.type} × ${deduction.quantity}',
                    style: const TextStyle(fontSize: 13)),
                Text(
                    '${deduction.widthFt.toStringAsFixed(1)} × ${deduction.heightFt.toStringAsFixed(1)} ft',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary)),
              ],
            ),
          ),
          Text('−${deduction.totalArea.toStringAsFixed(2)} sqft',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.error)),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 18),
            color: AppTheme.error,
            onPressed: () =>
                context.read<ProjectProvider>().deleteDeduction(room, index),
          ),
        ],
      ),
    );
  }
}

// Custom wall entry dialog
class _WallDialog extends StatefulWidget {
  final Room room;
  const _WallDialog({required this.room});

  @override
  State<_WallDialog> createState() => _WallDialogState();
}

class _WallDialogState extends State<_WallDialog> {
  final _labelCtrl = TextEditingController(text: 'Custom Wall');
  final _widthCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Custom Wall'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
              controller: _labelCtrl,
              decoration: const InputDecoration(labelText: 'Label')),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                    controller: _widthCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Width (ft)'),
                    keyboardType: TextInputType.number),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                    controller: _heightCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Height (ft)'),
                    keyboardType: TextInputType.number),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        ElevatedButton(
          onPressed: () {
            final wall = WallEntry(
              label: _labelCtrl.text,
              widthFt: double.tryParse(_widthCtrl.text) ?? 0,
              heightFt: double.tryParse(_heightCtrl.text) ?? 0,
              isCustom: true,
            );
            context.read<ProjectProvider>().addCustomWall(widget.room, wall);
            Navigator.pop(context);
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}

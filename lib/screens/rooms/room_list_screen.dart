// lib/screens/rooms/room_list_screen.dart
// Shows rooms for a project and allows adding/editing rooms

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/project_model.dart';
import '../../models/room_model.dart';
import '../../providers/project_provider.dart';
import '../../utils/app_theme.dart';
import 'room_detail_screen.dart';
import 'add_room_screen.dart';

class RoomListScreen extends StatelessWidget {
  final Project project;
  const RoomListScreen({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${project.name} — Rooms')),
      body: Consumer<ProjectProvider>(
        builder: (ctx, provider, _) {
          final rooms = provider.getRooms(project.id);
          if (rooms.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.meeting_room_outlined,
                      size: 56, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  const Text('No rooms yet',
                      style: TextStyle(color: AppTheme.textSecondary)),
                  const SizedBox(height: 4),
                  const Text('Tap + to add a room',
                      style: TextStyle(color: AppTheme.textSecondary)),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 80),
            itemCount: rooms.length,
            itemBuilder: (ctx, i) =>
                _RoomCard(room: rooms[i], project: project),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AddRoomScreen(project: project),
          ),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Add Room'),
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Room room;
  final Project project;

  const _RoomCard({required this.room, required this.project});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                RoomDetailScreen(room: room, project: project),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(room.roomName,
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  Text(
                    '${room.unit}',
                    style: const TextStyle(
                        fontSize: 12, color: AppTheme.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'L: ${room.length} × W: ${room.width} × H: ${room.height}',
                style: const TextStyle(
                    fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 10),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Row(
                children: [
                  _AreaChip(
                      label: 'Walls',
                      value: room.totalWallArea,
                      color: AppTheme.primary),
                  const SizedBox(width: 8),
                  if (room.includeCeiling)
                    _AreaChip(
                        label: 'Ceiling',
                        value: room.ceilingArea,
                        color: Colors.blueGrey),
                  if (room.deductions.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    _AreaChip(
                        label: '(-) Deduct',
                        value: room.totalDeductionArea,
                        color: AppTheme.error),
                  ],
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Net',
                          style: TextStyle(
                              fontSize: 11, color: AppTheme.textSecondary)),
                      Text(
                        '${room.netArea.toStringAsFixed(2)} sqft',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AreaChip extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _AreaChip(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        children: [
          Text(label,
              style: TextStyle(fontSize: 10, color: color)),
          Text('${value.toStringAsFixed(1)}',
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }
}

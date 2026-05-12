// lib/screens/summary/project_summary_screen.dart
// Full project summary with all totals and Excel export

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/project_model.dart';
import '../../providers/project_provider.dart';
import '../../services/excel_export_service.dart';
import '../../utils/app_theme.dart';
import '../projects/create_project_screen.dart';
import '../rooms/room_list_screen.dart';

class ProjectSummaryScreen extends StatelessWidget {
  final Project project;
  const ProjectSummaryScreen({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(project.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    CreateProjectScreen(project: project),
              ),
            ),
          ),
          _ExportButton(project: project),
        ],
      ),
      body: Consumer<ProjectProvider>(
        builder: (ctx, provider, _) {
          // Refresh project from provider
          final current = provider.projects.firstWhere(
            (p) => p.id == project.id,
            orElse: () => project,
          );
          final rooms = provider.getRooms(project.id);
          final fmt = NumberFormat('#,##0.00');

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Project info header
              _InfoCard(
                children: [
                  _Row('Client',
                      current.clientName.isEmpty ? '—' : current.clientName),
                  _Row('Type', current.buildingType),
                  _Row('Material', current.materialType),
                  _Row('Date',
                      DateFormat('dd MMM yyyy').format(current.date)),
                  if (current.notes.isNotEmpty)
                    _Row('Notes', current.notes),
                ],
              ),
              const SizedBox(height: 14),

              // Area summary
              _SectionTitle('Area Summary'),
              const SizedBox(height: 8),
              _AreaSummaryCard(project: current),
              const SizedBox(height: 14),

              // Budget
              if (current.initialPricePerSqft > 0) ...[
                _SectionTitle('Budget Estimate'),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _Row('Net Area',
                            '${current.netPlasterArea.toStringAsFixed(2)} sqft'),
                        _Row('Rate (Initial)',
                            '₹${fmt.format(current.initialPricePerSqft)}/sqft'),
                        const Divider(height: 16),
                        _Row(
                          'Estimated Budget',
                          '₹${fmt.format(current.estimatedBudget)}',
                          bold: true,
                          highlight: true,
                        ),
                        if (current.finalPricePerSqft > 0) ...[
                          const SizedBox(height: 8),
                          _Row('Rate (Final)',
                              '₹${fmt.format(current.finalPricePerSqft)}/sqft'),
                          _Row(
                            'Final Budget',
                            '₹${fmt.format(current.finalBudget)}',
                            bold: true,
                            highlight: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Rooms section
              _SectionTitle('Rooms (${rooms.length})'),
              const SizedBox(height: 8),
              ...rooms.map((r) => _RoomSummaryTile(room: r)),
              const SizedBox(height: 16),

              // Add / manage rooms button
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RoomListScreen(project: current),
                  ),
                ),
                icon: const Icon(Icons.meeting_room_outlined),
                label: Text(
                    rooms.isEmpty ? 'Add Rooms' : 'Manage Rooms'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primary,
                  side: const BorderSide(color: AppTheme.primary),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

// ─── Export Button ────────────────────────────────────────────────────────────

class _ExportButton extends StatefulWidget {
  final Project project;
  const _ExportButton({required this.project});

  @override
  State<_ExportButton> createState() => _ExportButtonState();
}

class _ExportButtonState extends State<_ExportButton> {
  bool _exporting = false;

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final rooms =
          context.read<ProjectProvider>().getRooms(widget.project.id);
      final svc = ExcelExportService();
      final path = await svc.exportProject(widget.project, rooms);
      await svc.shareFile(path);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _exporting
        ? const Padding(
            padding: EdgeInsets.all(16),
            child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white)),
          )
        : IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Export Excel',
            onPressed: _export,
          );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppTheme.primary,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: children),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final bool highlight;

  const _Row(this.label, this.value,
      {this.bold = false, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  fontWeight:
                      bold ? FontWeight.w600 : FontWeight.normal)),
          Text(value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color:
                    highlight ? AppTheme.primary : AppTheme.textPrimary,
              )),
        ],
      ),
    );
  }
}

class _AreaSummaryCard extends StatelessWidget {
  final Project project;
  const _AreaSummaryCard({required this.project});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              _AreaTile('Wall Area',
                  '${project.totalWallArea.toStringAsFixed(1)}', 'sqft'),
              const SizedBox(width: 12),
              _AreaTile('Ceiling',
                  '${project.totalCeilingArea.toStringAsFixed(1)}', 'sqft'),
              const SizedBox(width: 12),
              _AreaTile(
                  '(-) Deduct',
                  '${project.totalDeductionArea.toStringAsFixed(1)}',
                  'sqft',
                  isDeduct: true),
            ],
          ),
          const Divider(color: Colors.white24, height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Net Plaster Area  ',
                  style: TextStyle(color: Colors.white70, fontSize: 14)),
              Text(
                '${project.netPlasterArea.toStringAsFixed(2)} sqft',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AreaTile extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final bool isDeduct;

  const _AreaTile(this.label, this.value, this.unit,
      {this.isDeduct = false});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isDeduct
              ? Colors.red.withOpacity(0.2)
              : Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: Colors.white70)),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
            Text(unit,
                style: const TextStyle(
                    fontSize: 10, color: Colors.white54)),
          ],
        ),
      ),
    );
  }
}

class _RoomSummaryTile extends StatelessWidget {
  final dynamic room;
  const _RoomSummaryTile({required this.room});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(room.roomName,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500)),
            ),
            Text(
              '${room.netArea.toStringAsFixed(2)} sqft',
              style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.primary),
            ),
          ],
        ),
      ),
    );
  }
}

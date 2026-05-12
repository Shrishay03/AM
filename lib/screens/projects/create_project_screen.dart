// lib/screens/projects/create_project_screen.dart
// Create or edit a project

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/project_model.dart';
import '../../providers/project_provider.dart';
import '../../utils/app_theme.dart';
import '../summary/project_summary_screen.dart';

class CreateProjectScreen extends StatefulWidget {
  final Project? project; // null = create, non-null = edit

  const CreateProjectScreen({super.key, this.project});

  @override
  State<CreateProjectScreen> createState() => _CreateProjectScreenState();
}

class _CreateProjectScreenState extends State<CreateProjectScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameCtrl;
  late TextEditingController _clientCtrl;
  late TextEditingController _notesCtrl;
  late TextEditingController _priceCtrl;
  late TextEditingController _finalPriceCtrl;

  String _buildingType = 'Residential';
  String _materialType = 'Naturoplast';
  DateTime _date = DateTime.now();
  bool _saving = false;

  bool get _isEditing => widget.project != null;

  @override
  void initState() {
    super.initState();
    final p = widget.project;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _clientCtrl = TextEditingController(text: p?.clientName ?? '');
    _notesCtrl = TextEditingController(text: p?.notes ?? '');
    _priceCtrl = TextEditingController(
        text: p != null && p.initialPricePerSqft > 0
            ? p.initialPricePerSqft.toString()
            : '');
    _finalPriceCtrl = TextEditingController(
        text: p != null && p.finalPricePerSqft > 0
            ? p.finalPricePerSqft.toString()
            : '');
    if (p != null) {
      _buildingType = p.buildingType;
      _materialType = p.materialType;
      _date = p.date;
    }
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _clientCtrl,
      _notesCtrl,
      _priceCtrl,
      _finalPriceCtrl
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final provider = context.read<ProjectProvider>();

    try {
      if (_isEditing) {
        final p = widget.project!;
        p.name = _nameCtrl.text.trim();
        p.clientName = _clientCtrl.text.trim();
        p.buildingType = _buildingType;
        p.materialType = _materialType;
        p.date = _date;
        p.notes = _notesCtrl.text.trim();
        p.initialPricePerSqft =
            double.tryParse(_priceCtrl.text) ?? 0.0;
        p.finalPricePerSqft =
            double.tryParse(_finalPriceCtrl.text) ?? 0.0;
        await provider.updateProject(p);
        if (mounted) Navigator.pop(context);
      } else {
        final project = await provider.createProject(
          name: _nameCtrl.text.trim(),
          clientName: _clientCtrl.text.trim(),
          buildingType: _buildingType,
          materialType: _materialType,
          date: _date,
          notes: _notesCtrl.text.trim(),
          initialPricePerSqft:
              double.tryParse(_priceCtrl.text) ?? 0.0,
        );
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => ProjectSummaryScreen(project: project),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Project' : 'New Project'),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _SectionHeader('Project Details'),
            const SizedBox(height: 12),

            // Project name
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Project Name *',
                hintText: 'e.g. Villa 45 - Bedroom',
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Project name required' : null,
            ),
            const SizedBox(height: 12),

            // Client name
            TextFormField(
              controller: _clientCtrl,
              decoration: const InputDecoration(
                labelText: 'Client Name (optional)',
                hintText: 'e.g. Mr. Suresh Kumar',
              ),
              textCapitalization: TextCapitalization.words,
            ),
            const SizedBox(height: 16),

            // Building type
            _SegmentedField(
              label: 'Building Type',
              options: const ['Residential', 'Commercial'],
              value: _buildingType,
              onChanged: (v) => setState(() => _buildingType = v),
            ),
            const SizedBox(height: 16),

            // Material type
            _SegmentedField(
              label: 'Material Type',
              options: const ['Naturoplast', 'Irania'],
              value: _materialType,
              onChanged: (v) => setState(() => _materialType = v),
            ),
            const SizedBox(height: 16),

            // Date picker
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(8),
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Project Date',
                  suffixIcon: Icon(Icons.calendar_today_outlined),
                ),
                child: Text(
                  DateFormat('dd MMM yyyy').format(_date),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Notes
            TextFormField(
              controller: _notesCtrl,
              decoration: const InputDecoration(
                labelText: 'Notes (optional)',
                hintText: 'Any special instructions...',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),

            _SectionHeader('Pricing'),
            const SizedBox(height: 12),

            TextFormField(
              controller: _priceCtrl,
              decoration: const InputDecoration(
                labelText: 'Initial Rate (₹ per sq ft)',
                prefixText: '₹ ',
                hintText: '0.00',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 12),

            if (_isEditing) ...[
              TextFormField(
                controller: _finalPriceCtrl,
                decoration: const InputDecoration(
                  labelText: 'Final Rate (₹ per sq ft) — optional',
                  prefixText: '₹ ',
                  hintText: '0.00',
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
              ),
              const SizedBox(height: 12),
            ],

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_isEditing ? 'Save Changes' : 'Create Project'),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Project?'),
        content: const Text(
            'This will permanently delete the project and all its rooms.'),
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
                  .deleteProject(widget.project!.id);
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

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

class _SegmentedField extends StatelessWidget {
  final String label;
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;

  const _SegmentedField({
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 13, color: AppTheme.textSecondary)),
        const SizedBox(height: 6),
        Row(
          children: options.map((opt) {
            final selected = opt == value;
            return Expanded(
              child: GestureDetector(
                onTap: () => onChanged(opt),
                child: Container(
                  margin: EdgeInsets.only(right: opt != options.last ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.primary : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected ? AppTheme.primary : AppTheme.divider,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    opt,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: selected ? Colors.white : AppTheme.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

// lib/screens/rooms/add_room_screen.dart
// Add a new room with dimensions and auto wall calculation

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/project_model.dart';
import '../../providers/project_provider.dart';
import '../../utils/app_theme.dart';

class AddRoomScreen extends StatefulWidget {
  final Project project;
  const AddRoomScreen({super.key, required this.project});

  @override
  State<AddRoomScreen> createState() => _AddRoomScreenState();
}

class _AddRoomScreenState extends State<AddRoomScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _lengthCtrl = TextEditingController();
  final _widthCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();

  String _unit = 'feet';
  bool _includeCeiling = true;
  bool _saving = false;

  // Preview calculated areas
  double get _previewWallArea {
    final l = double.tryParse(_lengthCtrl.text) ?? 0;
    final w = double.tryParse(_widthCtrl.text) ?? 0;
    final h = double.tryParse(_heightCtrl.text) ?? 0;
    final lFt = _toFeet(l);
    final wFt = _toFeet(w);
    final hFt = _toFeet(h);
    return 2 * (lFt + wFt) * hFt;
  }

  double get _previewCeilingArea {
    final l = double.tryParse(_lengthCtrl.text) ?? 0;
    final w = double.tryParse(_widthCtrl.text) ?? 0;
    return _toFeet(l) * _toFeet(w);
  }

  double _toFeet(double v) {
    switch (_unit) {
      case 'inches':
        return v / 12;
      case 'metres':
        return v * 3.28084;
      default:
        return v;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _lengthCtrl.dispose();
    _widthCtrl.dispose();
    _heightCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      await context.read<ProjectProvider>().addRoom(
            projectId: widget.project.id,
            roomName: _nameCtrl.text.trim(),
            unit: _unit,
            length: double.tryParse(_lengthCtrl.text) ?? 0,
            width: double.tryParse(_widthCtrl.text) ?? 0,
            height: double.tryParse(_heightCtrl.text) ?? 0,
            includeCeiling: _includeCeiling,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPreview = _previewWallArea > 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Room')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Room name
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Room Name *',
                hintText: 'e.g. Master Bedroom',
              ),
              textCapitalization: TextCapitalization.words,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Room name required' : null,
            ),
            const SizedBox(height: 16),

            // Unit selector
            _UnitSelector(
              value: _unit,
              onChanged: (v) => setState(() => _unit = v),
            ),
            const SizedBox(height: 16),

            // Dimensions
            Row(
              children: [
                Expanded(
                  child: _DimField(
                    controller: _lengthCtrl,
                    label: 'Length',
                    unit: _unit,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DimField(
                    controller: _widthCtrl,
                    label: 'Width',
                    unit: _unit,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _DimField(
              controller: _heightCtrl,
              label: 'Height (Wall Height)',
              unit: _unit,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),

            // Ceiling toggle
            SwitchListTile(
              value: _includeCeiling,
              onChanged: (v) => setState(() => _includeCeiling = v),
              title: const Text('Include Ceiling'),
              subtitle: const Text('Ceiling area = Length × Width'),
              activeColor: AppTheme.primary,
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 16),

            // Preview card
            if (hasPreview) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppTheme.primary.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Calculated Preview',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primary,
                            letterSpacing: 0.5)),
                    const SizedBox(height: 10),
                    _PreviewRow('Wall Area (auto)',
                        '${_previewWallArea.toStringAsFixed(2)} sqft'),
                    if (_includeCeiling)
                      _PreviewRow('Ceiling Area',
                          '${_previewCeilingArea.toStringAsFixed(2)} sqft'),
                    const Divider(height: 12),
                    _PreviewRow(
                      'Subtotal',
                      '${(_previewWallArea + (_includeCeiling ? _previewCeilingArea : 0)).toStringAsFixed(2)} sqft',
                      bold: true,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '* Deductions not yet applied',
                      style: TextStyle(
                          fontSize: 11, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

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
                    : const Text('Add Room'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DimField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String unit;
  final ValueChanged<String> onChanged;

  const _DimField({
    required this.controller,
    required this.label,
    required this.unit,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit == 'inches' ? 'in' : unit == 'metres' ? 'm' : 'ft',
      ),
      validator: (v) {
        if (v == null || v.isEmpty) return 'Required';
        if (double.tryParse(v) == null) return 'Invalid';
        if (double.parse(v) <= 0) return '> 0';
        return null;
      },
    );
  }
}

class _UnitSelector extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _UnitSelector({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const units = ['inches', 'feet', 'metres'];
    const labels = ['Inches', 'Feet', 'Metres'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Unit of Measurement',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
        const SizedBox(height: 6),
        Row(
          children: List.generate(units.length, (i) {
            final selected = units[i] == value;
            return Expanded(
              child: GestureDetector(
                onTap: () => onChanged(units[i]),
                child: Container(
                  margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.primary : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: selected ? AppTheme.primary : AppTheme.divider,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: selected ? Colors.white : AppTheme.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _PreviewRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _PreviewRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
                  color: AppTheme.textPrimary)),
          Text(value,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: AppTheme.primary)),
        ],
      ),
    );
  }
}

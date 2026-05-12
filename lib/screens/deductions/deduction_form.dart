// lib/screens/deductions/deduction_form.dart
// Bottom sheet form for adding deductions (windows, doors, etc.)

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/room_model.dart';
import '../../models/deduction_model.dart';
import '../../providers/project_provider.dart';
import '../../utils/app_theme.dart';

class DeductionForm extends StatefulWidget {
  final Room room;
  const DeductionForm({super.key, required this.room});

  @override
  State<DeductionForm> createState() => _DeductionFormState();
}

class _DeductionFormState extends State<DeductionForm> {
  final _widthCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');

  String _type = 'Window';
  String _unit = 'feet';

  static const _types = ['Window', 'Door', 'Ventilator', 'Opening', 'Custom'];
  static const _units = ['inches', 'feet', 'metres'];
  static const _unitLabels = ['in', 'ft', 'm'];

  // Preview deduction area
  double get _preview {
    final w = double.tryParse(_widthCtrl.text) ?? 0;
    final h = double.tryParse(_heightCtrl.text) ?? 0;
    final qty = int.tryParse(_qtyCtrl.text) ?? 1;
    final wFt = _toFeet(w);
    final hFt = _toFeet(h);
    return wFt * hFt * qty;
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

  void _save() {
    final deduction = Deduction(
      id: const Uuid().v4(),
      type: _type,
      width: double.tryParse(_widthCtrl.text) ?? 0,
      height: double.tryParse(_heightCtrl.text) ?? 0,
      quantity: int.tryParse(_qtyCtrl.text) ?? 1,
      unit: _unit,
    );
    context.read<ProjectProvider>().addDeduction(widget.room, deduction);
    Navigator.pop(context);
  }

  @override
  void dispose() {
    _widthCtrl.dispose();
    _heightCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 20, 16, bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Add Deduction',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
              const Spacer(),
              IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close)),
            ],
          ),
          const SizedBox(height: 12),

          // Type selection
          const Text('Type',
              style:
                  TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _types.map((t) {
                final selected = t == _type;
                return GestureDetector(
                  onTap: () => setState(() => _type = t),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color:
                          selected ? AppTheme.primary : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      t,
                      style: TextStyle(
                        fontSize: 13,
                        color: selected ? Colors.white : AppTheme.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Unit selector (compact)
          Row(
            children: [
              const Text('Unit: ',
                  style: TextStyle(
                      fontSize: 13, color: AppTheme.textSecondary)),
              ..._units.asMap().entries.map((e) => GestureDetector(
                    onTap: () => setState(() => _unit = e.value),
                    child: Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: _unit == e.value
                            ? AppTheme.primary
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _unitLabels[e.key],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _unit == e.value
                              ? Colors.white
                              : AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  )),
            ],
          ),
          const SizedBox(height: 14),

          // Dimensions and quantity
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _widthCtrl,
                  onChanged: (_) => setState(() {}),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Width',
                    suffixText: _unitLabels[_units.indexOf(_unit)],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _heightCtrl,
                  onChanged: (_) => setState(() {}),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Height',
                    suffixText: _unitLabels[_units.indexOf(_unit)],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 70,
                child: TextField(
                  controller: _qtyCtrl,
                  onChanged: (_) => setState(() {}),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Qty'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Preview
          if (_preview > 0)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.error.withOpacity(0.06),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Deduction: $_type × ${_qtyCtrl.text}',
                      style: const TextStyle(fontSize: 13)),
                  Text('−${_preview.toStringAsFixed(2)} sqft',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.error)),
                ],
              ),
            ),
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _preview > 0 ? _save : null,
              style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.error),
              child: const Text('Add Deduction'),
            ),
          ),
        ],
      ),
    );
  }
}

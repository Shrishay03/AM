// lib/models/deduction_model.dart
// Deduction (windows, doors, ventilators, openings) model

import 'package:hive/hive.dart';

part 'deduction_model.g.dart';

@HiveType(typeId: 3)
class Deduction extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String type; // 'Window', 'Door', 'Ventilator', 'Opening', 'Custom'

  @HiveField(2)
  double width;

  @HiveField(3)
  double height;

  @HiveField(4)
  int quantity;

  @HiveField(5)
  String unit; // 'inches', 'feet', 'metres'

  Deduction({
    required this.id,
    required this.type,
    required this.width,
    required this.height,
    this.quantity = 1,
    this.unit = 'feet',
  });

  // Convert to feet
  static double toFeet(double value, String unit) {
    switch (unit) {
      case 'inches':
        return value / 12.0;
      case 'metres':
        return value * 3.28084;
      default:
        return value;
    }
  }

  double get widthFt => toFeet(width, unit);
  double get heightFt => toFeet(height, unit);

  // Total deduction area for all quantities
  double get totalArea => widthFt * heightFt * quantity;

  Map<String, dynamic> toFirestore() => {
        'id': id,
        'type': type,
        'width': width,
        'height': height,
        'quantity': quantity,
        'unit': unit,
      };

  factory Deduction.fromFirestore(Map<String, dynamic> data) => Deduction(
        id: data['id'] ?? '',
        type: data['type'] ?? 'Window',
        width: (data['width'] ?? 0.0).toDouble(),
        height: (data['height'] ?? 0.0).toDouble(),
        quantity: (data['quantity'] ?? 1).toInt(),
        unit: data['unit'] ?? 'feet',
      );
}

// lib/models/room_model.dart
// Room measurement model with unit conversion support

import 'package:hive/hive.dart';
import 'deduction_model.dart';

part 'room_model.g.dart';

@HiveType(typeId: 1)
class Room extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String projectId;

  @HiveField(2)
  String roomName;

  @HiveField(3)
  String unit; // 'inches', 'feet', 'metres'

  @HiveField(4)
  double length;

  @HiveField(5)
  double width;

  @HiveField(6)
  double height;

  @HiveField(7)
  bool includeCeiling;

  @HiveField(8)
  List<WallEntry> walls; // Computed or custom wall entries

  @HiveField(9)
  List<Deduction> deductions;

  @HiveField(10)
  bool syncedToCloud;

  @HiveField(11)
  DateTime lastModified;

  Room({
    required this.id,
    required this.projectId,
    required this.roomName,
    this.unit = 'feet',
    this.length = 0.0,
    this.width = 0.0,
    this.height = 0.0,
    this.includeCeiling = true,
    this.walls = const [],
    this.deductions = const [],
    this.syncedToCloud = false,
    required this.lastModified,
  });

  // Convert measurement to feet based on unit
  static double toFeet(double value, String unit) {
    switch (unit) {
      case 'inches':
        return value / 12.0;
      case 'metres':
        return value * 3.28084;
      case 'feet':
      default:
        return value;
    }
  }

  // Length in feet
  double get lengthFt => toFeet(length, unit);
  double get widthFt => toFeet(width, unit);
  double get heightFt => toFeet(height, unit);

  // Auto-calculate wall area from room dimensions
  // Wall area = 2 * (L + W) * H
  double get autoWallArea {
    return 2 * (lengthFt + widthFt) * heightFt;
  }

  // Ceiling area = L * W
  double get ceilingArea {
    return includeCeiling ? lengthFt * widthFt : 0.0;
  }

  // Total wall area from wall entries (custom or auto)
  double get totalWallArea {
    if (walls.isEmpty) return autoWallArea;
    return walls.fold(0.0, (sum, w) => sum + w.area);
  }

  // Total deduction area
  double get totalDeductionArea {
    return deductions.fold(0.0, (sum, d) => sum + d.totalArea);
  }

  // Net plaster area (walls + ceiling - deductions)
  double get netArea {
    return totalWallArea + ceilingArea - totalDeductionArea;
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'projectId': projectId,
      'roomName': roomName,
      'unit': unit,
      'length': length,
      'width': width,
      'height': height,
      'includeCeiling': includeCeiling,
      'walls': walls.map((w) => w.toMap()).toList(),
      'deductions': deductions.map((d) => d.toFirestore()).toList(),
      'lastModified': lastModified.toIso8601String(),
    };
  }

  factory Room.fromFirestore(Map<String, dynamic> data) {
    return Room(
      id: data['id'] ?? '',
      projectId: data['projectId'] ?? '',
      roomName: data['roomName'] ?? '',
      unit: data['unit'] ?? 'feet',
      length: (data['length'] ?? 0.0).toDouble(),
      width: (data['width'] ?? 0.0).toDouble(),
      height: (data['height'] ?? 0.0).toDouble(),
      includeCeiling: data['includeCeiling'] ?? true,
      walls: (data['walls'] as List<dynamic>? ?? [])
          .map((w) => WallEntry.fromMap(w))
          .toList(),
      deductions: (data['deductions'] as List<dynamic>? ?? [])
          .map((d) => Deduction.fromFirestore(d))
          .toList(),
      lastModified: DateTime.parse(data['lastModified']),
    );
  }
}

// Individual wall entry (auto-generated or custom)
@HiveType(typeId: 2)
class WallEntry extends HiveObject {
  @HiveField(0)
  String label;

  @HiveField(1)
  double widthFt;

  @HiveField(2)
  double heightFt;

  @HiveField(3)
  bool isCustom; // false = auto-generated

  WallEntry({
    required this.label,
    required this.widthFt,
    required this.heightFt,
    this.isCustom = false,
  });

  double get area => widthFt * heightFt;

  Map<String, dynamic> toMap() => {
        'label': label,
        'widthFt': widthFt,
        'heightFt': heightFt,
        'isCustom': isCustom,
      };

  factory WallEntry.fromMap(Map<String, dynamic> data) => WallEntry(
        label: data['label'] ?? '',
        widthFt: (data['widthFt'] ?? 0.0).toDouble(),
        heightFt: (data['heightFt'] ?? 0.0).toDouble(),
        isCustom: data['isCustom'] ?? false,
      );
}

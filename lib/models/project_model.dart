// lib/models/project_model.dart
// Core data model for a plastering project

import 'package:hive/hive.dart';
import 'room_model.dart';

part 'project_model.g.dart';

@HiveType(typeId: 0)
class Project extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  String clientName;

  @HiveField(3)
  String buildingType; // 'Residential' or 'Commercial'

  @HiveField(4)
  String materialType; // 'Naturoplast' or 'Irania'

  @HiveField(5)
  DateTime date;

  @HiveField(6)
  String notes;

  @HiveField(7)
  double initialPricePerSqft;

  @HiveField(8)
  double finalPricePerSqft;

  @HiveField(9)
  List<String> roomIds; // References to room IDs

  @HiveField(10)
  bool syncedToCloud;

  @HiveField(11)
  DateTime lastModified;

  // Computed totals stored for quick access
  @HiveField(12)
  double totalWallArea;

  @HiveField(13)
  double totalCeilingArea;

  @HiveField(14)
  double totalDeductionArea;

  @HiveField(15)
  double netPlasterArea;

  Project({
    required this.id,
    required this.name,
    this.clientName = '',
    this.buildingType = 'Residential',
    this.materialType = 'Naturoplast',
    required this.date,
    this.notes = '',
    this.initialPricePerSqft = 0.0,
    this.finalPricePerSqft = 0.0,
    this.roomIds = const [],
    this.syncedToCloud = false,
    required this.lastModified,
    this.totalWallArea = 0.0,
    this.totalCeilingArea = 0.0,
    this.totalDeductionArea = 0.0,
    this.netPlasterArea = 0.0,
  });

  // Convert to Firestore map
  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'name': name,
      'clientName': clientName,
      'buildingType': buildingType,
      'materialType': materialType,
      'date': date.toIso8601String(),
      'notes': notes,
      'initialPricePerSqft': initialPricePerSqft,
      'finalPricePerSqft': finalPricePerSqft,
      'roomIds': roomIds,
      'lastModified': lastModified.toIso8601String(),
      'totalWallArea': totalWallArea,
      'totalCeilingArea': totalCeilingArea,
      'totalDeductionArea': totalDeductionArea,
      'netPlasterArea': netPlasterArea,
    };
  }

  // Create from Firestore document
  factory Project.fromFirestore(Map<String, dynamic> data) {
    return Project(
      id: data['id'] ?? '',
      name: data['name'] ?? '',
      clientName: data['clientName'] ?? '',
      buildingType: data['buildingType'] ?? 'Residential',
      materialType: data['materialType'] ?? 'Naturoplast',
      date: DateTime.parse(data['date']),
      notes: data['notes'] ?? '',
      initialPricePerSqft: (data['initialPricePerSqft'] ?? 0.0).toDouble(),
      finalPricePerSqft: (data['finalPricePerSqft'] ?? 0.0).toDouble(),
      roomIds: List<String>.from(data['roomIds'] ?? []),
      lastModified: DateTime.parse(data['lastModified']),
      totalWallArea: (data['totalWallArea'] ?? 0.0).toDouble(),
      totalCeilingArea: (data['totalCeilingArea'] ?? 0.0).toDouble(),
      totalDeductionArea: (data['totalDeductionArea'] ?? 0.0).toDouble(),
      netPlasterArea: (data['netPlasterArea'] ?? 0.0).toDouble(),
    );
  }

  // Estimated budget
  double get estimatedBudget => netPlasterArea * initialPricePerSqft;

  // Final budget
  double get finalBudget =>
      finalPricePerSqft > 0 ? netPlasterArea * finalPricePerSqft : 0.0;
}

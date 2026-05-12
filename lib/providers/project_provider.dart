// lib/providers/project_provider.dart
// Central state management using Provider (lightweight, no complex setup needed)

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/project_model.dart';
import '../models/room_model.dart';
import '../models/deduction_model.dart';
import '../services/local_storage_service.dart';
import '../services/firestore_service.dart';

class ProjectProvider with ChangeNotifier {
  final LocalStorageService _local;
  final FirestoreService _firestore;
  final _uuid = const Uuid();

  List<Project> _projects = [];
  Map<String, List<Room>> _roomsCache = {}; // projectId → rooms
  bool _isLoading = false;
  String? _error;

  ProjectProvider(this._local, this._firestore);

  List<Project> get projects => _projects;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // ─── Load ─────────────────────────────────────────────────────────────────

  void loadLocalProjects() {
    _projects = _local.getAllProjects();
    notifyListeners();
  }

  Future<void> syncFromCloud() async {
    _isLoading = true;
    notifyListeners();
    try {
      final cloudProjects = await _firestore.fetchProjects();
      await _local.replaceProjectsFromCloud(cloudProjects);
      _projects = _local.getAllProjects();
      _error = null;
    } catch (e) {
      _error = 'Sync failed: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Push local unsynced data to cloud
  Future<void> pushToCloud() async {
    try {
      final unsyncedProjects = _local.getUnsyncedProjects();
      final unsyncedRooms = _local.getUnsyncedRooms();
      if (unsyncedProjects.isEmpty && unsyncedRooms.isEmpty) return;

      await _firestore.syncLocalData(unsyncedProjects, unsyncedRooms);

      for (final p in unsyncedProjects) {
        await _local.markProjectSynced(p.id);
      }
      for (final r in unsyncedRooms) {
        await _local.markRoomSynced(r.id);
      }
    } catch (e) {
      // Silent fail — will retry next time
      debugPrint('Push to cloud failed: $e');
    }
  }

  // ─── Projects ─────────────────────────────────────────────────────────────

  Future<Project> createProject({
    required String name,
    String clientName = '',
    String buildingType = 'Residential',
    String materialType = 'Naturoplast',
    DateTime? date,
    String notes = '',
    double initialPricePerSqft = 0.0,
  }) async {
    final project = Project(
      id: _uuid.v4(),
      name: name,
      clientName: clientName,
      buildingType: buildingType,
      materialType: materialType,
      date: date ?? DateTime.now(),
      notes: notes,
      initialPricePerSqft: initialPricePerSqft,
      lastModified: DateTime.now(),
    );

    await _local.saveProject(project);
    _projects.insert(0, project);
    notifyListeners();

    // Background sync
    _firestore.saveProject(project).catchError((_) {});

    return project;
  }

  Future<void> updateProject(Project project) async {
    project.lastModified = DateTime.now();
    project.syncedToCloud = false;
    await _local.saveProject(project);

    final idx = _projects.indexWhere((p) => p.id == project.id);
    if (idx >= 0) _projects[idx] = project;
    notifyListeners();

    _firestore.saveProject(project).catchError((_) {});
  }

  Future<void> deleteProject(String projectId) async {
    await _local.deleteProject(projectId);
    _projects.removeWhere((p) => p.id == projectId);
    _roomsCache.remove(projectId);
    notifyListeners();

    _firestore.deleteProject(projectId).catchError((_) {});
  }

  // Recalculate and save project totals
  Future<void> recalculateProjectTotals(String projectId) async {
    final rooms = getRooms(projectId);
    final project = _projects.firstWhere((p) => p.id == projectId,
        orElse: () => throw Exception('Project not found'));

    project.totalWallArea =
        rooms.fold(0.0, (sum, r) => sum + r.totalWallArea);
    project.totalCeilingArea =
        rooms.fold(0.0, (sum, r) => sum + r.ceilingArea);
    project.totalDeductionArea =
        rooms.fold(0.0, (sum, r) => sum + r.totalDeductionArea);
    project.netPlasterArea = rooms.fold(0.0, (sum, r) => sum + r.netArea);

    await updateProject(project);
  }

  // ─── Rooms ────────────────────────────────────────────────────────────────

  List<Room> getRooms(String projectId) {
    if (!_roomsCache.containsKey(projectId)) {
      _roomsCache[projectId] = _local.getRoomsForProject(projectId);
    }
    return _roomsCache[projectId]!;
  }

  Future<Room> addRoom({
    required String projectId,
    required String roomName,
    String unit = 'feet',
    double length = 0,
    double width = 0,
    double height = 0,
    bool includeCeiling = true,
  }) async {
    final room = Room(
      id: _uuid.v4(),
      projectId: projectId,
      roomName: roomName,
      unit: unit,
      length: length,
      width: width,
      height: height,
      includeCeiling: includeCeiling,
      walls: [],
      deductions: [],
      lastModified: DateTime.now(),
    );

    await _local.saveRoom(room);
    _roomsCache[projectId] ??= [];
    _roomsCache[projectId]!.add(room);

    await recalculateProjectTotals(projectId);
    notifyListeners();

    _firestore.saveRoom(room).catchError((_) {});

    return room;
  }

  Future<void> updateRoom(Room room) async {
    room.lastModified = DateTime.now();
    room.syncedToCloud = false;
    await _local.saveRoom(room);

    final rooms = _roomsCache[room.projectId] ?? [];
    final idx = rooms.indexWhere((r) => r.id == room.id);
    if (idx >= 0) rooms[idx] = room;
    _roomsCache[room.projectId] = rooms;

    await recalculateProjectTotals(room.projectId);
    notifyListeners();

    _firestore.saveRoom(room).catchError((_) {});
  }

  Future<void> deleteRoom(String roomId, String projectId) async {
    await _local.deleteRoom(roomId);
    _roomsCache[projectId]?.removeWhere((r) => r.id == roomId);

    await recalculateProjectTotals(projectId);
    notifyListeners();

    _firestore.deleteRoom(roomId).catchError((_) {});
  }

  // ─── Wall Entries ─────────────────────────────────────────────────────────

  Future<void> generateWallsForRoom(Room room) async {
    // Auto-generate 4 walls from room dimensions
    final l = room.lengthFt;
    final w = room.widthFt;
    final h = room.heightFt;

    room.walls = [
      WallEntry(label: 'Wall A (Length)', widthFt: l, heightFt: h),
      WallEntry(label: 'Wall B (Width)', widthFt: w, heightFt: h),
      WallEntry(label: 'Wall C (Length)', widthFt: l, heightFt: h),
      WallEntry(label: 'Wall D (Width)', widthFt: w, heightFt: h),
    ];

    await updateRoom(room);
  }

  Future<void> addCustomWall(Room room, WallEntry wall) async {
    room.walls = [...room.walls, wall..isCustom = true];
    await updateRoom(room);
  }

  Future<void> updateWall(Room room, int index, WallEntry wall) async {
    final walls = List<WallEntry>.from(room.walls);
    walls[index] = wall;
    room.walls = walls;
    await updateRoom(room);
  }

  Future<void> deleteWall(Room room, int index) async {
    final walls = List<WallEntry>.from(room.walls);
    walls.removeAt(index);
    room.walls = walls;
    await updateRoom(room);
  }

  // ─── Deductions ──────────────────────────────────────────────────────────

  Future<void> addDeduction(Room room, Deduction deduction) async {
    room.deductions = [...room.deductions, deduction];
    await updateRoom(room);
  }

  Future<void> updateDeduction(
      Room room, int index, Deduction deduction) async {
    final deductions = List<Deduction>.from(room.deductions);
    deductions[index] = deduction;
    room.deductions = deductions;
    await updateRoom(room);
  }

  Future<void> deleteDeduction(Room room, int index) async {
    final deductions = List<Deduction>.from(room.deductions);
    deductions.removeAt(index);
    room.deductions = deductions;
    await updateRoom(room);
  }
}

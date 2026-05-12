// lib/services/local_storage_service.dart
// Hive-based offline storage. All data lives here first, synced to Firestore later.

import 'package:hive_flutter/hive_flutter.dart';
import '../models/project_model.dart';
import '../models/room_model.dart';
import '../models/deduction_model.dart';

class LocalStorageService {
  static const String _projectsBox = 'projects';
  static const String _roomsBox = 'rooms';

  // ─── Initialization ──────────────────────────────────────────────────────

  static Future<void> init() async {
    await Hive.initFlutter();

    // Register adapters
    if (!Hive.isAdapterRegistered(0)) Hive.registerAdapter(ProjectAdapter());
    if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(RoomAdapter());
    if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(WallEntryAdapter());
    if (!Hive.isAdapterRegistered(3)) Hive.registerAdapter(DeductionAdapter());

    // Open boxes
    await Hive.openBox<Project>(_projectsBox);
    await Hive.openBox<Room>(_roomsBox);
  }

  Box<Project> get _projects => Hive.box<Project>(_projectsBox);
  Box<Room> get _rooms => Hive.box<Room>(_roomsBox);

  // ─── Projects ─────────────────────────────────────────────────────────────

  List<Project> getAllProjects() {
    final list = _projects.values.toList();
    list.sort((a, b) => b.lastModified.compareTo(a.lastModified));
    return list;
  }

  Project? getProject(String id) => _projects.get(id);

  Future<void> saveProject(Project project) async {
    await _projects.put(project.id, project);
  }

  Future<void> deleteProject(String id) async {
    await _projects.delete(id);
    // Delete all rooms belonging to this project
    final roomKeys = _rooms.values
        .where((r) => r.projectId == id)
        .map((r) => r.id)
        .toList();
    for (final key in roomKeys) {
      await _rooms.delete(key);
    }
  }

  // Get all unsynced projects
  List<Project> getUnsyncedProjects() =>
      _projects.values.where((p) => !p.syncedToCloud).toList();

  // Mark project as synced
  Future<void> markProjectSynced(String id) async {
    final project = _projects.get(id);
    if (project != null) {
      project.syncedToCloud = true;
      await project.save();
    }
  }

  // ─── Rooms ────────────────────────────────────────────────────────────────

  List<Room> getRoomsForProject(String projectId) {
    return _rooms.values.where((r) => r.projectId == projectId).toList();
  }

  Room? getRoom(String id) => _rooms.get(id);

  Future<void> saveRoom(Room room) async {
    await _rooms.put(room.id, room);
  }

  Future<void> deleteRoom(String id) async {
    await _rooms.delete(id);
  }

  List<Room> getUnsyncedRooms() =>
      _rooms.values.where((r) => !r.syncedToCloud).toList();

  Future<void> markRoomSynced(String id) async {
    final room = _rooms.get(id);
    if (room != null) {
      room.syncedToCloud = true;
      await room.save();
    }
  }

  // ─── Utility ──────────────────────────────────────────────────────────────

  // Replace all projects from cloud (used on initial load after login)
  Future<void> replaceProjectsFromCloud(List<Project> projects) async {
    await _projects.clear();
    final map = {for (final p in projects) p.id: p};
    await _projects.putAll(map);
  }

  Future<void> replaceRoomsFromCloud(List<Room> rooms) async {
    await _rooms.clear();
    final map = {for (final r in rooms) r.id: r};
    await _rooms.putAll(map);
  }
}

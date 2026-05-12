// lib/services/firestore_service.dart
// Handles all Firestore reads/writes. Batched to minimize API usage.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/project_model.dart';
import '../models/room_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Convenience: get current user ID
  String get _uid => _auth.currentUser?.uid ?? '';

  // ─── Projects ─────────────────────────────────────────────────────────────

  // Get projects reference for current user
  CollectionReference get _projectsRef =>
      _db.collection('users').doc(_uid).collection('projects');

  // Get rooms reference for current user
  CollectionReference get _roomsRef =>
      _db.collection('users').doc(_uid).collection('rooms');

  // Save or update a project (upsert)
  Future<void> saveProject(Project project) async {
    try {
      await _projectsRef.doc(project.id).set(project.toFirestore());
    } catch (e) {
      throw Exception('Failed to save project: $e');
    }
  }

  // Delete a project and all its rooms
  Future<void> deleteProject(String projectId) async {
    // Delete all rooms for this project
    final roomsQuery =
        await _roomsRef.where('projectId', isEqualTo: projectId).get();

    // Batch delete to minimize writes
    final batch = _db.batch();
    for (final doc in roomsQuery.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_projectsRef.doc(projectId));
    await batch.commit();
  }

  // Fetch all projects for user (one-time fetch, not stream — saves reads)
  Future<List<Project>> fetchProjects() async {
    try {
      final snapshot =
          await _projectsRef.orderBy('lastModified', descending: true).get();
      return snapshot.docs
          .map((doc) => Project.fromFirestore(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch projects: $e');
    }
  }

  // ─── Rooms ────────────────────────────────────────────────────────────────

  // Save or update a room
  Future<void> saveRoom(Room room) async {
    try {
      await _roomsRef.doc(room.id).set(room.toFirestore());
    } catch (e) {
      throw Exception('Failed to save room: $e');
    }
  }

  // Fetch all rooms for a project
  Future<List<Room>> fetchRoomsForProject(String projectId) async {
    try {
      final snapshot =
          await _roomsRef.where('projectId', isEqualTo: projectId).get();
      return snapshot.docs
          .map((doc) => Room.fromFirestore(doc.data() as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch rooms: $e');
    }
  }

  // Delete a room
  Future<void> deleteRoom(String roomId) async {
    await _roomsRef.doc(roomId).delete();
  }

  // ─── Sync: upload local → cloud ──────────────────────────────────────────

  // Sync a list of unsynced projects and rooms to Firestore
  Future<void> syncLocalData(
      List<Project> projects, List<Room> rooms) async {
    final batch = _db.batch();

    for (final project in projects) {
      batch.set(_projectsRef.doc(project.id), project.toFirestore());
    }

    for (final room in rooms) {
      batch.set(_roomsRef.doc(room.id), room.toFirestore());
    }

    await batch.commit();
  }
}

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/mapping_project_model.dart';

/// Service untuk handle local storage menggunakan SharedPreferences
class LocalStorageService {
  static const String _keyProjectIds = 'saved_projects';
  static const String _keyProjectPrefix = 'project_';
  static const String _keyCurrentProjectId = 'current_project_id';

  late SharedPreferences _prefs;
  bool _initialized = false;

  Future<void>? _initFuture;

  /// In-memory cache to avoid repeated JSON parsing
  final Map<String, MappingProject> _projectCache = {};

  /// Initialize SharedPreferences
  Future<void> init() async {
    if (_initFuture != null) return _initFuture!;

    _initFuture = _initImpl();
    return _initFuture!;
  }

  Future<void> _initImpl() async {
    if (!_initialized) {
      _prefs = await SharedPreferences.getInstance();
      _initialized = true;
    }
  }

  /// Ensure initialized
  void _ensureInitialized() {
    if (!_initialized) {
      throw Exception(
        'LocalStorageService not initialized. Call init() first.',
      );
    }
  }

  // ========== Project IDs Management ==========

  /// Get list of all saved project IDs
  Future<List<String>> getProjectIds() async {
    await init();
    final List<String>? ids = _prefs.getStringList(_keyProjectIds);
    return ids ?? [];
  }

  /// Save list of project IDs
  Future<bool> _saveProjectIds(List<String> ids) async {
    await init();
    return await _prefs.setStringList(_keyProjectIds, ids);
  }

  /// Add project ID to list
  Future<bool> addProjectId(String id) async {
    final ids = await getProjectIds();
    if (!ids.contains(id)) {
      ids.add(id);
      return await _saveProjectIds(ids);
    }
    return true;
  }

  /// Remove project ID from list
  Future<bool> removeProjectId(String id) async {
    final ids = await getProjectIds();
    ids.remove(id);
    return await _saveProjectIds(ids);
  }

  // ========== Project CRUD Operations ==========

  /// Save a project
  Future<bool> saveProject(MappingProject project) async {
    await init();

    // Update timestamp
    project = project.copyWith(updatedAt: DateTime.now());

    // Save project data
    final String key = '$_keyProjectPrefix${project.id}';
    final String jsonString = project.toJsonString();
    final bool saved = await _prefs.setString(key, jsonString);

    // Add to project IDs list
    if (saved) {
      await addProjectId(project.id);
      // Update cache
      _projectCache[project.id] = project;
    }

    return saved;
  }

  /// Load a project by ID
  Future<MappingProject?> loadProject(String id) async {
    await init();
    _ensureInitialized();

    // Check cache first
    if (_projectCache.containsKey(id)) {
      return _projectCache[id];
    }

    final String key = '$_keyProjectPrefix$id';
    final String? jsonString = _prefs.getString(key);

    if (jsonString == null) return null;

    try {
      final project = MappingProject.fromJsonString(jsonString);
      _projectCache[id] = project; // Populate cache
      return project;
    } catch (e) {
      debugPrint('Error loading project $id: $e');
      return null;
    }
  }

  /// Delete a project
  Future<bool> deleteProject(String id) async {
    await init();

    final String key = '$_keyProjectPrefix$id';
    final bool removed = await _prefs.remove(key);

    if (removed) {
      await removeProjectId(id);
      _projectCache.remove(id); // Invalidate cache

      // Check if deleted project is the current one
      final currentId = await getCurrentProjectId();
      if (currentId == id) {
        await clearCurrentProjectId();
      }
    }

    return removed;
  }

  /// Load all projects (full objects — use only when necessary)
  Future<List<MappingProject>> loadAllProjects() async {
    final ids = await getProjectIds();
    final List<MappingProject> projects = [];

    for (String id in ids) {
      final project = await loadProject(id);
      if (project != null) {
        projects.add(project);
      }
    }

    // Sort by updated date (newest first)
    projects.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    return projects;
  }

  /// Load lightweight metadata for all projects (for list display).
  /// Only parses id, name, updatedAt — skips heavy mapping arrays.
  Future<List<ProjectMetadata>> loadAllProjectsMetadata() async {
    await init();
    final ids = await getProjectIds();
    final List<ProjectMetadata> metas = [];

    for (String id in ids) {
      final String key = '$_keyProjectPrefix$id';
      final String? jsonString = _prefs.getString(key);
      if (jsonString == null) continue;

      try {
        final Map<String, dynamic> json =
            jsonDecode(jsonString) as Map<String, dynamic>;
        metas.add(ProjectMetadata.fromJson(json));
      } catch (e) {
        debugPrint('Error parsing metadata for $id: $e');
      }
    }

    metas.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return metas;
  }

  /// Delete all projects
  Future<void> deleteAllProjects() async {
    final ids = await getProjectIds();
    for (String id in ids) {
      final String key = '$_keyProjectPrefix$id';
      await _prefs.remove(key);
    }
    await _prefs.remove(_keyProjectIds);
    await clearCurrentProjectId();
    _projectCache.clear(); // Invalidate all cache
  }

  // ========== Current Project Management ==========

  /// Set current active project ID
  Future<bool> setCurrentProjectId(String id) async {
    await init();
    return await _prefs.setString(_keyCurrentProjectId, id);
  }

  /// Get current active project ID
  Future<String?> getCurrentProjectId() async {
    await init();
    return _prefs.getString(_keyCurrentProjectId);
  }

  /// Clear current project ID
  Future<bool> clearCurrentProjectId() async {
    await init();
    return await _prefs.remove(_keyCurrentProjectId);
  }

  // ========== Utility Methods ==========

  /// Clear all data (for testing or reset)
  Future<bool> clearAll() async {
    await init();
    _projectCache.clear();
    return await _prefs.clear();
  }

  /// Check if project exists
  Future<bool> projectExists(String id) async {
    final ids = await getProjectIds();
    return ids.contains(id);
  }

  /// Get total number of projects
  Future<int> getProjectCount() async {
    final ids = await getProjectIds();
    return ids.length;
  }
}

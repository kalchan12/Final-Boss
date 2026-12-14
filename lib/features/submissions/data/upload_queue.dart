import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/features/submissions/data/image_processor.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Metadata for a worksheet upload queued locally while offline.
class QueuedSubmission {
  const QueuedSubmission({
    required this.id,
    required this.imageHash,
    required this.queuedAtIso,
    this.subjectId,
    this.subjectName,
    this.note,
    this.workSource = WorkSource.schoolWorksheet,
    this.lastError,
  });

  final String id;
  final String imageHash;
  final String queuedAtIso;
  final String? subjectId;
  final String? subjectName;
  final String? note;
  final WorkSource workSource;
  final String? lastError;

  factory QueuedSubmission.fromJson(Map<String, dynamic> json) {
    return QueuedSubmission(
      id: json['id'] as String,
      imageHash: json['image_hash'] as String,
      queuedAtIso: json['queued_at'] as String,
      subjectId: json['subject_id'] as String?,
      subjectName: json['subject_name'] as String?,
      note: json['note'] as String?,
      workSource: WorkSource.parse(json['work_source'] as String?),
      lastError: json['last_error'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'image_hash': imageHash,
    'queued_at': queuedAtIso,
    'subject_id': subjectId,
    'subject_name': subjectName,
    'note': note,
    'work_source': workSource.apiValue,
    'last_error': lastError,
  };
}

/// Persists queued offline worksheet photos and metadata for retry.
abstract class UploadQueueStore {
  Future<List<QueuedSubmission>> loadQueue();

  Future<QueuedSubmission> enqueue({
    required ProcessedPhoto photo,
    String? subjectId,
    String? subjectName,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
    String? lastError,
  });

  Future<Uint8List?> readPhotoBytes(String queueId);

  Future<void> remove(String queueId);
}

/// File-system + SharedPreferences backed [UploadQueueStore].
class LocalUploadQueueStore implements UploadQueueStore {
  static const String _prefsKey = 'upload_queue_v1';

  Future<Directory> _queueDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/upload_queue');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> _saveList(List<QueuedSubmission> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode([for (final item in items) item.toJson()]),
    );
  }

  @override
  Future<List<QueuedSubmission>> loadQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .cast<Map<String, dynamic>>()
          .map(QueuedSubmission.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<QueuedSubmission> enqueue({
    required ProcessedPhoto photo,
    String? subjectId,
    String? subjectName,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
    String? lastError,
  }) async {
    final id = DateHelpers.generateUuidV4();
    final dir = await _queueDir();
    final file = File('${dir.path}/$id.jpg');
    await file.writeAsBytes(photo.bytes, flush: true);

    final entry = QueuedSubmission(
      id: id,
      imageHash: photo.sha256Hex,
      queuedAtIso: DateTime.now().toUtc().toIso8601String(),
      subjectId: subjectId,
      subjectName: subjectName,
      note: note,
      workSource: workSource,
      lastError: lastError,
    );

    final current = await loadQueue();
    await _saveList([...current, entry]);
    return entry;
  }

  @override
  Future<Uint8List?> readPhotoBytes(String queueId) async {
    try {
      final dir = await _queueDir();
      final file = File('${dir.path}/$queueId.jpg');
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> remove(String queueId) async {
    try {
      final dir = await _queueDir();
      final file = File('${dir.path}/$queueId.jpg');
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}

    final current = await loadQueue();
    await _saveList(current.where((e) => e.id != queueId).toList());
  }
}

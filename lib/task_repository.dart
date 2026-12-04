import 'package:cloud_firestore/cloud_firestore.dart';

class Task {
  const Task({required this.id, required this.title, this.pending = false});
  final String id;
  final String title;
  final bool pending;
}

abstract class TaskRepository {
  Stream<List<Task>> watchTasks();
  Future<void> addTask(String title);
  Future<void> editTask(String id, String title);
  Future<void> deleteTask(String id);
}

class FirestoreTaskRepository implements TaskRepository {
  FirestoreTaskRepository(String userId, {FirebaseFirestore? firestore})
    : _tasks = (firestore ?? FirebaseFirestore.instance)
          .collection('users')
          .doc(userId)
          .collection('tasks');

  final CollectionReference<Map<String, dynamic>> _tasks;

  @override
  Stream<List<Task>> watchTasks() => _tasks
      .orderBy('createdAt', descending: true)
      .snapshots(includeMetadataChanges: true)
      .map(
        (snapshot) => snapshot.docs
            .map(
              (doc) => Task(
                id: doc.id,
                title: doc.data()['title'] as String,
                pending: doc.metadata.hasPendingWrites,
              ),
            )
            .toList(),
      );

  @override
  Future<void> addTask(String title) async {
    await _tasks.add({
      'title': _validTitle(title),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> editTask(String id, String title) => _tasks.doc(id).update({
    'title': _validTitle(title),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> deleteTask(String id) => _tasks.doc(id).delete();

  String _validTitle(String value) {
    final title = value.trim();
    if (title.isEmpty || title.length > 120) {
      throw ArgumentError('A task must contain 1–120 characters.');
    }
    return title;
  }
}

String taskErrorMessage(Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' => 'Access was denied. Publish the project’s Firestore rules and try again.',
      'operation-not-allowed' || 'admin-restricted-operation' =>
        'Enable Anonymous sign-in in Firebase Authentication, then try again.',
      'network-request-failed' ||
      'unavailable' => 'Check your internet connection and try again.',
      'not-found' =>
        'This task no longer exists. Refresh the list and try again.',
      _ =>
        'Firebase could not complete the request (${error.code}). Please try again.',
    };
  }
  if (error is UnsupportedError) {
    return 'Firebase is configured for Android. Run this app on an Android device or emulator.';
  }
  return 'Something went wrong. Please try again.';
}

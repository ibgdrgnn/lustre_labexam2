import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lustre_labexam2/main.dart';
import 'package:lustre_labexam2/task_repository.dart';

class MemoryTaskRepository implements TaskRepository {
  final changes = StreamController<List<Task>>.broadcast();
  final tasks = <Task>[];
  Object? failure;
  Completer<void>? pendingSave;
  int additions = 0;

  @override
  Stream<List<Task>> watchTasks() async* {
    yield List.of(tasks);
    yield* changes.stream;
  }

  void emit() => changes.add(List.of(tasks));

  @override
  Future<void> addTask(String title) async {
    additions++;
    if (pendingSave != null) await pendingSave!.future;
    if (failure != null) throw failure!;
    tasks.add(Task(id: '$additions', title: title));
    emit();
  }

  @override
  Future<void> editTask(String id, String title) async {
    if (failure != null) throw failure!;
    final index = tasks.indexWhere((task) => task.id == id);
    tasks[index] = Task(id: id, title: title);
    emit();
  }

  @override
  Future<void> deleteTask(String id) async {
    if (failure != null) throw failure!;
    tasks.removeWhere((task) => task.id == id);
    emit();
  }
}

void main() {
  late MemoryTaskRepository repository;
  setUp(() => repository = MemoryTaskRepository());
  tearDown(() => repository.changes.close());

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(600, 1000),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MyApp(repository: repository));
    await tester.pumpAndSettle();
  }

  testWidgets('Empty input is rejected; a trimmed task appears after saving', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('A fresh start'), findsOneWidget);
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter a task name.'), findsOneWidget);
    expect(repository.additions, 0);
    await tester.enterText(
      find.byKey(const Key('task-title')),
      '  Finish my assignment  ',
    );
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();
    expect(repository.tasks.single.title, 'Finish my assignment');
    expect(find.text('Finish my assignment'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets(
    'Editing preloads text, updates the same task, and clears the form',
    (tester) async {
      repository.tasks.add(const Task(id: 'existing', title: 'Original task'));
      await open(tester);
      await tester.tap(find.byTooltip('Edit task'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        'Original task',
      );
      await tester.enterText(
        find.byKey(const Key('task-title')),
        'Updated task',
      );
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(repository.tasks.single.id, 'existing');
      expect(repository.tasks.single.title, 'Updated task');
      expect(find.text('Original task'), findsNothing);
      expect(find.text('Add task'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField))
            .controller!
            .text,
        isEmpty,
      );
    },
  );

  testWidgets('Delete requires confirmation and cancel keeps the task', (
    tester,
  ) async {
    repository.tasks.add(
      const Task(id: 'existing', title: 'Keep until confirmed'),
    );
    await open(tester);
    await tester.tap(find.byTooltip('Delete task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.tasks, hasLength(1));
    await tester.tap(find.byTooltip('Delete task'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(repository.tasks, isEmpty);
    expect(find.text('A fresh start'), findsOneWidget);
  });

  testWidgets('Save failures preserve the input and permit retry', (
    tester,
  ) async {
    repository.failure = FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );
    await open(tester);
    await tester.enterText(
      find.byKey(const Key('task-title')),
      'Keep my draft',
    );
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();
    expect(repository.tasks, isEmpty);
    expect(find.textContaining('Access was denied.'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
      'Keep my draft',
    );
    repository.failure = null;
    await tester.tap(find.text('Add task'));
    await tester.pumpAndSettle();
    expect(repository.tasks.single.title, 'Keep my draft');
  });

  testWidgets('Pending save disables repeat submission', (tester) async {
    repository.pendingSave = Completer<void>();
    await open(tester);
    await tester.enterText(find.byKey(const Key('task-title')), 'Save once');
    await tester.tap(find.text('Add task'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('My tasks'), findsOneWidget);
    expect(find.text('Add task'), findsNothing);
    await tester.tap(find.byType(CircularProgressIndicator));
    await tester.pump();
    expect(repository.additions, 1);
    repository.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(repository.tasks, hasLength(1));
  });

  testWidgets('Narrow screen handles long task titles without overflow', (
    tester,
  ) async {
    repository.tasks.add(
      Task(id: 'long', title: List.filled(12, 'Long task').join(' ')),
    );
    await open(tester, size: const Size(320, 700));
    await tester.scrollUntilVisible(
      find.byTooltip('Edit task'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });
}

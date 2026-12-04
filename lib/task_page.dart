import 'package:material_ui/material_ui.dart';

import 'task_repository.dart';

class TaskPage extends StatefulWidget {
  const TaskPage({
    super.key,
    required this.repository,
    this.startupError,
    this.retryStartup,
  });
  final TaskRepository? repository;
  final Object? startupError;
  final VoidCallback? retryStartup;
  @override
  State<TaskPage> createState() => _TaskPageState();
}

class _TaskPageState extends State<TaskPage> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _focus = FocusNode();
  late Stream<List<Task>>? _tasks = widget.repository?.watchTasks();
  Task? _editing;
  bool _saving = false;
  final Set<String> _deleting = {};

  @override
  void didUpdateWidget(TaskPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _tasks = widget.repository?.watchTasks();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _clearEditor() {
    _formKey.currentState?.reset();
    _title.clear();
    setState(() => _editing = null);
    _focus.unfocus();
  }

  Future<void> _save() async {
    final repository = widget.repository;
    if (repository == null || _saving || !_formKey.currentState!.validate()) {
      return;
    }
    final editing = _editing;
    final title = _title.text.trim();
    setState(() => _saving = true);
    try {
      if (editing == null) {
        await repository.addTask(title);
      } else {
        await repository.editTask(editing.id, title);
      }
      if (!mounted) return;
      _clearEditor();
      _message(editing == null ? 'Task added.' : 'Task updated.');
    } catch (error) {
      _message(taskErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(Task task) async {
    final repository = widget.repository;
    if (repository == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('“${task.title}” will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting.add(task.id));
    try {
      await repository.deleteTask(task.id);
      if (!mounted) return;
      if (_editing?.id == task.id) _clearEditor();
      _message('Task deleted.');
    } catch (error) {
      _message(taskErrorMessage(error));
    } finally {
      if (mounted) setState(() => _deleting.remove(task.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Labexam2_Lustre',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'My tasks',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'A little focus. A lot of progress.',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 28),
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  _editing == null
                                      ? 'What’s on your list?'
                                      : 'Edit your task',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  key: const Key('task-title'),
                                  controller: _title,
                                  focusNode: _focus,
                                  enabled: !_saving,
                                  maxLength: 120,
                                  minLines: 1,
                                  maxLines: 3,
                                  textInputAction: TextInputAction.done,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: const InputDecoration(
                                    labelText: 'Task name',
                                    hintText: 'Finish Home Chores',
                                  ),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? 'Please enter a task name.'
                                      : null,
                                  onFieldSubmitted: (_) => _save(),
                                ),
                                const SizedBox(height: 8),
                                FilledButton.icon(
                                  onPressed:
                                      _saving || widget.repository == null
                                      ? null
                                      : _save,
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                  ),
                                  icon: _saving
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Icon(
                                          _editing == null
                                              ? Icons.add_rounded
                                              : Icons.check_rounded,
                                        ),
                                  label: Text(
                                    _saving
                                        ? 'Saving…'
                                        : _editing == null
                                        ? 'Add task'
                                        : 'Save changes',
                                  ),
                                ),
                                if (_editing != null)
                                  TextButton(
                                    onPressed: _saving ? null : _clearEditor,
                                    child: const Text('Cancel editing'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'YOUR TASKS',
                          style: theme.textTheme.labelLarge?.copyWith(
                            letterSpacing: 2,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                StreamBuilder<List<Task>>(
                  stream: _tasks,
                  builder: (context, snapshot) {
                    final error = widget.startupError ?? snapshot.error;
                    if (error != null) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              const Icon(Icons.cloud_off_rounded, size: 40),
                              const SizedBox(height: 12),
                              Text(
                                taskErrorMessage(error),
                                textAlign: TextAlign.center,
                              ),
                              TextButton.icon(
                                onPressed: widget.repository == null
                                    ? widget.retryStartup
                                    : () => setState(
                                        () => _tasks = widget.repository
                                            ?.watchTasks(),
                                      ),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 8,
                          ),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                semanticsLabel: 'Loading tasks',
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                    final tasks = snapshot.data!;
                    if (tasks.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 40,
                          ),
                          child: Column(
                            children: [
                              Icon(
                                Icons.playlist_add_rounded,
                                size: 64,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'A fresh start',
                                style: theme.textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Add your first task above. Your list will appear here.',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return SliverPadding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                      sliver: SliverList.builder(
                        itemCount: tasks.length,
                        itemBuilder: (context, index) {
                          final task = tasks[index];
                          final busy =
                              _saving ||
                              _deleting.contains(task.id) ||
                              task.pending;
                          return Card(
                            key: ValueKey(task.id),
                            margin: const EdgeInsets.only(bottom: 12),
                            elevation: 0,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: BorderSide(
                                color: theme.colorScheme.outlineVariant,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 8, 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.notes_rounded,
                                        color: theme.colorScheme.primary,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          task.title,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      if (task.pending)
                                        const Expanded(child: Text('Syncing…')),
                                      IconButton(
                                        tooltip: 'Edit task',
                                        onPressed: busy
                                            ? null
                                            : () {
                                                setState(() => _editing = task);
                                                _formKey.currentState?.reset();
                                                _title.text = task.title;
                                                _focus.requestFocus();
                                                Scrollable.ensureVisible(
                                                  _formKey.currentContext!,
                                                  duration: const Duration(
                                                    milliseconds: 250,
                                                  ),
                                                );
                                              },
                                        icon: const Icon(Icons.edit_outlined),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete task',
                                        onPressed: busy
                                            ? null
                                            : () => _delete(task),
                                        color: theme.colorScheme.error,
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

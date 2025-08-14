import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Icons, Material, MaterialType;

// 4分類
enum TaskStatus { todo, doing, done, cancelled }

// タスクモデル（最小）
class Task {
  final String id;
  String title;
  TaskStatus status;
  Task({required this.id, required this.title, required this.status});
}

void main() => runApp(const KanbanApp());

// アプリ（Cupertino）
class KanbanApp extends StatelessWidget {
  const KanbanApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const CupertinoApp(
      debugShowCheckedModeBanner: false,
      home: KanbanHomePage(),
    );
  }
}

// かんばん画面
class KanbanHomePage extends StatefulWidget {
  const KanbanHomePage({super.key});
  @override
  State<KanbanHomePage> createState() => _KanbanHomePageState();
}

class _KanbanHomePageState extends State<KanbanHomePage> {
  final List<Task> _tasks = [
    Task(id: '1', title: '仕様メモ作成', status: TaskStatus.todo),
    Task(id: '2', title: 'UIラフ案', status: TaskStatus.doing),
    Task(id: '3', title: 'ドラッグ&ドロップ試作', status: TaskStatus.todo),
    Task(id: '4', title: 'レビュー', status: TaskStatus.done),
  ];

  void _addTask(String title) {
    setState(() {
      _tasks.add(Task(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        status: TaskStatus.todo,
      ));
    });
  }

  List<Task> _tasksByStatus(TaskStatus s) =>
      _tasks.where((t) => t.status == s).toList();

  void _moveTaskTo(Task task, TaskStatus newStatus) {
    setState(() {
      task.status = newStatus;
    });
  }

  String _labelOf(TaskStatus s) {
    switch (s) {
      case TaskStatus.todo:
        return '未着手';
      case TaskStatus.doing:
        return '進行中';
      case TaskStatus.done:
        return '完了';
      case TaskStatus.cancelled:
        return '中止';
    }
  }

  String _emojiOf(TaskStatus s) {
    switch (s) {
      case TaskStatus.todo:
        return '📝';
      case TaskStatus.doing:
        return '🚧';
      case TaskStatus.done:
        return '✅';
      case TaskStatus.cancelled:
        return '⛔';
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('かんばんTODO'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: () => _showAddTaskSheet(context),
          child: const Icon(CupertinoIcons.add),
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              for (final status in TaskStatus.values) ...[
                _KanbanColumn(
                  title: '${_emojiOf(status)}  ${_labelOf(status)}',
                  child: DragTarget<Task>(
                    onWillAcceptWithDetails: (_) => true,
                    onAcceptWithDetails: (details) {
                      _moveTaskTo(details.data, status);
                    },
                    builder: (context, candidateData, rejectedData) {
                      final isActive = candidateData.isNotEmpty;
                      final bg = isActive
                          ? CupertinoColors.systemGrey6
                          : CupertinoColors.systemGroupedBackground;
                      final list = _tasksByStatus(status);
                      return Container(
                        width: 320,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: list.isEmpty
                            ? const Padding(
                          padding: EdgeInsets.all(12.0),
                          child: Text(
                            'タスクなし\n（長押しで他カラムからドラッグ可能）',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: CupertinoColors.inactiveGray),
                          ),
                        )
                            : SizedBox(
                          height: MediaQuery.of(context).size.height - 180,
                          child: ListView.builder(
                            itemCount: list.length,
                            itemBuilder: (context, index) {
                              final task = list[index];
                              return LongPressDraggable<Task>(
                                data: task,
                                rootOverlay:
                                true, // ルートOverlay基準→位置ズレ対策
                                dragAnchorStrategy:
                                pointerDragAnchorStrategy, // 指の直下を基準
                                axis: Axis
                                    .horizontal, // 横方向に限定（スクロールとの競合低減）
                                feedback: Material(
                                  type: MaterialType.transparency,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                        maxWidth: 320),
                                    child: _TaskCard(
                                        task: task, dragging: true),
                                  ),
                                ),
                                childWhenDragging: Opacity(
                                  opacity: 0.3,
                                  child: _TaskCard(task: task),
                                ),
                                child: _TaskCard(task: task),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (status != TaskStatus.values.last)
                  const SizedBox(width: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showAddTaskSheet(BuildContext context) {
    final controller = TextEditingController();
    showCupertinoModalPopup(
      context: context,
      builder: (_) => CupertinoActionSheet(
        title: const Text('新規タスク'),
        message: CupertinoTextField(
          controller: controller,
          placeholder: 'タスク名を入力',
          autofocus: true,
        ),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                _addTask(controller.text.trim());
                Navigator.of(context).pop();
              }
            },
            child: const Text('追加'),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('キャンセル'),
        ),
      ),
    );
  }
}

// カラム枠
class _KanbanColumn extends StatelessWidget {
  final String title;
  final Widget child;
  const _KanbanColumn({required this.title, required this.child});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 6),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: CupertinoColors.label,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

// タスクカード
class _TaskCard extends StatelessWidget {
  final Task task;
  final bool dragging;
  const _TaskCard({required this.task, this.dragging = false});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: CupertinoColors.systemBackground
            .withOpacity(dragging ? 0.9 : 1.0),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          if (!dragging)
            BoxShadow(
              color: CupertinoColors.systemGrey.withOpacity(0.2),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
        border: Border.all(
          color: CupertinoColors.separator,
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          const Icon(CupertinoIcons.square_list,
              size: 18, color: CupertinoColors.activeBlue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              task.title,
              style: const TextStyle(fontSize: 16),
            ),
          ),
          const Icon(Icons.drag_indicator,
              size: 18, color: CupertinoColors.systemGrey),
        ],
      ),
    );
  }
}

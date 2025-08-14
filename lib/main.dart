import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show Icons, Material, MaterialType;

// -------------------------------
// タスクの状態（4分類）をenumで定義
// -------------------------------
enum TaskStatus { todo, doing, done, cancelled }

// -------------------------------
// タスクのデータモデル（最小）
// 実運用ではidはUUIDなどにし、メモや期限など項目追加可
// -------------------------------
class Task {
  final String id;
  String title;
  TaskStatus status;

  Task({
    required this.id,
    required this.title,
    required this.status,
  });
}

void main() {
  runApp(const KanbanApp());
}

// -----------------------------------------
// CupertinoApp でHIG寄りの見た目に
// -----------------------------------------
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

// -----------------------------------------
// ホーム画面：4カラムのかんばん
// -----------------------------------------
class KanbanHomePage extends StatefulWidget {
  const KanbanHomePage({super.key});

  @override
  State<KanbanHomePage> createState() => _KanbanHomePageState();
}

class _KanbanHomePageState extends State<KanbanHomePage> {
  // デモ用の初期タスク
  final List<Task> _tasks = [
    Task(id: '1', title: '仕様メモ作成', status: TaskStatus.todo),
    Task(id: '2', title: 'UIラフ案', status: TaskStatus.doing),
    Task(id: '3', title: 'ドラッグ&ドロップ試作', status: TaskStatus.todo),
    Task(id: '4', title: 'レビュー', status: TaskStatus.done),
  ];

  // 新規タスクの追加
  void _addTask(String title) {
    setState(() {
      _tasks.add(Task(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        status: TaskStatus.todo, // まずは未着手に入れる
      ));
    });
  }

  // 指定ステータスのタスクリストを取得
  List<Task> _tasksByStatus(TaskStatus s) =>
      _tasks.where((t) => t.status == s).toList();

  // タスクのステータス変更（DnDで呼ばれる）
  void _moveTaskTo(Task task, TaskStatus newStatus) {
    setState(() {
      task.status = newStatus;
    });
  }

  // カラムのラベルと絵文字（見やすさ重視）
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
    // 4カラムを横スクロール可能なRowに並べる
    // タブレット横向きなら全カラムが1画面に入ることも多いですが、
    // 端末差を考慮してSingleChildScrollViewで水平スクロール対応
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
                          onWillAcceptWithDetails: (details) {
                            // details.data にドラッグ中データ（Task）が入っています
                            return true; // 必要なら details を見て受け入れ可否を分岐
                          },
                          onAcceptWithDetails: (details) {
                            final task = details.data; // Task
                            _moveTaskTo(task, status);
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
                                style: TextStyle(color: CupertinoColors.inactiveGray),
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
                                    dragAnchorStrategy: pointerDragAnchorStrategy, // 指の直下にフィードバックを出す
                                    axis: Axis.horizontal,                         // 横方向だけ動かす（カラム間DnD向け）
                                    delay: const Duration(milliseconds: 150),      // 長押し待ちを短く（好みに応じて）

                                    feedback: Material(
                                      type: MaterialType.transparency, // Overlay上で表示するので包んでおくと無難
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 320),
                                        child: _TaskCard(task: task, dragging: true),
                                      ),
                                    ),
                                    childWhenDragging: Opacity(
                                      opacity: 0.3,
                                      child: _TaskCard(task: task),
                                    ),
                                    child: _TaskCard(task: task),

                                    // デバッグ用（一旦入れて挙動を見る）
                                    onDragStarted: () => debugPrint('drag started: ${task.id}'),
                                    onDragUpdate: (d) => debugPrint('drag update: ${d.globalPosition}'),
                                    onDragEnd: (d) => debugPrint('drag end: ${d.velocity}'),
                                  );
                                },
                              ),
                            ),
                          );
                        },
                        // ②でここに新しいコールバックを足します
                      ),
                    ),
                    if (status != TaskStatus.values.last) const SizedBox(width: 12),
                  ],
                ],

          ),
        ),
      ),
    );
  }

  // 新規タスク追加のシート（CupertinoActionSheetより、ここではシンプルなモーダル）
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

// -----------------------------------------
// 見出し+中身を縦に並べるカラムの枠
// -----------------------------------------
class _KanbanColumn extends StatelessWidget {
  final String title;
  final Widget child;
  const _KanbanColumn({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // セクション見出し（iOSっぽく小さめ太字）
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

// -----------------------------------------
// タスクカード（Cupertinoスタイルの角丸カード）
// -----------------------------------------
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
        color: CupertinoColors.systemBackground.withOpacity(dragging ? 0.9 : 1.0),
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
          const Icon(CupertinoIcons.square_list, size: 18, color: CupertinoColors.activeBlue),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              task.title,
              style: const TextStyle(fontSize: 16),
            ),
          ),
          // 右端に軽いハンドル表現（見た目だけ）
          const Icon(Icons.drag_indicator, size: 18, color: CupertinoColors.systemGrey),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 訪問記録一覧画面
class VisitRecordListPage extends StatelessWidget {
  const VisitRecordListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('訪問記録'),
        centerTitle: true,
      ),
      body: const Center(
        child: Text(
          '訪問記録一覧画面\n（訪問記録リストをここに表示）',
          textAlign: TextAlign.center,
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_visit_record_list',
        onPressed: () {
          context.push('/visit-records/new');
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings_provider.dart';

class ServiceCustomizationPage extends ConsumerStatefulWidget {
  const ServiceCustomizationPage({super.key});

  @override
  ConsumerState<ServiceCustomizationPage> createState() => _ServiceCustomizationPageState();
}

class _ServiceCustomizationPageState extends ConsumerState<ServiceCustomizationPage> {
  final _addBodyCareCtrl = TextEditingController();
  final _addLifeAssistCtrl = TextEditingController();

  @override
  void dispose() {
    _addBodyCareCtrl.dispose();
    _addLifeAssistCtrl.dispose();
    super.dispose();
  }

  void _addBodyCare(WidgetRef ref, List<String> current) {
    final val = _addBodyCareCtrl.text.trim();
    if (val.isEmpty || current.contains(val)) return;
    ref.read(settingsProvider.notifier).updateBodyCareServices([...current, val]);
    _addBodyCareCtrl.clear();
  }

  Future<void> _removeBodyCare(WidgetRef ref, BuildContext context, List<String> current, String target) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('項目の削除'),
        content: Text('「$target」を削除してもよろしいですか？\n※すでに登録済みの過去の記録からは消えません。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('キャンセル')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('削除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final mutated = List<String>.from(current)..remove(target);
      ref.read(settingsProvider.notifier).updateBodyCareServices(mutated);
    }
  }

  void _addLifeAssist(WidgetRef ref, List<String> current) {
    final val = _addLifeAssistCtrl.text.trim();
    if (val.isEmpty || current.contains(val)) return;
    ref.read(settingsProvider.notifier).updateLifeAssistanceServices([...current, val]);
    _addLifeAssistCtrl.clear();
  }

  Future<void> _removeLifeAssist(WidgetRef ref, BuildContext context, List<String> current, String target) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('項目の削除'),
        content: Text('「$target」を削除してもよろしいですか？\n※すでに登録済みの過去の記録からは消えません。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('キャンセル')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('削除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final mutated = List<String>.from(current)..remove(target);
      ref.read(settingsProvider.notifier).updateLifeAssistanceServices(mutated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('サービス項目のカスタマイズ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blueGrey),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('ここで追加した項目は、訪問記録を作成する際に独自の選択肢として選べるようになります。不要な項目はタップして削除できます。'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            
            // 身体介護
            Text('身体介護の項目', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: settings.bodyCareServices.map((svc) {
                return InputChip(
                  label: Text(svc),
                  onDeleted: () => _removeBodyCare(ref, context, settings.bodyCareServices, svc),
                  deleteIcon: const Icon(Icons.close, size: 18),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _addBodyCareCtrl,
                    decoration: const InputDecoration(
                      labelText: '新しい身体介護の項目',
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _addBodyCare(ref, settings.bodyCareServices),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => _addBodyCare(ref, settings.bodyCareServices),
                  icon: const Icon(Icons.add),
                  label: const Text('追加'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 48),

            // 生活援助
            Text('生活援助の項目', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: settings.lifeAssistanceServices.map((svc) {
                return InputChip(
                  label: Text(svc),
                  onDeleted: () => _removeLifeAssist(ref, context, settings.lifeAssistanceServices, svc),
                  deleteIcon: const Icon(Icons.close, size: 18),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _addLifeAssistCtrl,
                    decoration: const InputDecoration(
                      labelText: '新しい生活援助の項目',
                      border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _addLifeAssist(ref, settings.lifeAssistanceServices),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: () => _addLifeAssist(ref, settings.lifeAssistanceServices),
                  icon: const Icon(Icons.add),
                  label: const Text('追加'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

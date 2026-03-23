import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/agency_provider.dart';

class AgencyListPage extends ConsumerWidget {
  const AgencyListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agenciesAsync = ref.watch(agencyNotifierProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('事業所の管理', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: agenciesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('エラー: $err')),
        data: (agencies) {
          if (agencies.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.business, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  const Text('事業所が登録されていません', style: TextStyle(color: Colors.grey, fontSize: 16)),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: agencies.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final agency = agencies[index];
              final color = _parseColor(agency.colorHex) ?? theme.colorScheme.primary;

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: color.withValues(alpha: 0.2),
                  child: Icon(Icons.business, color: color),
                ),
                title: Text(agency.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(agency.phone?.isNotEmpty == true ? agency.phone! : '電話番号未設定'),
                trailing: const Icon(Icons.edit, size: 20, color: Colors.grey),
                onTap: () {
                  context.go('/settings/agencies/${agency.id}/edit');
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.go('/settings/agencies/new');
        },
        icon: const Icon(Icons.add),
        label: const Text('事業所を追加'),
      ),
    );
  }

  Color? _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return null;
    try {
      final clean = hex.replaceFirst('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return null;
    }
  }
}

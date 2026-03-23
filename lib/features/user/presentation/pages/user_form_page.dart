import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/user_model.dart';
import '../providers/user_provider.dart';
import '../../../agency/data/models/agency.dart';
import '../../../agency/presentation/providers/agency_provider.dart';
import '../../../../shared/widgets/premium_upsell_dialog.dart';

/// 利用者 新規登録 / 編集フォーム画面
class UserFormPage extends ConsumerStatefulWidget {
  const UserFormPage({super.key, this.userId});

  /// nullなら新規登録、非nullなら編集モード
  final int? userId;

  @override
  ConsumerState<UserFormPage> createState() => _UserFormPageState();
}

class _UserFormPageState extends ConsumerState<UserFormPage> {
  final _formKey = GlobalKey<FormState>();

  // テキストコントローラー
  late final TextEditingController _nameCtrl;
  late final TextEditingController _nameKanaCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _noteCtrl;

  DateTime? _birthDate;
  int? _selectedAgencyId;
  bool _isLoading = false;
  UserModel? _originalUser;

  bool get isEditing => widget.userId != null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _nameKanaCtrl = TextEditingController();
    _addressCtrl = TextEditingController();
    _noteCtrl = TextEditingController();

    // 編集モードの場合、既存データをロード
    if (isEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadUser());
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _nameKanaCtrl.dispose();
    _addressCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    final users = ref.read(usersProvider).valueOrNull ?? [];
    final user = users.firstWhere(
      (u) => u.id == widget.userId,
      orElse: () => throw Exception('User not found'),
    );
    setState(() {
      _originalUser = user;
      _nameCtrl.text = user.name;
      _nameKanaCtrl.text = user.nameKana ?? '';
      _addressCtrl.text = user.address ?? '';
      _noteCtrl.text = user.note ?? '';
      _selectedAgencyId = user.agencyId;
      if (user.birthDate != null) {
        _birthDate = DateTime.tryParse(user.birthDate!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final agenciesAsync = ref.watch(agencyNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEditing ? '利用者を編集' : '利用者を追加',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: '削除',
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ─── 氏名（必須）───
            _SectionLabel(label: '氏名', isRequired: true),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameCtrl,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 17),
              decoration: const InputDecoration(
                hintText: '例：山田 太郎',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? '氏名を入力してください' : null,
            ),
            const SizedBox(height: 20),

            // ─── ふりがな ───
            _SectionLabel(label: 'ふりがな'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameKanaCtrl,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 17),
              decoration: const InputDecoration(
                hintText: '例：やまだ たろう',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            // ─── 生年月日 ───
            _SectionLabel(label: '生年月日'),
            const SizedBox(height: 8),
            _BirthDatePicker(
              selectedDate: _birthDate,
              onChanged: (d) => setState(() => _birthDate = d),
            ),
            const SizedBox(height: 20),

            // ─── 住所 ───
            _SectionLabel(label: '住所'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _addressCtrl,
              textInputAction: TextInputAction.next,
              style: const TextStyle(fontSize: 17),
              decoration: const InputDecoration(
                hintText: '例：東京都新宿区…',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            // ─── 担当事業所 ───
            _SectionLabel(label: '担当事業所'),
            const SizedBox(height: 8),
            agenciesAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (_, __) =>
                  const Text('事業所の読み込みに失敗しました', style: TextStyle(color: Colors.red)),
              data: (agencies) => _AgencySelector(
                agencies: agencies,
                selectedId: _selectedAgencyId,
                onChanged: (id) => setState(() => _selectedAgencyId = id),
              ),
            ),
            const SizedBox(height: 20),

            // ─── 申し送りメモ ───
            _SectionLabel(label: '申し送りメモ'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _noteCtrl,
              maxLines: 4,
              style: const TextStyle(fontSize: 16),
              decoration: const InputDecoration(
                hintText: 'アレルギー・注意事項など',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 40),

            // ─── 保存ボタン ───
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _isLoading ? null : _save,
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        isEditing ? '変更を保存' : '登録する',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final now = DateTime.now().toIso8601String();
      final user = UserModel(
        id: _originalUser?.id,
        name: _nameCtrl.text.trim(),
        nameKana: _nameKanaCtrl.text.trim().isEmpty
            ? null
            : _nameKanaCtrl.text.trim(),
        birthDate: _birthDate?.toIso8601String(),
        address: _addressCtrl.text.trim().isEmpty
            ? null
            : _addressCtrl.text.trim(),
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        agencyId: _selectedAgencyId,
        createdAt: _originalUser?.createdAt ?? now,
      );

      if (isEditing) {
        await ref.read(usersProvider.notifier).updateUser(user);
        if (mounted) context.pop();
      } else {
        final added = await ref.read(usersProvider.notifier).addUser(
          user,
          onLimitReached: () async {
            if (mounted) {
              await showDialog<void>(
                context: context,
                builder: (_) => const PremiumUpsellDialog(),
              );
            }
          },
        );
        if (added && mounted) context.pop();
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('利用者を削除'),
        content: Text(
          '「${_originalUser?.name}」を削除しますか？\n関連する訪問記録・スケジュールもすべて削除されます。',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('削除'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(usersProvider.notifier).deleteUser(widget.userId!);
      if (mounted) context.go('/users');
    }
  }
}

// ─────────────────────────────────────────
// 共通ウィジェット
// ─────────────────────────────────────────

/// セクションラベル
class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, this.isRequired = false});
  final String label;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        if (isRequired) ...[
          const SizedBox(width: 4),
          Text(
            '必須',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.error,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ],
    );
  }
}

/// 生年月日ピッカー
class _BirthDatePicker extends StatelessWidget {
  const _BirthDatePicker({required this.selectedDate, required this.onChanged});
  final DateTime? selectedDate;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    final label = selectedDate != null
        ? '${selectedDate!.year}年${selectedDate!.month}月${selectedDate!.day}日'
        : '選択してください';
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      icon: const Icon(Icons.calendar_today_outlined, size: 20),
      label: Text(label, style: const TextStyle(fontSize: 16)),
      onPressed: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: selectedDate ?? DateTime(1950),
          firstDate: DateTime(1900),
          lastDate: DateTime.now(),
          locale: const Locale('ja', 'JP'),
        );
        onChanged(picked);
      },
    );
  }
}

/// 担当事業所セレクター
class _AgencySelector extends StatelessWidget {
  const _AgencySelector({
    required this.agencies,
    required this.selectedId,
    required this.onChanged,
  });
  final List<Agency> agencies;
  final int? selectedId;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    if (agencies.isEmpty) {
      return OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        icon: const Icon(Icons.business_outlined),
        label: const Text('事業所が登録されていません', style: TextStyle(fontSize: 16)),
        onPressed: () => context.push('/settings'),
      );
    }

    return DropdownButtonFormField<int?>(
      initialValue: selectedId,
      isExpanded: true,
      decoration: const InputDecoration(border: OutlineInputBorder()),
      hint: const Text('事業所を選択', style: TextStyle(fontSize: 16)),
      style: const TextStyle(fontSize: 16, color: Colors.black87),
      items: [
        const DropdownMenuItem<int?>(
          value: null,
          child: Text('なし', style: TextStyle(fontSize: 16)),
        ),
        ...agencies.map((a) {
          final color = _parseColor(a.colorHex) ?? Colors.grey;
          return DropdownMenuItem<int?>(
            value: a.id,
            child: Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Text(a.name, style: const TextStyle(fontSize: 16)),
              ],
            ),
          );
        }),
      ],
      onChanged: onChanged,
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

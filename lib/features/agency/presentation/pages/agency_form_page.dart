import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

import '../providers/agency_provider.dart';
import '../../data/models/agency.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../settings/presentation/providers/settings_provider.dart';

class AgencyFormPage extends ConsumerStatefulWidget {
  const AgencyFormPage({super.key, this.agencyId});
  final int? agencyId;

  @override
  ConsumerState<AgencyFormPage> createState() => _AgencyFormPageState();
}

class _AgencyFormPageState extends ConsumerState<AgencyFormPage> {
  final _formKey = GlobalKey<FormState>();
  
  String _name = '';
  String _phone = '';
  String _note = '';
  int _hourlyWage = 0;
  Color _selectedColor = Colors.teal;

  bool _isInit = false;
  Agency? _editTarget;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit && widget.agencyId != null) {
      final asyncAgencies = ref.read(agencyNotifierProvider);
      if (asyncAgencies.hasValue) {
        _editTarget = asyncAgencies.value!.where((a) => a.id == widget.agencyId).firstOrNull;
        if (_editTarget != null) {
          _name = _editTarget!.name;
          _phone = _editTarget!.phone ?? '';
          _note = _editTarget!.note ?? '';
          _selectedColor = _parseColor(_editTarget!.colorHex) ?? Colors.teal;
          
          // 設定から時給を読み込む
          final settings = ref.read(settingsProvider);
          _hourlyWage = settings.agencyHourlyWages[_editTarget!.id] ?? 0;
        }
      }
      _isInit = true;
    }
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

  String _colorToHex(Color color) {
    return '#${color.value.toRadixString(16).substring(2, 8).toUpperCase()}';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    final notifier = ref.read(agencyNotifierProvider.notifier);
    final hexColor = _colorToHex(_selectedColor);

    if (_editTarget == null) {
      final newAgency = Agency(
        name: _name,
        colorHex: hexColor,
        phone: _phone,
        note: _note,
      );
      final id = await notifier.addAgency(newAgency);
      // 時給を保存
      await ref.read(settingsProvider.notifier).updateAgencyWage(id, _hourlyWage);
    } else {
      final updated = _editTarget!.copyWith(
        name: _name,
        colorHex: hexColor,
        phone: _phone,
        note: _note,
      );
      await notifier.updateAgency(updated);
      // 時給を保存
      await ref.read(settingsProvider.notifier).updateAgencyWage(_editTarget!.id!, _hourlyWage);
    }

    if (!mounted) return;
    context.pop();
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('事業所を削除'),
        content: const Text('この事業所を削除してもよろしいですか？\n※関連する利用者や記録がある場合は削除できません。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('キャンセル')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('削除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && _editTarget != null) {
      await ref.read(agencyNotifierProvider.notifier).deleteAgency(_editTarget!.id!);
      if (!mounted) return;
      context.pop();
    }
  }

  void _showColorPicker() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('テーマカラーを選択'),
        content: BlockPicker(
          pickerColor: _selectedColor,
          onColorChanged: (color) {
            setState(() => _selectedColor = color);
            Navigator.pop(ctx);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.agencyId != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? '事業所の編集' : '新規事業所登録'),
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: ResponsiveCenter(
        maxWidth: 650,
        child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                initialValue: _name,
                decoration: const InputDecoration(labelText: '事業所名 *', border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)))),
                validator: (v) => v == null || v.isEmpty ? '事業所名を入力してください' : null,
                onSaved: (v) => _name = v ?? '',
              ),
              const SizedBox(height: 24),
              
              InkWell(
                onTap: _showColorPicker,
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'テーマカラー',
                    border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: _selectedColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Text('タップして色を変更'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              TextFormField(
                initialValue: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: '電話番号（任意）', border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)))),
                onSaved: (v) => _phone = v ?? '',
              ),
              const SizedBox(height: 24),

              TextFormField(
                initialValue: _hourlyWage > 0 ? _hourlyWage.toString() : '',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: '時給（円）*',
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                  prefixText: '¥ ',
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return '時給を入力してください';
                  if (int.tryParse(v) == null) return '有効な数値を入力してください';
                  return null;
                },
                onSaved: (v) => _hourlyWage = int.tryParse(v ?? '0') ?? 0,
              ),
              const SizedBox(height: 24),
              
              TextFormField(
                initialValue: _note,
                decoration: const InputDecoration(labelText: 'メモ・備考（任意）', border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12)))),
                maxLines: 3,
                onSaved: (v) => _note = v ?? '',
              ),
              const SizedBox(height: 48),
              
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('保存する', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
}




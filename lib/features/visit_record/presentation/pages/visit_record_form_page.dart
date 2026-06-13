import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../providers/visit_record_provider.dart';
import '../../data/models/visit_record.dart';
import '../../../user/presentation/providers/user_provider.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../../schedule/presentation/providers/schedule_provider.dart';
import '../../../../shared/widgets/responsive_center.dart';
import '../../../../core/utils/time_utils.dart';

/// 訪問記録 新規作成 / 編集フォーム画面（ウィザード形式）
class VisitRecordFormPage extends ConsumerStatefulWidget {
  const VisitRecordFormPage({
    super.key,
    this.recordId,
    this.userId,
    this.agencyId,
    this.visitDate,
    this.startTime,
    this.endTime,
    this.scheduleId,
  });

  final int? recordId;
  final int? userId;
  final int? agencyId;
  final String? visitDate;
  final String? startTime;
  final String? endTime;
  final int? scheduleId;

  @override
  ConsumerState<VisitRecordFormPage> createState() =>
      _VisitRecordFormPageState();
}

class _VisitRecordFormPageState extends ConsumerState<VisitRecordFormPage> {
  late PageController _pageController;
  int _currentStep = 0;
  final int _totalSteps = 7;

  // テキスト用のコントローラー群
  final _memoCtrl = TextEditingController();
  final _tempCtrl = TextEditingController();
  final _bpUpperCtrl = TextEditingController();
  final _bpLowerCtrl = TextEditingController();
  final _pulseCtrl = TextEditingController();
  final _spo2Ctrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _incomeCtrl = TextEditingController();

  bool _isInit = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInit) {
      _initDraft();
      _isInit = true;
    }
  }

  Future<void> _initDraft() async {
    // ライフサイクル外（次のフレームなど）で実行されるように保証する
    await Future.microtask(() {});

    // 編集モードならDBから読み出し、新規なら初期データを組む
    VisitRecord? initial;
    if (widget.recordId != null) {
      // 既存データをDBからロードする
      // （※ここでは簡単に、全件リストから探す）
      final records = await ref.read(visitRecordsProvider.future);
      initial = records.where((r) => r.id == widget.recordId).firstOrNull;
    } else if (widget.userId != null) {
      final now = DateTime.now();
      initial = VisitRecord(
        userId: widget.userId!,
        agencyId: widget.agencyId ?? 0,
        visitDate: widget.visitDate ?? DateFormat('yyyy-MM-dd').format(now),
        startTime: widget.startTime,
        endTime: widget.endTime,
        createdAt: now.toIso8601String(),
        updatedAt: now.toIso8601String(),
      );
    }
    
    // プロバイダーを初期化
    if (initial != null) {
      ref.read(visitRecordDraftProvider.notifier).initialize(initial);
      
      // テキストコントローラーにも反映する
      _memoCtrl.text = initial.memo ?? '';
      _tempCtrl.text = initial.temperature?.toString() ?? '';
      _bpUpperCtrl.text = initial.bpUpper?.toString() ?? '';
      _bpLowerCtrl.text = initial.bpLower?.toString() ?? '';
      _pulseCtrl.text = initial.pulse?.toString() ?? '';
      _spo2Ctrl.text = initial.spo2?.toString() ?? '';
      _weightCtrl.text = initial.weight?.toString() ?? '';
      _incomeCtrl.text = initial.manualIncome?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _memoCtrl.dispose();
    _tempCtrl.dispose();
    _bpUpperCtrl.dispose();
    _bpLowerCtrl.dispose();
    _pulseCtrl.dispose();
    _spo2Ctrl.dispose();
    _weightCtrl.dispose();
    _incomeCtrl.dispose();
    super.dispose();
  }

  // 自動保存フック：入力が終わるたびにプロバイダーを更新して保存
  void _syncTextToDraft() {
    ref.read(visitRecordDraftProvider.notifier).updateDraft((r) => r.copyWith(
          memo: _memoCtrl.text,
          temperature: double.tryParse(_tempCtrl.text),
          bpUpper: int.tryParse(_bpUpperCtrl.text),
          bpLower: int.tryParse(_bpLowerCtrl.text),
          pulse: int.tryParse(_pulseCtrl.text),
          spo2: int.tryParse(_spo2Ctrl.text),
          weight: double.tryParse(_weightCtrl.text),
          manualIncome: int.tryParse(_incomeCtrl.text),
        ));
  }

  void _nextStep() {
    _syncTextToDraft();
    if (_currentStep < _totalSteps - 1) {
      // 必須チェック等を入れる場合はここで（今回は利用者選択・日程のみ簡易チェック）
      final draft = ref.read(visitRecordDraftProvider);
      if (_currentStep == 0 && (draft?.userId == null || draft!.userId <= 0)) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('利用者を選択してください')));
        return;
      }
      
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep++);
    } else {
      _saveRecord();
    }
  }

  void _prevStep() {
    _syncTextToDraft();
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      setState(() => _currentStep--);
    }
  }

  Future<void> _saveRecord() async {
    final draft = ref.read(visitRecordDraftProvider);
    if (draft == null) return;

    // 最終オブジェクトの作成
    final now = DateTime.now().toIso8601String();
    final recordToSave = draft.copyWith(
      updatedAt: now,
      createdAt: draft.createdAt.isEmpty ? now : draft.createdAt,
    );

    // 保存処理
    await ref.read(visitRecordsProvider.notifier).saveRecord(recordToSave);

    // スケジュールを同期（ある場合は完了、ない場合は新規作成）
    final firstService = recordToSave.services.isNotEmpty ? recordToSave.services.first : '';
    await ref.read(scheduleNotifierProvider.notifier).syncVisitRecordToSchedule(
      userId: recordToSave.userId,
      agencyId: recordToSave.agencyId,
      date: recordToSave.visitDate,
      startTime: recordToSave.startTime,
      endTime: recordToSave.endTime,
      label: recordToSave.memo?.isNotEmpty == true ? recordToSave.memo : (firstService.isNotEmpty ? firstService : '訪問記録から自動生成'),
    );

    ref.read(visitRecordDraftProvider.notifier).clear();

    if (!mounted) return;
    
    // トースト表示・ホームへ
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('訪問記録を保存しました！')),
    );
    context.go('/'); 
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(visitRecordDraftProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.recordId != null ? '訪問記録の編集' : '訪問記録の追加'),
        leading: CloseButton(
          onPressed: () {
            _syncTextToDraft(); // 閉じても下書き保存する
            context.pop();
          },
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4.0),
          child: LinearProgressIndicator(
            value: (_currentStep + 1) / _totalSteps,
            backgroundColor: theme.colorScheme.surfaceContainerHighest,
          ),
        ),
      ),
      body: ResponsiveCenter(
        maxWidth: 650,
        child: SafeArea(
          child: Column(
          children: [
            // ステップインジケーター
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Row(
                children: [
                  Text(
                    'STEP ${_currentStep + 1}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _stepTitle(_currentStep),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            
            // ページビュー（スワイプ無効）
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildStep1User(draft),
                  _buildStep2DateTime(draft),
                  _buildStep3Services(draft),
                  _buildStep4Vitals(),
                  _buildStep5Medication(draft),
                  _buildStep6Memo(),
                  _buildStep7Confirm(draft),
                ],
              ),
            ),

            // ナビゲーションボタン
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_currentStep > 0)
                    TextButton.icon(
                      onPressed: _prevStep,
                      icon: const Icon(Icons.arrow_back),
                      label: const Text('戻る', style: TextStyle(fontSize: 16)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      ),
                    )
                  else
                    const SizedBox.shrink(),
                  FilledButton(
                    onPressed: _nextStep,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                    ),
                    child: Text(
                      _currentStep == _totalSteps - 1 ? '保存して完了' : '次へ',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  String _stepTitle(int step) {
    switch (step) {
      case 0: return '利用者選択';
      case 1: return '訪問日時';
      case 2: return 'サービス内容';
      case 3: return 'バイタル入力';
      case 4: return '服薬確認';
      case 5: return '特記事項';
      case 6: return '入力内容の確認';
      default: return '';
    }
  }

  // ─────────────────────────────────────────
  // 各ステップのUI
  // ─────────────────────────────────────────

  Widget _buildStep1User(VisitRecord? draft) {
    final usersAsync = ref.watch(usersProvider);
    return usersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => const Center(child: Text('エラーが発生しました')),
      data: (users) {
        if (users.isEmpty) {
          return const Center(child: Text('利用者が登録されていません'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: users.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final user = users[index];
            final isSelected = draft?.userId == user.id;

            return InkWell(
              onTap: () {
                ref.read(visitRecordDraftProvider.notifier).updateDraft(
                      (r) => r.copyWith(
                        userId: user.id,
                        agencyId: user.agencyId, // 事業所を連動させる
                      ),
                    );
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primaryContainer
                      : Theme.of(context).colorScheme.surface,
                  border: Border.all(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outlineVariant,
                    width: isSelected ? 2 : 1,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Icons.check_circle : Icons.circle_outlined,
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      size: 28,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        '${user.name} 様',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected
                              ? Theme.of(context).colorScheme.onPrimaryContainer
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStep2DateTime(VisitRecord? draft) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text('訪問日', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final initDate = draft?.visitDate != null
                ? DateTime.tryParse(draft!.visitDate)
                : DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: initDate ?? DateTime.now(),
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (picked != null) {
              final formatted = DateFormat('yyyy-MM-dd').format(picked);
              ref.read(visitRecordDraftProvider.notifier).updateDraft(
                    (r) => r.copyWith(visitDate: formatted),
                  );
            }
          },
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(
            draft?.visitDate ?? '日付を選択',
            style: const TextStyle(fontSize: 18),
          ),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            alignment: Alignment.centerLeft,
          ),
        ),
        const SizedBox(height: 32),
        const Text('開始時間', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _pickTime((t) {
            ref.read(visitRecordDraftProvider.notifier)
                .updateDraft((r) => r.copyWith(startTime: t));
          }, draft?.startTime),
          icon: const Icon(Icons.access_time_outlined),
          label: Text(
            draft?.startTime ?? '選択してください',
            style: const TextStyle(fontSize: 18),
          ),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            alignment: Alignment.centerLeft,
          ),
        ),
        const SizedBox(height: 32),
        const Text('終了時間', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _pickTime((t) {
            ref.read(visitRecordDraftProvider.notifier)
                .updateDraft((r) => r.copyWith(endTime: t));
          }, draft?.endTime),
          icon: const Icon(Icons.access_time_filled),
          label: Text(
            draft?.endTime ?? '選択してください',
            style: const TextStyle(fontSize: 18),
          ),
          style: OutlinedButton.styleFrom(
            alignment: Alignment.centerLeft,
          ),
        ),
        const SizedBox(height: 32),

        // 収入計算・調整
        _buildIncomeAdjustment(draft),
      ],
    );
  }

  Widget _buildIncomeAdjustment(VisitRecord? draft) {
    if (draft == null) return const SizedBox.shrink();

    final settings = ref.watch(settingsProvider);
    final wage = settings.agencyHourlyWages[draft.agencyId] ?? 0;
    final hours = TimeUtils.calcHours(draft.startTime, draft.endTime);
    final estimatedIncome = (hours * wage).round();

    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('今回の収入（予定）', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            if (wage == 0)
              Text(
                '時給未設定',
                style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                   const Text('時給換算額:', style: TextStyle(fontSize: 14)),
                   Text(
                     '¥${NumberFormat('#,###').format(estimatedIncome)}',
                     style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                   ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(),
              ),
              Row(
                children: [
                  const Icon(Icons.edit_note, size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('収入を修正する', style: TextStyle(fontSize: 14)),
                  ),
                  SizedBox(
                    width: 120,
                    child: TextField(
                      controller: _incomeCtrl,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.end,
                      decoration: const InputDecoration(
                        hintText: '金額を入力',
                        suffixText: '円',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 8),
                      ),
                      onChanged: (_) => _syncTextToDraft(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '※空欄の場合は時給換算額が自動採用されます',
                style: TextStyle(
                  fontSize: 11,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickTime(ValueChanged<String> onSelected, String? initialTime) async {
    TimeOfDay init = TimeOfDay.now();
    if (initialTime != null && initialTime.contains(':')) {
      final parts = initialTime.split(':');
      init = TimeOfDay(hour: int.tryParse(parts[0]) ?? 0, minute: int.tryParse(parts[1]) ?? 0);
    }
    final picked = await showTimePicker(context: context, initialTime: init);
    if (picked != null) {
      final formatted = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      onSelected(formatted);
    }
  }

  Widget _buildStep3Services(VisitRecord? draft) {
    final selectedServices = draft?.services ?? [];
    final settings = ref.watch(settingsProvider);
    
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('身体介護', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: settings.bodyCareServices.map((svc) {
            final isSelected = selectedServices.contains(svc);
            return FilterChip(
              label: Text(svc, style: const TextStyle(fontSize: 16)),
              selected: isSelected,
              showCheckmark: true,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              onSelected: (val) {
                final newList = List<String>.from(selectedServices);
                if (val) {
                  newList.add(svc);
                } else {
                  newList.remove(svc);
                }
                ref.read(visitRecordDraftProvider.notifier)
                    .updateDraft((r) => r.copyWith(services: newList));
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 32),
        const Text('生活援助', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: settings.lifeAssistanceServices.map((svc) {
            final isSelected = selectedServices.contains(svc);
            return FilterChip(
              label: Text(svc, style: const TextStyle(fontSize: 16)),
              selected: isSelected,
              showCheckmark: true,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              onSelected: (val) {
                final newList = List<String>.from(selectedServices);
                if (val) {
                  newList.add(svc);
                } else {
                  newList.remove(svc);
                }
                ref.read(visitRecordDraftProvider.notifier)
                    .updateDraft((r) => r.copyWith(services: newList));
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStep4Vitals() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text('バイタル（任意）', style: TextStyle(fontSize: 16, color: Colors.grey)),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _VitalInput(
                label: '体温 (℃)',
                controller: _tempCtrl,
                isDecimal: true,
                hint: '36.5',
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _VitalInput(
                label: '体重 (kg)',
                controller: _weightCtrl,
                isDecimal: true,
                hint: '50.0',
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _VitalInput(
                label: '血圧 上',
                controller: _bpUpperCtrl,
                hint: '120',
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 24),
              child: Text('/', style: TextStyle(fontSize: 24)),
            ),
            Expanded(
              child: _VitalInput(
                label: '血圧 下',
                controller: _bpLowerCtrl,
                hint: '80',
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _VitalInput(
                label: '脈拍 (回/分)',
                controller: _pulseCtrl,
                hint: '70',
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _VitalInput(
                label: 'SpO2 (%)',
                controller: _spo2Ctrl,
                hint: '98',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep5Medication(VisitRecord? draft) {
    // 今回は medication フィールドを文字列で 'yes'/'no'/null として保管する例
    final isTaken = draft?.medication == 'yes';
    final isNotTaken = draft?.medication == 'no';

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            '服薬しましたか？',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 48),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              InkWell(
                onTap: () {
                  ref.read(visitRecordDraftProvider.notifier)
                      .updateDraft((r) => r.copyWith(medication: 'yes'));
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: isTaken ? Colors.green.shade100 : Colors.grey.shade100,
                    border: Border.all(
                      color: isTaken ? Colors.green : Colors.grey.shade300,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_outline, 
                        size: 48, color: isTaken ? Colors.green : Colors.grey),
                      const SizedBox(height: 8),
                      Text('はい', style: TextStyle(
                        fontSize: 18, 
                        fontWeight: isTaken ? FontWeight.bold : FontWeight.normal,
                        color: isTaken ? Colors.green[800] : Colors.grey[700],
                      )),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 32),
              InkWell(
                onTap: () {
                  ref.read(visitRecordDraftProvider.notifier)
                      .updateDraft((r) => r.copyWith(medication: 'no'));
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: isNotTaken ? Colors.red.shade100 : Colors.grey.shade100,
                    border: Border.all(
                      color: isNotTaken ? Colors.red : Colors.grey.shade300,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cancel_outlined, 
                        size: 48, color: isNotTaken ? Colors.red : Colors.grey),
                      const SizedBox(height: 8),
                      Text('いいえ', style: TextStyle(
                        fontSize: 18, 
                        fontWeight: isNotTaken ? FontWeight.bold : FontWeight.normal,
                        color: isNotTaken ? Colors.red[800] : Colors.grey[700],
                      )),
                    ],
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildStep6Memo() {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          '特記事項', 
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _memoCtrl,
          maxLines: 10,
          style: const TextStyle(fontSize: 18, height: 1.5),
          decoration: InputDecoration(
            hintText: '訪問時の気づきや、次回の引継ぎ事項などを入力してください（任意）',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            alignLabelWithHint: true,
          ),
          onChanged: (_) => _syncTextToDraft(),
        ),
      ],
    );
  }

  Widget _buildStep7Confirm(VisitRecord? draft) {
    if (draft == null) return const Center(child: Text('データがありません'));
    
    final usersAsync = ref.read(usersProvider).valueOrNull ?? [];
    final userObj = usersAsync.where((u) => u.id == draft.userId).firstOrNull;
    final userName = userObj != null ? '${userObj.name} 様' : '未選択';

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.assignment_turned_in, size: 64, color: Colors.blueGrey),
        const SizedBox(height: 16),
        const Text('入力内容を確認してください', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 32),
        
        _ConfirmRow(label: '利用者', value: userName),
        const Divider(),
        _ConfirmRow(label: '訪問日', value: draft.visitDate),
        const Divider(),
        _ConfirmRow(label: '時間', value: '${draft.startTime ?? '-'} 〜 ${draft.endTime ?? '-'}'),
        const Divider(),
        _ConfirmRow(label: 'サービス', value: draft.services.isEmpty ? 'なし' : draft.services.join('\n')),
        const Divider(),
        _ConfirmRow(label: '体温', value: draft.temperature != null ? '${draft.temperature} ℃' : '-'),
        const Divider(),
        _ConfirmRow(label: '血圧', value: (draft.bpUpper != null && draft.bpLower != null) ? '${draft.bpUpper} / ${draft.bpLower}' : '-'),
        const Divider(),
        _ConfirmRow(label: '脈拍/SpO2', value: '${draft.pulse ?? '-'} / ${draft.spo2 ?? '-'} %'),
        const Divider(),
        _ConfirmRow(label: '服薬', value: draft.medication == 'yes' ? 'はい' : (draft.medication == 'no' ? 'いいえ' : '-')),
        const Divider(),
        _ConfirmRow(label: '特記事項', value: draft.memo?.isNotEmpty == true ? draft.memo! : '-'),
        const Divider(),
        _ConfirmRow(
          label: '収入', 
          value: draft.manualIncome != null 
            ? '¥${NumberFormat('#,###').format(draft.manualIncome)} (修正済み)'
            : '¥${NumberFormat('#,###').format((TimeUtils.calcHours(draft.startTime, draft.endTime) * (ref.read(settingsProvider).agencyHourlyWages[draft.agencyId] ?? 0)).round())} (時給換算)',
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────
// UIコンポーネント部品
// ─────────────────────────────────────────

class _VitalInput extends StatelessWidget {
  const _VitalInput({
    required this.label,
    required this.controller,
    this.isDecimal = false,
    this.hint,
  });

  final String label;
  final TextEditingController controller;
  final bool isDecimal;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: TextInputType.numberWithOptions(decimal: isDecimal),
          style: const TextStyle(fontSize: 20),
          textAlign: TextAlign.center,
          decoration: InputDecoration(
            hintText: hint,
            contentPadding: const EdgeInsets.symmetric(vertical: 16),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
      ],
    );
  }
}

class _ConfirmRow extends StatelessWidget {
  const _ConfirmRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(fontSize: 15, color: Colors.grey)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';
import '../../features/visit_record/data/models/visit_record.dart';
import '../../features/user/data/models/user_model.dart';

class CsvExporter {
  static Future<void> exportVisitRecords(List<VisitRecord> records, List<UserModel> users, DateTime targetMonth) async {
    // ヘッダー行
    List<List<dynamic>> rows = [
      ['日付', '利用者名', '開始時刻', '終了時刻', 'サービス内容', '体温(℃)', '血圧(上)', '血圧(下)', '脈拍', 'SpO2(%)', '体重(kg)', '服薬', '特記事項']
    ];

    // 対象月の記録を抽出
    final filteredRecords = records.where((r) {
      final d = DateTime.tryParse(r.visitDate);
      return d != null && d.year == targetMonth.year && d.month == targetMonth.month;
    }).toList();

    // 日付順にソート（古い順）
    filteredRecords.sort((a, b) => a.visitDate.compareTo(b.visitDate));

    // データ行
    for (var r in filteredRecords) {
      final user = users.where((u) => u.id == r.userId).firstOrNull;
      final userName = user?.name ?? '不明';
      final services = r.services.join(' / ');
      
      rows.add([
        r.visitDate,
        userName,
        r.startTime ?? '',
        r.endTime ?? '',
        services,
        r.temperature ?? '',
        r.bpUpper ?? '',
        r.bpLower ?? '',
        r.pulse ?? '',
        r.spo2 ?? '',
        r.weight ?? '',
        r.medication ?? '',
        r.memo ?? '',
      ]);
    }

    // CSV文字列化
    final csvStr = const ListToCsvConverter().convert(rows);

    // ファイルに書き込み
    final directory = await getTemporaryDirectory();
    final fileName = 'visit_records_${DateFormat('yyyyMM').format(targetMonth)}.csv';
    final path = '${directory.path}/$fileName';
    final file = File(path);
    // BOM付きUTF-8でWindowsのExcelでも文字化けしないようにする
    await file.writeAsBytes([0xEF, 0xBB, 0xBF, ...csvStr.codeUnits]);

    // Share機能で出力（iOS: Share sheet, Android: intents / Downloads）
    final xFile = XFile(path, mimeType: 'text/csv');
    await Share.shareXFiles([xFile], subject: '訪問記録_$fileName');
  }
}

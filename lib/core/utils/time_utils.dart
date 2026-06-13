class TimeUtils {
  /// "HH:mm" 形式の開始・終了時間から時間(hour)を計算する
  static double calcHours(String? start, String? end) {
    if (start == null || end == null || !start.contains(':') || !end.contains(':')) return 0.0;
    try {
      final sParts = start.split(':');
      final eParts = end.split(':');
      final sMin = int.parse(sParts[0]) * 60 + int.parse(sParts[1]);
      final eMin = int.parse(eParts[0]) * 60 + int.parse(eParts[1]);
      final diff = eMin - sMin;
      if (diff <= 0) return 0.0;
      return diff / 60.0;
    } catch (_) {
      return 0.0;
    }
  }

  /// 分単位で取得する
  static int calcMinutes(String? start, String? end) {
    if (start == null || end == null || !start.contains(':') || !end.contains(':')) return 0;
    try {
      final sParts = start.split(':');
      final eParts = end.split(':');
      final sMin = int.parse(sParts[0]) * 60 + int.parse(sParts[1]);
      final eMin = int.parse(eParts[0]) * 60 + int.parse(eParts[1]);
      final diff = eMin - sMin;
      return diff > 0 ? diff : 0;
    } catch (_) {
      return 0;
    }
  }
}

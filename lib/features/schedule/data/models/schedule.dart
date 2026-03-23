/// スケジュールモデル
class Schedule {
  final int? id;
  final int userId;
  final int agencyId;
  final String date;
  final String? startTime;
  final String? endTime;
  final String? label;
  final bool isCompleted;

  const Schedule({
    this.id,
    required this.userId,
    required this.agencyId,
    required this.date,
    this.startTime,
    this.endTime,
    this.label,
    this.isCompleted = false,
  });

  /// DBマップへの変換
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'agency_id': agencyId,
      'date': date,
      'start_time': startTime,
      'end_time': endTime,
      'label': label,
      'is_completed': isCompleted ? 1 : 0,
    };
  }

  /// DBマップからの生成
  factory Schedule.fromMap(Map<String, dynamic> map) {
    return Schedule(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      agencyId: map['agency_id'] as int,
      date: map['date'] as String,
      startTime: map['start_time'] as String?,
      endTime: map['end_time'] as String?,
      label: map['label'] as String?,
      isCompleted: (map['is_completed'] as int) == 1,
    );
  }

  Schedule copyWith({
    int? id,
    int? userId,
    int? agencyId,
    String? date,
    String? startTime,
    String? endTime,
    String? label,
    bool? isCompleted,
  }) {
    return Schedule(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      agencyId: agencyId ?? this.agencyId,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      label: label ?? this.label,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  @override
  String toString() => 'Schedule(id: $id, userId: $userId, date: $date)';
}

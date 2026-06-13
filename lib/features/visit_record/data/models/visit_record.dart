import 'dart:convert';

/// 訪問記録モデル
class VisitRecord {
  final int? id;
  final int userId;
  final int agencyId;
  final String visitDate;
  final String? startTime;
  final String? endTime;

  /// 提供サービス（JSON配列として保存）
  final List<String> services;

  /// バイタル
  final double? temperature;
  final int? bpUpper;
  final int? bpLower;
  final int? pulse;
  final int? spo2;
  final double? weight;

  final String? medication;
  final String? memo;
  final int? manualIncome;
  final String createdAt;
  final String updatedAt;

  const VisitRecord({
    this.id,
    required this.userId,
    required this.agencyId,
    required this.visitDate,
    this.startTime,
    this.endTime,
    this.services = const [],
    this.temperature,
    this.bpUpper,
    this.bpLower,
    this.pulse,
    this.spo2,
    this.weight,
    this.medication,
    this.memo,
    this.manualIncome,
    required this.createdAt,
    required this.updatedAt,
  });

  /// DBマップへの変換
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'agency_id': agencyId,
      'visit_date': visitDate,
      'start_time': startTime,
      'end_time': endTime,
      'services': jsonEncode(services),
      'temperature': temperature,
      'bp_upper': bpUpper,
      'bp_lower': bpLower,
      'pulse': pulse,
      'spo2': spo2,
      'weight': weight,
      'medication': medication,
      'memo': memo,
      'manual_income': manualIncome,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  /// DBマップからの生成
  factory VisitRecord.fromMap(Map<String, dynamic> map) {
    final rawServices = map['services'] as String?;
    final List<String> serviceList = rawServices != null
        ? List<String>.from(jsonDecode(rawServices) as List)
        : [];

    return VisitRecord(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      agencyId: map['agency_id'] as int,
      visitDate: map['visit_date'] as String,
      startTime: map['start_time'] as String?,
      endTime: map['end_time'] as String?,
      services: serviceList,
      temperature: (map['temperature'] as num?)?.toDouble(),
      bpUpper: map['bp_upper'] as int?,
      bpLower: map['bp_lower'] as int?,
      pulse: map['pulse'] as int?,
      spo2: map['spo2'] as int?,
      weight: (map['weight'] as num?)?.toDouble(),
      medication: map['medication'] as String?,
      memo: map['memo'] as String?,
      manualIncome: map['manual_income'] as int?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  VisitRecord copyWith({
    int? id,
    int? userId,
    int? agencyId,
    String? visitDate,
    String? startTime,
    String? endTime,
    List<String>? services,
    double? temperature,
    int? bpUpper,
    int? bpLower,
    int? pulse,
    int? spo2,
    double? weight,
    String? medication,
    String? memo,
    int? manualIncome,
    String? createdAt,
    String? updatedAt,
  }) {
    return VisitRecord(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      agencyId: agencyId ?? this.agencyId,
      visitDate: visitDate ?? this.visitDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      services: services ?? this.services,
      temperature: temperature ?? this.temperature,
      bpUpper: bpUpper ?? this.bpUpper,
      bpLower: bpLower ?? this.bpLower,
      pulse: pulse ?? this.pulse,
      spo2: spo2 ?? this.spo2,
      weight: weight ?? this.weight,
      medication: medication ?? this.medication,
      memo: memo ?? this.memo,
      manualIncome: manualIncome ?? this.manualIncome,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() => 'VisitRecord(id: $id, userId: $userId, visitDate: $visitDate)';
}

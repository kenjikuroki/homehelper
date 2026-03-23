/// 事業所モデル
class Agency {
  final int? id;
  final String name;
  final String colorHex;
  final String? phone;
  final String? note;

  const Agency({
    this.id,
    required this.name,
    required this.colorHex,
    this.phone,
    this.note,
  });

  /// DBマップへの変換
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'color_hex': colorHex,
      'phone': phone,
      'note': note,
    };
  }

  /// DBマップからの生成
  factory Agency.fromMap(Map<String, dynamic> map) {
    return Agency(
      id: map['id'] as int?,
      name: map['name'] as String,
      colorHex: map['color_hex'] as String,
      phone: map['phone'] as String?,
      note: map['note'] as String?,
    );
  }

  Agency copyWith({
    int? id,
    String? name,
    String? colorHex,
    String? phone,
    String? note,
  }) {
    return Agency(
      id: id ?? this.id,
      name: name ?? this.name,
      colorHex: colorHex ?? this.colorHex,
      phone: phone ?? this.phone,
      note: note ?? this.note,
    );
  }

  @override
  String toString() => 'Agency(id: $id, name: $name)';
}

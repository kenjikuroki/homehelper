/// 利用者モデル
class UserModel {
  final int? id;
  final String name;
  final String? nameKana;
  final String? birthDate;
  final String? address;
  final String? note;
  final int? agencyId;
  final String createdAt;

  const UserModel({
    this.id,
    required this.name,
    this.nameKana,
    this.birthDate,
    this.address,
    this.note,
    this.agencyId,
    required this.createdAt,
  });

  /// DBマップへの変換
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'name_kana': nameKana,
      'birth_date': birthDate,
      'address': address,
      'note': note,
      'agency_id': agencyId,
      'created_at': createdAt,
    };
  }

  /// DBマップからの生成
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      nameKana: map['name_kana'] as String?,
      birthDate: map['birth_date'] as String?,
      address: map['address'] as String?,
      note: map['note'] as String?,
      agencyId: map['agency_id'] as int?,
      createdAt: map['created_at'] as String,
    );
  }

  UserModel copyWith({
    int? id,
    String? name,
    String? nameKana,
    String? birthDate,
    String? address,
    String? note,
    int? agencyId,
    String? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      nameKana: nameKana ?? this.nameKana,
      birthDate: birthDate ?? this.birthDate,
      address: address ?? this.address,
      note: note ?? this.note,
      agencyId: agencyId ?? this.agencyId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() => 'UserModel(id: $id, name: $name)';
}

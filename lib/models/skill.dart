class Skill {
  final int? skillId;
  final String name;
  final String? description;

  Skill({
    this.skillId,
    required this.name,
    this.description,
  });

  // تحويل من Map (من قاعدة البيانات) إلى كائن Skill
  factory Skill.fromMap(Map<String, dynamic> map) {
    return Skill(
      skillId: map['skill_id'],
      name: map['name'],
      description: map['description'],
    );
  }

  // تحويل من كائن Skill إلى Map (لحفظه في قاعدة البيانات)
  Map<String, dynamic> toMap() {
    return {
      'skill_id': skillId,
      'name': name,
      'description': description,
    };
  }

  // نسخ الكائن مع تحديث بعض القيم
  Skill copyWith({
    int? skillId,
    String? name,
    String? description,
  }) {
    return Skill(
      skillId: skillId ?? this.skillId,
      name: name ?? this.name,
      description: description ?? this.description,
    );
  }
} 
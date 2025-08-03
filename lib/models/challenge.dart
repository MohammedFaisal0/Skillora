class Challenge {
  final int? challengeId;
  final int skillId;
  final String title;
  final String description;
  final String date;

  Challenge({
    this.challengeId,
    required this.skillId,
    required this.title,
    required this.description,
    required this.date,
  });

  // تحويل من Map (من قاعدة البيانات) إلى كائن Challenge
  factory Challenge.fromMap(Map<String, dynamic> map) {
    return Challenge(
      challengeId: map['challenge_id'],
      skillId: map['skill_id'],
      title: map['title'],
      description: map['description'],
      date: map['date'],
    );
  }

  // تحويل من كائن Challenge إلى Map (لحفظه في قاعدة البيانات)
  Map<String, dynamic> toMap() {
    return {
      'challenge_id': challengeId,
      'skill_id': skillId,
      'title': title,
      'description': description,
      'date': date,
    };
  }

  // نسخ الكائن مع تحديث بعض القيم
  Challenge copyWith({
    int? challengeId,
    int? skillId,
    String? title,
    String? description,
    String? date,
  }) {
    return Challenge(
      challengeId: challengeId ?? this.challengeId,
      skillId: skillId ?? this.skillId,
      title: title ?? this.title,
      description: description ?? this.description,
      date: date ?? this.date,
    );
  }
}

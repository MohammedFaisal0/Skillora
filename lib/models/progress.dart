class Progress {
  final int? progressId;
  final int userId;
  final int challengesCompleted;
  final int daysActive;
  final String lastUpdated;

  Progress({
    this.progressId,
    required this.userId,
    required this.challengesCompleted,
    required this.daysActive,
    required this.lastUpdated,
  });

  // تحويل من Map (من قاعدة البيانات) إلى كائن Progress
  factory Progress.fromMap(Map<String, dynamic> map) {
    return Progress(
      progressId: map['progress_id'],
      userId: map['user_id'],
      challengesCompleted: map['challenges_completed'] ?? 0,
      daysActive: map['days_active'] ?? 0,
      lastUpdated: map['last_updated'],
    );
  }

  // تحويل من كائن Progress إلى Map (لحفظه في قاعدة البيانات)
  Map<String, dynamic> toMap() {
    return {
      'progress_id': progressId,
      'user_id': userId,
      'challenges_completed': challengesCompleted,
      'days_active': daysActive,
      'last_updated': lastUpdated,
    };
  }

  // نسخ الكائن مع تحديث بعض القيم
  Progress copyWith({
    int? progressId,
    int? userId,
    int? challengesCompleted,
    int? daysActive,
    String? lastUpdated,
  }) {
    return Progress(
      progressId: progressId ?? this.progressId,
      userId: userId ?? this.userId,
      challengesCompleted: challengesCompleted ?? this.challengesCompleted,
      daysActive: daysActive ?? this.daysActive,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}

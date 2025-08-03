class AppNotification {
  final int? notificationId;
  final int userId;
  final String content;
  final String date;
  final bool isRead;

  AppNotification({
    this.notificationId,
    required this.userId,
    required this.content,
    required this.date,
    this.isRead = false,
  });

  // تحويل من Map (من قاعدة البيانات) إلى كائن AppNotification
  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      notificationId: map['notification_id'],
      userId: map['user_id'],
      content: map['content'],
      date: map['date'],
      isRead: map['is_read'] == 1,
    );
  }

  // تحويل من كائن AppNotification إلى Map (لحفظه في قاعدة البيانات)
  Map<String, dynamic> toMap() {
    return {
      'notification_id': notificationId,
      'user_id': userId,
      'content': content,
      'date': date,
      'is_read': isRead ? 1 : 0,
    };
  }

  // نسخ الكائن مع تحديث بعض القيم
  AppNotification copyWith({
    int? notificationId,
    int? userId,
    String? content,
    String? date,
    bool? isRead,
  }) {
    return AppNotification(
      notificationId: notificationId ?? this.notificationId,
      userId: userId ?? this.userId,
      content: content ?? this.content,
      date: date ?? this.date,
      isRead: isRead ?? this.isRead,
    );
  }
}

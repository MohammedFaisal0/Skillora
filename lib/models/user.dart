class User {
  final int? userId;
  final String username;
  final String email;
  final String password;
  final int? age;
  final String? gender;
  final int totalPoints;

  User({
    this.userId,
    required this.username,
    required this.email,
    required this.password,
    this.age,
    this.gender,
    this.totalPoints = 0,
  });

  // تحويل من Map (من قاعدة البيانات) إلى كائن User
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      userId: map['user_id'],
      username: map['username'],
      email: map['email'],
      password: map['password'],
      age: map['age'],
      gender: map['gender'],
      totalPoints: map['total_points'] ?? 0,
    );
  }

  // تحويل من كائن User إلى Map (لحفظه في قاعدة البيانات)
  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'username': username,
      'email': email,
      'password': password,
      'age': age,
      'gender': gender,
      'total_points': totalPoints,
    };
  }

  // نسخ الكائن مع تحديث بعض القيم
  User copyWith({
    int? userId,
    String? username,
    String? email,
    String? password,
    int? age,
    String? gender,
    int? totalPoints,
  }) {
    return User(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      email: email ?? this.email,
      password: password ?? this.password,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      totalPoints: totalPoints ?? this.totalPoints,
    );
  }
}

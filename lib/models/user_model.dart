class UserModel {
  final String uid, name, email;
  final int points, streak;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    this.points = 0,
    this.streak = 0,
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> m) => UserModel(
        uid: uid,
        name: m['name'] ?? '',
        email: m['email'] ?? '',
        points: m['points'] ?? 0,
        streak: m['streak'] ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email,
        'points': points,
        'streak': streak,
      };
}
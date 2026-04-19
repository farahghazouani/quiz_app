class UserModel {
  final String uid, name, email, role, avatar;
  final int totalScore, gamesPlayed;

  UserModel({
    required this.uid, required this.name,
    required this.email, required this.role,
    this.avatar = 'default',
    this.totalScore = 0, this.gamesPlayed = 0,
  });

  factory UserModel.fromMap(Map<String, dynamic> m) => UserModel(
    uid: m['uid'], name: m['name'], email: m['email'],
    role: m['role'], avatar: m['avatar'] ?? 'default',
    totalScore: m['totalScore'] ?? 0,
    gamesPlayed: m['gamesPlayed'] ?? 0,
  );

  Map<String, dynamic> toMap() => {
    'uid': uid, 'name': name, 'email': email,
    'role': role, 'avatar': avatar,
    'totalScore': totalScore, 'gamesPlayed': gamesPlayed,
  };
}

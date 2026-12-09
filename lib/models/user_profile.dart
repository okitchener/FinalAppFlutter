class UserProfile {
  final int? id;
  final String name;
  final int age;
  final String gender;
  final int dailyCalorieGoal;
  final int level;
  final int xp;

  UserProfile({
    this.id,
    required this.name,
    required this.age,
    required this.gender,
    required this.dailyCalorieGoal,
    this.level = 1,
    this.xp = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'age': age,
      'gender': gender,
      'dailyCalorieGoal': dailyCalorieGoal,
      'level': level,
      'xp': xp,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'],
      name: map['name'],
      age: map['age'],
      gender: map['gender'],
      dailyCalorieGoal: map['dailyCalorieGoal'],
      level: map['level'] ?? 1,
      xp: map['xp'] ?? 0,
    );
  }
}

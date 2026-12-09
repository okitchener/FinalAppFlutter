class FoodLog {
  final int? id;
  final String mealType;
  final String foodName;
  final int calories;
  final DateTime date;

  FoodLog({
    this.id,
    required this.mealType,
    required this.foodName,
    required this.calories,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'mealType': mealType,
      'foodName': foodName,
      'calories': calories,
      'date': date.toIso8601String(),
    };
  }

  factory FoodLog.fromMap(Map<String, dynamic> map) {
    return FoodLog(
      id: map['id'],
      mealType: map['mealType'],
      foodName: map['foodName'],
      calories: map['calories'],
      date: DateTime.parse(map['date']),
    );
  }
}

class WorkoutLog {
  final int? id;
  final String exerciseName;
  final int sets;
  final int reps;
  final DateTime date;

  WorkoutLog({
    this.id,
    required this.exerciseName,
    required this.sets,
    required this.reps,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'exerciseName': exerciseName,
      'sets': sets,
      'reps': reps,
      'date': date.toIso8601String(),
    };
  }

  factory WorkoutLog.fromMap(Map<String, dynamic> map) {
    return WorkoutLog(
      id: map['id'],
      exerciseName: map['exerciseName'],
      sets: map['sets'],
      reps: map['reps'],
      date: DateTime.parse(map['date']),
    );
  }
}

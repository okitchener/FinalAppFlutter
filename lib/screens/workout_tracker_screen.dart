import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/workout_log.dart';
import '../services/database_helper.dart';
import '../services/exercise_api.dart';

class WorkoutTrackerScreen extends StatefulWidget {
  const WorkoutTrackerScreen({Key? key}) : super(key: key);

  @override
  State<WorkoutTrackerScreen> createState() => _WorkoutTrackerScreenState();
}

class _WorkoutTrackerScreenState extends State<WorkoutTrackerScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  final _exerciseNameController = TextEditingController();
  final _setsController = TextEditingController();
  final _repsController = TextEditingController();
  final ExerciseAPI _exerciseAPI = ExerciseAPI();
  DateTime _selectedDate = DateTime.now();
  List<WorkoutLog> _todayLogs = [];
  List<Exercise> _exerciseSearchResults = [];
  bool _isSearching = false;
  String? _exerciseSearchError;
  int _exerciseSearchGeneration = 0;
  int _loadGeneration = 0;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadTodayLogs();
  }

  Future<void> _loadTodayLogs() async {
    final generation = ++_loadGeneration;
    try {
      final logs = await _db.getWorkoutLogsByDate(_selectedDate);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _todayLogs = logs;
      });
    } on Exception catch (error) {
      debugPrint('Loading workout logs failed: $error');
      if (mounted && generation == _loadGeneration) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load workout logs.')),
        );
      }
    }
  }

  void _onExerciseNameChanged(String value) {
    final generation = ++_exerciseSearchGeneration;
    if (value.trim().length <= 2) {
      setState(() {
        _exerciseSearchResults = [];
        _exerciseSearchError = null;
        _isSearching = false;
      });
      return;
    }

    _searchExercises(value, generation);
  }

  Future<void> _searchExercises(String query, int generation) async {
    setState(() {
      _isSearching = true;
      _exerciseSearchError = null;
      _exerciseSearchResults = [];
    });

    try {
      final results = await _exerciseAPI.searchExercises(query);
      if (!mounted || generation != _exerciseSearchGeneration) return;
      setState(() {
        _exerciseSearchResults = results;
      });
    } catch (error) {
      if (!mounted || generation != _exerciseSearchGeneration) return;
      debugPrint('Exercise search failed: $error');
      setState(() {
        _exerciseSearchError = 'Exercise suggestions are unavailable. You can still enter an exercise manually.';
      });
    } finally {
      if (mounted && generation == _exerciseSearchGeneration) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  void _selectExerciseFromSearch(Exercise exercise) {
    _exerciseSearchGeneration++;
    setState(() {
      _exerciseNameController.text = exercise.name;
      _exerciseSearchResults = [];
      _exerciseSearchError = null;
    });
  }

  Future<void> _addWorkoutLog() async {
    final sets = int.tryParse(_setsController.text.trim());
    final reps = int.tryParse(_repsController.text.trim());
    if (_exerciseNameController.text.trim().isEmpty ||
        sets == null ||
        sets <= 0 ||
        reps == null ||
        reps <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter an exercise and positive whole numbers for sets and reps.',
          ),
        ),
      );
      return;
    }

    final workoutLog = WorkoutLog(
      exerciseName: _exerciseNameController.text.trim(),
      sets: sets,
      reps: reps,
      date: _selectedDate,
    );

    setState(() => _isSaving = true);
    try {
      await _db.insertWorkoutLog(workoutLog);
      if (!mounted) return;
      _exerciseSearchGeneration++;
      _exerciseNameController.clear();
      _setsController.clear();
      _repsController.clear();
      setState(() {
        _exerciseSearchResults = [];
        _exerciseSearchError = null;
        _isSearching = false;
      });
      await _loadTodayLogs();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Workout logged successfully!')),
      );
    } on Exception catch (error) {
      debugPrint('Saving workout log failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save workout. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool> _deleteWorkoutLog(int id) async {
    try {
      await _db.deleteWorkoutLog(id);
      return true;
    } on Exception catch (error) {
      debugPrint('Deleting workout log failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not delete workout. Please try again.'),
          ),
        );
      }
      return false;
    }
  }

  int _getTotalSets() {
    return _todayLogs.fold(0, (sum, log) => sum + log.sets);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout Tracker'),
        backgroundColor: const Color(0xFF16A085),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDatePicker(),
              const SizedBox(height: 20),
              _buildLogForm(),
              const SizedBox(height: 20),
              _buildTodayLogs(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDatePicker() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF16A085).withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF16A085), width: 2),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.calendar_today, color: Color(0xFF16A085)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              DateFormat('MMMM dd, yyyy').format(_selectedDate),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
          ),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2024),
                lastDate: DateTime.now(),
              );
              if (picked != null && mounted) {
                setState(() {
                  _selectedDate = picked;
                });
                _loadTodayLogs();
              }
            },
            child: const Icon(Icons.edit, color: Color(0xFF16A085), size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildLogForm() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey[200]!, width: 1),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Log New Exercise',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: _exerciseNameController,
            decoration: InputDecoration(
              labelText: 'Exercise Name',
              hintText: 'e.g., Push-ups, Squats',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              prefixIcon: const Icon(Icons.fitness_center),
            ),
            onChanged: _onExerciseNameChanged,
          ),
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Exercise data: ExerciseAPI (CC BY 4.0)',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ),
          if (_isSearching)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                height: 20,
                child: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Searching...',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),
          if (_exerciseSearchError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _exerciseSearchError!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          if (_exerciseSearchResults.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _exerciseSearchResults.length,
                itemBuilder: (context, index) {
                  final exercise = _exerciseSearchResults[index];
                  return Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      title: Text(
                        exercise.name,
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: Text(
                        '${exercise.muscleGroup} • ${exercise.equipment}',
                        style: const TextStyle(fontSize: 11),
                      ),
                      onTap: () => _selectExerciseFromSearch(exercise),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _setsController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Sets',
                    hintText: '3',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _repsController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Reps',
                    hintText: '10',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _addWorkoutLog,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A085),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Log Workout',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayLogs() {
    final totalSets = _getTotalSets();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 8,
          children: [
            const Text(
              'Today\'s Workout',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF16A085).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                '$totalSets sets completed',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF16A085),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        if (_todayLogs.isEmpty)
          Container(
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(15),
            ),
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: const Center(
              child: Text(
                'No workouts logged yet. Start exercising!',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ),
          )
        else
          Column(
            children: _todayLogs.map((log) {
              return Dismissible(
                key: Key(log.id.toString()),
                confirmDismiss: (_) => _deleteWorkoutLog(log.id!),
                onDismissed: (_) {
                  setState(
                    () => _todayLogs.removeWhere((item) => item.id == log.id),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              log.exerciseName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${log.sets} sets × ${log.reps} reps',
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('h:mm a').format(log.date),
                              style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete workout',
                        onPressed: () async {
                          if (await _deleteWorkoutLog(log.id!) && mounted) {
                            await _loadTodayLogs();
                          }
                        },
                        icon: Icon(
                          Icons.delete_outline,
                          color: Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _exerciseNameController.dispose();
    _setsController.dispose();
    _repsController.dispose();
    super.dispose();
  }
}

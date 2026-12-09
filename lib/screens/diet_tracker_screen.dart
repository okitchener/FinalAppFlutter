import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/food_log.dart';
import '../services/database_helper.dart';
import '../services/usda_food_api.dart';

class DietTrackerScreen extends StatefulWidget {
  const DietTrackerScreen({Key? key}) : super(key: key);

  @override
  State<DietTrackerScreen> createState() => _DietTrackerScreenState();
}

class _DietTrackerScreenState extends State<DietTrackerScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  final _foodNameController = TextEditingController();
  final _caloriesController = TextEditingController();
  final UsdaFoodApi _foodApi = UsdaFoodApi();
  DateTime _selectedDate = DateTime.now();
  String _selectedMealType = 'Breakfast';
  List<FoodLog> _todayLogs = [];
  List<FoodSearchResult> _foodSearchResults = [];
  bool _isSearching = false;
  String? _foodSearchError;
  String? _servingDescription;
  Timer? _searchDebounce;
  int _searchGeneration = 0;
  int _loadGeneration = 0;
  bool _isSaving = false;

  final List<String> _mealTypes = ['Breakfast', 'Lunch', 'Dinner', 'Snack'];

  @override
  void initState() {
    super.initState();
    _loadTodayLogs();
  }

  Future<void> _loadTodayLogs() async {
    final generation = ++_loadGeneration;
    try {
      final logs = await _db.getFoodLogsByDate(_selectedDate);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _todayLogs = logs;
      });
    } on Exception catch (error) {
      debugPrint('Loading food logs failed: $error');
      if (mounted && generation == _loadGeneration) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load food logs.')),
        );
      }
    }
  }

  void _scheduleFoodSearch(String query) {
    _searchDebounce?.cancel();
    final generation = ++_searchGeneration;
    setState(() {
      _foodSearchResults = [];
      _foodSearchError = null;
      _servingDescription = null;
      _isSearching = query.trim().length > 2;
    });
    if (!_isSearching) return;
    _searchDebounce = Timer(
      const Duration(milliseconds: 500),
      () => _searchFood(query.trim(), generation),
    );
  }

  Future<void> _searchFood(String query, int generation) async {
    try {
      final results = await _foodApi.searchFood(query);
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _foodSearchResults = results;
      });
    } on Exception catch (e) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _foodSearchError = e is UsdaFoodException
            ? e.message
            : 'Could not search for food. Check your connection and try again.';
      });
    } finally {
      if (mounted && generation == _searchGeneration) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  void _selectFoodFromSearch(FoodSearchResult food) {
    _searchDebounce?.cancel();
    ++_searchGeneration;
    setState(() {
      _foodNameController.text = food.name;
      _caloriesController.text = food.calories?.toStringAsFixed(0) ?? '';
      _foodSearchResults = [];
      _foodSearchError = food.calories == null
          ? 'Calories are unavailable for this food. Enter them manually.'
          : null;
      _servingDescription = food.servingDescription;
      _isSearching = false;
    });
  }

  Future<void> _addFoodLog() async {
    final calories = int.tryParse(_caloriesController.text.trim());
    if (_foodNameController.text.trim().isEmpty ||
        calories == null ||
        calories < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter a food name and a non-negative whole number of calories.',
          ),
        ),
      );
      return;
    }

    final foodLog = FoodLog(
      mealType: _selectedMealType,
      foodName: _foodNameController.text.trim(),
      calories: calories,
      date: _selectedDate,
    );

    setState(() => _isSaving = true);
    try {
      await _db.insertFoodLog(foodLog);
      if (!mounted) return;
      _searchDebounce?.cancel();
      _searchGeneration++;
      _foodNameController.clear();
      _caloriesController.clear();
      setState(() {
        _foodSearchResults = [];
        _foodSearchError = null;
        _servingDescription = null;
        _isSearching = false;
      });
      await _loadTodayLogs();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Food logged successfully!')),
      );
    } on Exception catch (error) {
      debugPrint('Saving food log failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save food. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool> _deleteFoodLog(int id) async {
    try {
      await _db.deleteFoodLog(id);
      return true;
    } on Exception catch (error) {
      debugPrint('Deleting food log failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not delete food. Please try again.'),
          ),
        );
      }
      return false;
    }
  }

  int _getTotalCalories() {
    return _todayLogs.fold(0, (sum, log) => sum + log.calories);
  }

  List<FoodLog> _getLogsByMealType(String mealType) {
    return _todayLogs.where((log) => log.mealType == mealType).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Diet Tracker'),
        backgroundColor: const Color(0xFFE74C3C),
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
        color: const Color(0xFFE74C3C).withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE74C3C), width: 2),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.calendar_today, color: Color(0xFFE74C3C)),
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
            child: const Icon(Icons.edit, color: Color(0xFFE74C3C), size: 20),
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
            'Log New Food',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 15),
          DropdownButtonFormField<String>(
            value: _selectedMealType,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Meal Type',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              prefixIcon: const Icon(Icons.restaurant),
            ),
            items: _mealTypes.map((meal) {
              return DropdownMenuItem(value: meal, child: Text(meal));
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedMealType = value!;
              });
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _foodNameController,
            decoration: InputDecoration(
              labelText: 'Food Item',
              hintText: 'e.g., Apple, Chicken Breast',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              prefixIcon: const Icon(Icons.fastfood),
            ),
            onChanged: _scheduleFoodSearch,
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
          if (_foodSearchError != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _foodSearchError!,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          if (_foodSearchResults.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _foodSearchResults.length,
                itemBuilder: (context, index) {
                  final food = _foodSearchResults[index];
                  return Material(
                    color: Colors.transparent,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      title: Text(
                        food.name,
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: food.brand == null || food.brand!.isEmpty
                          ? null
                          : Text(food.brand!),
                      onTap: () => _selectFoodFromSearch(food),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _caloriesController,
            keyboardType: TextInputType.number,
            onChanged: (_) {
              if (_isSearching) {
                _searchDebounce?.cancel();
                _searchGeneration++;
                setState(() {
                  _isSearching = false;
                  _foodSearchResults = [];
                });
              }
            },
            decoration: InputDecoration(
              labelText: 'Calories',
              hintText: 'e.g., 150',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              prefixIcon: const Icon(Icons.local_fire_department),
            ),
          ),
          if (_servingDescription != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Calories for: $_servingDescription'),
            ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _addFoodLog,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE74C3C),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Log Food',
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
    final totalCalories = _getTotalCalories();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          runSpacing: 8,
          children: [
            const Text(
              'Today\'s Log',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE74C3C).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                'Total: $totalCalories kcal',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFE74C3C),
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
                'No food logged yet. Add your first meal!',
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ),
          )
        else
          ..._buildMealSections(),
      ],
    );
  }

  List<Widget> _buildMealSections() {
    return _mealTypes.map((mealType) {
      final logs = _getLogsByMealType(mealType);
      if (logs.isEmpty) return const SizedBox.shrink();

      final mealCalories = logs.fold(0, (sum, log) => sum + log.calories);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFE74C3C).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  mealType,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '$mealCalories kcal',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFE74C3C),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          ...logs.map((log) {
            return Dismissible(
              key: Key(log.id.toString()),
              confirmDismiss: (_) => _deleteFoodLog(log.id!),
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
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.foodName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${log.calories} kcal',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete food',
                      onPressed: () async {
                        if (await _deleteFoodLog(log.id!) && mounted) {
                          await _loadTodayLogs();
                        }
                      },
                      icon: Icon(Icons.delete_outline, color: Colors.grey[400]),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
          const SizedBox(height: 15),
        ],
      );
    }).toList();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _foodApi.dispose();
    _foodNameController.dispose();
    _caloriesController.dispose();
    super.dispose();
  }
}

import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/database_helper.dart';
import '../services/account_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.accounts, this.user});

  final AccountService? accounts;
  final AccountUser? user;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  UserProfile? _userProfile;
  int _todayCalories = 0;
  int _todayWorkouts = 0;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final profile = widget.user == null ? await _db.getUserProfile() : null;
    final todayFoods = await _db.getFoodLogsByDate(DateTime.now());
    final todayWorkouts = await _db.getWorkoutLogsByDate(DateTime.now());

    int calories = 0;
    for (var food in todayFoods) {
      calories += food.calories;
    }

    if (!mounted) return;
    setState(() {
      _userProfile = profile;
      _todayCalories = calories;
      _todayWorkouts = todayWorkouts.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final accounts = widget.accounts;
    if (user != null && accounts != null) {
      return Scaffold(
        body: StreamBuilder<UserProfile?>(
          stream: accounts.watchProfile(user.id),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('Could not load your account profile.'),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            return _buildDashboard(snapshot.data, user);
          },
        ),
      );
    }
    return Scaffold(
      body: _userProfile == null
          ? _buildEmptyState()
          : _buildDashboard(_userProfile, null),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF176B43), Color(0xFF2ECC71)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.fitness_center, size: 48, color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Welcome to Project Pothos',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Build healthy habits, one day at a time.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pushNamed(
                  context,
                  widget.accounts == null ? '/profile' : '/account/create',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF176B43),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                child: const Text('Create Profile'),
              ),
              if (widget.accounts != null) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.pushNamed(context, '/account'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF176B43),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: const Text('Sign in or create an account'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboard(UserProfile? profile, AccountUser? user) {
    final calorieGoal = profile?.dailyCalorieGoal ?? 2000;
    final caloriePercentage = (_todayCalories / calorieGoal * 100)
        .toStringAsFixed(1);
    final progressValue = (_todayCalories / calorieGoal).clamp(0.0, 1.5);

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 200,
          floating: false,
          pinned: true,
          backgroundColor: const Color(0xFF2ECC71),
          flexibleSpace: FlexibleSpaceBar(
            title: const Text(
              'Project Pothos',
              style: TextStyle(color: Colors.white),
            ),
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF27AE60), Color(0xFF2ECC71)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      profile?.name ??
                          user?.displayName ??
                          user?.email ??
                          'User',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Level ${profile?.level ?? 1} • ${profile?.xp ?? 0} XP',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Today\'s Progress',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                _buildProgressCard(
                  'Calories Consumed',
                  '$_todayCalories / $calorieGoal kcal',
                  progressValue,
                  caloriePercentage,
                  const Color(0xFF3498DB),
                ),
                const SizedBox(height: 15),
                _buildProgressCard(
                  'Workouts Completed',
                  '$_todayWorkouts exercises',
                  _todayWorkouts / 5,
                  '${_todayWorkouts * 20}%',
                  const Color(0xFF9B59B6),
                ),
                const SizedBox(height: 30),
                const Text(
                  'Quick Actions',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: _buildQuickActionCard(
                        Icons.restaurant,
                        'Log Food',
                        const Color(0xFFE74C3C),
                        () => Navigator.pushNamed(context, '/diet'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildQuickActionCard(
                        Icons.fitness_center,
                        'Log Workout',
                        const Color(0xFF16A085),
                        () => Navigator.pushNamed(context, '/workout'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressCard(
    String title,
    String subtitle,
    double progress,
    String percentage,
    Color color,
  ) {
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
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(color: Colors.grey, fontSize: 14),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$percentage%',
            style: TextStyle(fontWeight: FontWeight.bold, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color, width: 2),
        ),
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

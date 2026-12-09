import 'package:flutter/material.dart';

import '../models/user_profile.dart';
import '../services/database_helper.dart';
import '../services/account_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.accounts, this.user});

  final AccountService? accounts;
  final AccountUser? user;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final DatabaseHelper _db = DatabaseHelper();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _calorieGoalController = TextEditingController();
  String _selectedGender = 'Male';
  UserProfile? _userProfile;
  bool _isEditing = false;
  bool _isLoading = true;
  bool _isSaving = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final user = widget.user;
      final profile = user == null
          ? await _db.getUserProfile()
          : await widget.accounts!.getProfile(user.id);
      if (!mounted) return;
      setState(() {
        _userProfile = profile;
        _isLoading = false;
        _loadError = null;
        _nameController.text = profile?.name ?? '';
        _ageController.text = profile?.age.toString() ?? '';
        _selectedGender = profile?.gender ?? 'Male';
        _calorieGoalController.text =
            profile?.dailyCalorieGoal.toString() ?? '';
      });
    } on Exception catch (error) {
      debugPrint('Profile load failed: $error');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load your profile. Please try again.';
      });
    }
  }

  Future<void> _saveProfile() async {
    final age = int.tryParse(_ageController.text);
    final calorieGoal = int.tryParse(_calorieGoalController.text);
    if (_nameController.text.trim().isEmpty ||
        age == null ||
        age <= 0 ||
        calorieGoal == null ||
        calorieGoal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a name and positive age and calorie goal.'),
        ),
      );
      return;
    }

    final profile = UserProfile(
      id: _userProfile?.id,
      name: _nameController.text,
      age: age,
      gender: _selectedGender,
      dailyCalorieGoal: calorieGoal,
      level: _userProfile?.level ?? 1,
      xp: _userProfile?.xp ?? 0,
    );

    setState(() => _isSaving = true);
    try {
      final user = widget.user;
      if (user != null) {
        await widget.accounts!.saveProfile(user.id, profile);
      } else if (_userProfile == null) {
        await _db.insertUserProfile(profile);
      } else {
        await _db.updateUserProfile(profile);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully!')),
      );
      Navigator.pushReplacementNamed(context, '/home');
    } on Exception catch (error) {
      debugPrint('Profile save failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save your profile. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await widget.accounts!.signOut();
    } on Exception catch (error) {
      debugPrint('Sign-out failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not sign out. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: const Color(0xFF176B43),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!_isEditing &&
              !_isLoading &&
              _loadError == null &&
              (widget.accounts == null ||
                  widget.user != null ||
                  _userProfile != null))
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _isEditing = true;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: const Text(
                      'Edit',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildProfileHeader(),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _loadError != null
                  ? Column(
                      children: [
                        Text(_loadError!),
                        TextButton(
                          onPressed: () {
                            setState(() => _isLoading = true);
                            _loadProfile();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    )
                  : _isEditing
                  ? _buildEditForm()
                  : _buildProfileInfo(),
            ),
            if (widget.accounts != null && !_isEditing)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                child: widget.user == null
                    ? Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF7EF),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.verified_user_outlined,
                              color: Color(0xFF176B43),
                              size: 32,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Keep your profile with your account',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: () =>
                                  Navigator.pushNamed(context, '/account'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF176B43),
                              ),
                              child: const Text('Sign in or create an account'),
                            ),
                          ],
                        ),
                      )
                    : TextButton(
                        onPressed: _signOut,
                        child: const Text('Sign out'),
                      ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF176B43), Color(0xFF2ECC71)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 30),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(50),
                border: Border.all(width: 4, color: Colors.white),
              ),
              child: const Center(
                child: Icon(Icons.person, size: 60, color: Color(0xFF176B43)),
              ),
            ),
            const SizedBox(height: 15),
            Text(
              _userProfile?.name ?? widget.user?.displayName ?? 'User Profile',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 5),
            if (_userProfile != null)
              Text(
                'Level ${_userProfile!.level} • ${_userProfile!.xp} XP',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileInfo() {
    if (_userProfile == null) {
      return Column(
        children: [
          Text(
            widget.user == null
                ? 'No profile created yet'
                : 'Your profile is not complete yet',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              if (widget.user == null && widget.accounts != null) {
                Navigator.pushNamed(context, '/account/create');
              } else {
                setState(() => _isEditing = true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF9B59B6),
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              widget.user == null ? 'Create Profile' : 'Complete Profile',
              style: TextStyle(color: Colors.white),
            ),
          ),
          if (widget.user == null && widget.accounts != null)
            TextButton(
              onPressed: () => setState(() => _isEditing = true),
              child: const Text('Create local profile instead'),
            ),
        ],
      );
    }

    return Column(
      children: [
        _buildInfoCard('Name', _userProfile!.name, Icons.person),
        const SizedBox(height: 12),
        _buildInfoCard('Age', '${_userProfile!.age} years', Icons.cake),
        const SizedBox(height: 12),
        _buildInfoCard('Gender', _userProfile!.gender, Icons.wc),
        const SizedBox(height: 12),
        _buildInfoCard(
          'Daily Calorie Goal',
          '${_userProfile!.dailyCalorieGoal} kcal',
          Icons.local_fire_department,
        ),
        const SizedBox(height: 20),
        _buildStatsSection(),
      ],
    );
  }

  Widget _buildInfoCard(String label, String value, IconData icon) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey[200]!, width: 1),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF9B59B6).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: const Color(0xFF9B59B6)),
          ),
          const SizedBox(width: 15),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF9B59B6).withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF9B59B6), width: 2),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Text(
            'Your Progress',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem(
                'Level',
                _userProfile!.level.toString(),
                Icons.star,
              ),
              _buildStatItem('XP', _userProfile!.xp.toString(), Icons.flash_on),
              _buildStatItem('Badges', '3', Icons.shield),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 32, color: const Color(0xFF9B59B6)),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: Color(0xFF9B59B6),
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildEditForm() {
    return Column(
      children: [
        TextField(
          controller: _nameController,
          decoration: InputDecoration(
            labelText: 'Name',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            prefixIcon: const Icon(Icons.person),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ageController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Age',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedGender,
                decoration: InputDecoration(
                  labelText: 'Gender',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                items: ['Male', 'Female', 'Other'].map((gender) {
                  return DropdownMenuItem(value: gender, child: Text(gender));
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedGender = value!;
                  });
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _calorieGoalController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Daily Calorie Goal',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            prefixIcon: const Icon(Icons.local_fire_department),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isEditing = false;
                  });
                  _loadProfile();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[400],
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF9B59B6),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Save',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _calorieGoalController.dispose();
    super.dispose();
  }
}

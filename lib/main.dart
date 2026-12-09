import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/account_screen.dart';
import 'screens/home_screen.dart';
import 'screens/diet_tracker_screen.dart';
import 'screens/workout_tracker_screen.dart';
import 'screens/profile_screen.dart';
import 'services/account_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    runApp(const ProjectPothos());
    return;
  }

  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_ANON_KEY');
  if (url.isEmpty || key.isEmpty) {
    runApp(const AccountSetupError('Supabase is not configured.'));
    return;
  }

  try {
    await Supabase.initialize(url: url, publishableKey: key);
    runApp(
      ProjectPothos(accounts: SupabaseAccountService(Supabase.instance.client)),
    );
  } on Exception catch (error) {
    debugPrint('Supabase initialization failed: $error');
    runApp(const AccountSetupError('Supabase could not be initialized.'));
  }
}

class ProjectPothos extends StatelessWidget {
  const ProjectPothos({super.key, this.accounts});

  final AccountService? accounts;

  @override
  Widget build(BuildContext context) {
    final service = accounts;
    if (service == null) return _buildApp(null);

    return StreamBuilder<AccountUser?>(
      stream: service.authChanges,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const AccountSetupError(
            'Could not restore your sign-in session.',
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const MaterialApp(
            home: Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }
        return _buildApp(snapshot.data);
      },
    );
  }

  Widget _buildApp(AccountUser? user) {
    return MaterialApp(
      key: ValueKey(user?.id),
      title: 'Project Pothos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
      home: MainApp(accounts: accounts, user: user),
      routes: {
        '/home': (context) => MainApp(accounts: accounts, user: user),
        '/diet': (context) => const DietTrackerScreen(),
        '/workout': (context) => const WorkoutTrackerScreen(),
        '/profile': (context) => ProfileScreen(accounts: accounts, user: user),
        if (accounts != null)
          '/account': (context) => AccountScreen(accounts: accounts!),
        if (accounts != null)
          '/account/create': (context) =>
              AccountScreen(accounts: accounts!, createAccount: true),
      },
    );
  }
}

class AccountSetupError extends StatelessWidget {
  const AccountSetupError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => runApp(const ProjectPothos()),
              child: const Text('Continue without an account'),
            ),
          ],
        ),
      ),
    ),
  );
}

class MainApp extends StatefulWidget {
  const MainApp({super.key, this.accounts, this.user});

  final AccountService? accounts;
  final AccountUser? user;

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  int _selectedIndex = 0;

  late final List<Widget> _screens = [
    HomeScreen(accounts: widget.accounts, user: widget.user),
    const DietTrackerScreen(),
    const WorkoutTrackerScreen(),
    ProfileScreen(accounts: widget.accounts, user: widget.user),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF2ECC71),
        unselectedItemColor: Colors.grey[400],
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.restaurant), label: 'Diet'),
          BottomNavigationBarItem(
            icon: Icon(Icons.fitness_center),
            label: 'Workout',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

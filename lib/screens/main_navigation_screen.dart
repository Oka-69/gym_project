import 'package:flutter/material.dart';

import '../photo_db.dart';
import '../data/exercise_recommendations.dart';
import '../models/workout_day.dart';
import '../models/workout_session.dart';
import 'home_screen.dart';
import 'main_workout_screen.dart';
import 'nearby_gyms_screen.dart';
import 'progress_screen.dart';
import '../progress_photo_screen.dart';

// Parent screen that owns app-wide workout state and switches between sections.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;
  bool _showingWorkout = false;
  bool _hasOpenedPhotos = false;
  bool _hasOpenedGyms = false;
  int _selectedWorkoutIndex = 0;

  final List<WorkoutSession> _completedWorkouts = [];

  final List<WorkoutDay> _workouts = [
    WorkoutDay(
      title: 'Upper A',
      subtitle: 'Chest, Back & Arms',
      exercises: [
        exerciseRecommendations['Chest']![0].clone(),
        exerciseRecommendations['Back']![0].clone(),
        exerciseRecommendations['Arms']![0].clone(),
      ],
    ),
    WorkoutDay(
      title: 'Lower A',
      subtitle: 'Quads & Hamstrings',
      exercises: [
        exerciseRecommendations['Legs']![0].clone(),
        exerciseRecommendations['Legs']![1].clone(),
      ],
    ),
    WorkoutDay(
      title: 'Upper B',
      subtitle: 'Shoulders & Arms',
      exercises: [
        exerciseRecommendations['Chest']![1].clone(),
        exerciseRecommendations['Shoulders']![0].clone(),
      ],
    ),
    WorkoutDay(
      title: 'Lower B',
      subtitle: 'Legs & Calves Focus',
      exercises: [exerciseRecommendations['Legs']![2].clone()],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadWorkoutHistory();
    _loadWorkoutPlans();
  }

  Future<void> _loadWorkoutPlans() async {
    try {
      final savedPlans = await PhotoDb.workoutPlans();
      if (savedPlans == null || !mounted) return;
      setState(() {
        _workouts
          ..clear()
          ..addAll(savedPlans);
      });
    } catch (error, stackTrace) {
      debugPrint('Could not load workout plans: $error\n$stackTrace');
    }
  }

  Future<void> _saveWorkoutPlans() async {
    try {
      await PhotoDb.saveWorkoutPlans(_workouts);
    } catch (error, stackTrace) {
      debugPrint('Could not save workout plans: $error\n$stackTrace');
    }
  }

  Future<void> _loadWorkoutHistory() async {
    try {
      final savedWorkouts = await PhotoDb.workoutHistory();
      if (!mounted) return;
      setState(() {
        _completedWorkouts
          ..clear()
          ..addAll(savedWorkouts);
      });
    } catch (error, stackTrace) {
      debugPrint('Could not load workout history: $error\n$stackTrace');
    }
  }

  // Keep the newest completed session at the beginning of the history list.
  Future<void> _recordWorkout(WorkoutSession session) async {
    setState(() {
      _completedWorkouts.insert(0, session);
    });
    try {
      await PhotoDb.saveWorkoutSession(session);
    } catch (error, stackTrace) {
      debugPrint('Could not save workout history: $error\n$stackTrace');
    }
  }

  void _startWorkout(int index) {
    setState(() {
      _selectedWorkoutIndex = index;
      _showingWorkout = true;
    });
  }

  void _goHome() {
    setState(() {
      _showingWorkout = false;
      _selectedIndex = 0;
    });
  }

  // Validate the name before adding a new in-memory workout plan.
  Future<void> _createWorkout(String name) async {
    if (name.trim().isEmpty) return;

    if (_workouts.any(
      (workout) => workout.title.toLowerCase() == name.trim().toLowerCase(),
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A workout with this name already exists.'),
        ),
      );
      return;
    }

    final newWorkout = WorkoutDay(
      title: name.trim(),
      subtitle: 'Custom Workout',
      exercises: [],
    );

    setState(() {
      _workouts.add(newWorkout);
    });
    await _saveWorkoutPlans();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Workout created successfully'),
        duration: const Duration(seconds: 5),
      ),
    );
  }

  Future<void> _deleteWorkout(int index) async {
    // Confirm destructive actions before changing the shared workout list.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Workout?'),
        content: Text(
          'Are you sure you want to delete "${_workouts[index].title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _workouts.removeAt(index);
        _showingWorkout = false;
        _selectedIndex = 0;
      });
      await _saveWorkoutPlans();
    }
  }

  void _openProgress() {
    setState(() {
      _selectedIndex = 1;
      _showingWorkout = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // The workout replaces the tab layout while active; otherwise IndexedStack
    // keeps the app sections alive as the selected tab changes.
    return Scaffold(
      body: _showingWorkout
          ? MainWorkoutScreen(
              key: ValueKey(_selectedWorkoutIndex),
              workouts: _workouts,
              initialDayIndex: _selectedWorkoutIndex,
              onExit: _goHome,
              onWorkoutFinished: _recordWorkout,
              onWorkoutChanged: _saveWorkoutPlans,
            )
          : IndexedStack(
              index: _selectedIndex,
              children: [
                HomeScreen(
                  workouts: _workouts,
                  onStartWorkout: _startWorkout,
                  onCreateWorkout: _createWorkout,
                  onDeleteWorkout: _deleteWorkout,
                  onOpenProgress: _openProgress,
                ),
                ProgressScreen(completedWorkouts: _completedWorkouts),
                _hasOpenedPhotos
                    ? const ProgressPhotoScreen()
                    : const SizedBox.shrink(),
                _hasOpenedGyms
                    ? const NearbyGymsScreen()
                    : const SizedBox.shrink(),
              ],
            ),
      bottomNavigationBar: _showingWorkout
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (index) {
                setState(() {
                  _selectedIndex = index;
                  if (index == 2) _hasOpenedPhotos = true;
                  if (index == 3) _hasOpenedGyms = true;
                });
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.insights_outlined),
                  selectedIcon: Icon(Icons.insights),
                  label: 'Progress',
                ),
                NavigationDestination(
                  icon: Icon(Icons.photo_library_outlined),
                  selectedIcon: Icon(Icons.photo_library),
                  label: 'Photos',
                ),
                NavigationDestination(
                  icon: Icon(Icons.location_on_outlined),
                  selectedIcon: Icon(Icons.location_on),
                  label: 'Nearby',
                ),
              ],
            ),
    );
  }
}

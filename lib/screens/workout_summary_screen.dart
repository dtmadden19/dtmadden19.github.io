import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/workout.dart';
import '../models/exercise.dart';
import '../models/set.dart';
import '../utils/one_rep_max.dart';

class WorkoutSummaryScreen extends StatefulWidget {
  final Workout workout;

  const WorkoutSummaryScreen({
    super.key,
    required this.workout,
  });

  @override
  State<WorkoutSummaryScreen> createState() => _WorkoutSummaryScreenState();
}

class _WorkoutSummaryScreenState extends State<WorkoutSummaryScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<WorkoutSet> _sets = [];
  List<Exercise> _exercises = [];
  bool _isLoading = true;
  Map<int, double?> _allTimeMax1RM = {};
  Map<int, double?> _monthlyMax1RM = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final sets = await _db.getSetsByWorkout(widget.workout.id!);
      final exercises = await _db.getAllExercises();
      
      final exerciseIds = sets.map((s) => s.exerciseId).toSet();
      
      // Get all-time and monthly max 1RM for each exercise
      final allTimeMaxes = <int, double?>{};
      final monthlyMaxes = <int, double?>{};
      
      for (final exerciseId in exerciseIds) {
        allTimeMaxes[exerciseId] = await _db.getMax1RMForExercise(exerciseId);
        monthlyMaxes[exerciseId] = await _db.getMonthlyMax1RMForExercise(
          exerciseId,
          widget.workout.startTime,
        );
      }
      
      setState(() {
        _sets = sets;
        _exercises = exercises;
        _allTimeMax1RM = allTimeMaxes;
        _monthlyMax1RM = monthlyMaxes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading workout summary: $e')),
        );
      }
    }
  }

  Map<int, double?> _calculateWorkout1RMs() {
    final workout1RMs = <int, double?>{};
    final exerciseToSets = <int, List<WorkoutSet>>{};
    
    for (final set in _sets) {
      exerciseToSets.putIfAbsent(set.exerciseId, () => []).add(set);
    }
    
    for (final entry in exerciseToSets.entries) {
      double? max1RM;
      for (final set in entry.value) {
        if (set.weight != null && set.reps != null) {
          final oneRM = calculate1RM(set.weight, set.reps);
          if (oneRM != null && (max1RM == null || oneRM > max1RM)) {
            max1RM = oneRM;
          }
        }
      }
      workout1RMs[entry.key] = max1RM;
    }
    
    return workout1RMs;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Workout Summary')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final workout1RMs = _calculateWorkout1RMs();
    final exerciseToSets = <int, List<WorkoutSet>>{};
    
    for (final set in _sets) {
      exerciseToSets.putIfAbsent(set.exerciseId, () => []).add(set);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout Summary'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Done'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Workout Header
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.workout.name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _formatDate(widget.workout.startTime),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[400],
                    ),
                  ),
                  if (widget.workout.endTime != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Duration: ${_formatDuration(widget.workout.startTime, widget.workout.endTime!)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Exercise Summaries
          ...exerciseToSets.entries.map((entry) {
            final exerciseMatches = _exercises.where((e) => e.id == entry.key);
            if (exerciseMatches.isEmpty) return const SizedBox.shrink();
            final exercise = exerciseMatches.first;
            
            final workout1RM = workout1RMs[entry.key];
            final allTimeMax = _allTimeMax1RM[entry.key];
            final monthlyMax = _monthlyMax1RM[entry.key];
            
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.name,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (workout1RM != null) ...[
                        _buildComparisonRow(
                          'Today\'s 1RM',
                          workout1RM,
                          workout1RM,
                          null,
                        ),
                        const SizedBox(height: 12),
                        if (allTimeMax != null) ...[
                          _buildComparisonRow(
                            'All-Time Max',
                            allTimeMax,
                            workout1RM,
                            allTimeMax,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (monthlyMax != null) ...[
                          _buildComparisonRow(
                            'Monthly Max',
                            monthlyMax,
                            workout1RM,
                            monthlyMax,
                          ),
                        ],
                      ] else
                        Text(
                          'No weight/reps data for 1RM calculation',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[400],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildComparisonRow(String label, double value, double? workout1RM, double? compareValue) {
    String comparison = '';
    Color? comparisonColor;
    
    if (compareValue != null && workout1RM != null) {
      final diff = workout1RM - compareValue;
      if (diff > 0) {
        comparison = '+${diff.toStringAsFixed(1)} lbs';
        comparisonColor = Colors.green;
      } else if (diff < 0) {
        comparison = '${diff.toStringAsFixed(1)} lbs';
        comparisonColor = Colors.orange;
      } else {
        comparison = 'Equal';
        comparisonColor = Colors.grey;
      }
    }
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[400],
          ),
        ),
        Row(
          children: [
            Text(
              '${value.toStringAsFixed(1)} lbs',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (comparison.isNotEmpty) ...[
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: comparisonColor?.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  comparison,
                  style: TextStyle(
                    fontSize: 12,
                    color: comparisonColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.month}/${date.day}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  String _formatDuration(DateTime start, DateTime end) {
    final duration = end.difference(start);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }
}

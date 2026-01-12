import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/workout.dart';
import '../models/exercise.dart';
import '../models/set.dart';
import '../utils/one_rep_max.dart';

class WorkoutDetailScreen extends StatefulWidget {
  final Workout workout;

  const WorkoutDetailScreen({
    super.key,
    required this.workout,
  });

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<WorkoutSet> _sets = [];
  List<Exercise> _exercises = [];
  bool _isLoading = true;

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
      setState(() {
        _sets = sets;
        _exercises = exercises;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading workout details: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Workout Details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final exerciseToSets = <int, List<WorkoutSet>>{};
    for (final set in _sets) {
      exerciseToSets.putIfAbsent(set.exerciseId, () => []).add(set);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workout Details'),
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
                    'Started: ${_formatDate(widget.workout.startTime)}',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[400],
                    ),
                  ),
                  if (widget.workout.endTime != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Ended: ${_formatDate(widget.workout.endTime!)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[400],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Duration: ${_formatDuration(widget.workout.startTime, widget.workout.endTime!)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                  if (widget.workout.notes != null && widget.workout.notes!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      widget.workout.notes!,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[300],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Exercise Details
          ...exerciseToSets.entries.map((entry) {
            final exerciseMatches = _exercises.where((e) => e.id == entry.key);
            if (exerciseMatches.isEmpty) return const SizedBox.shrink();
            final exercise = exerciseMatches.first;
            
            final exerciseSets = entry.value..sort((a, b) => a.setNumber.compareTo(b.setNumber));
            
            // Calculate max 1RM for this exercise in this workout
            double? max1RM;
            for (final set in exerciseSets) {
              if (set.weight != null && set.reps != null) {
                final oneRM = calculate1RM(set.weight, set.reps);
                if (oneRM != null && (max1RM == null || oneRM > max1RM)) {
                  max1RM = oneRM;
                }
              }
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              exercise.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (max1RM != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '1RM: ${max1RM.toStringAsFixed(1)} lbs',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.blue,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ...exerciseSets.map((set) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: Colors.blue.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Center(
                                child: Text(
                                  '${set.setNumber}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (set.weight != null)
                              Text(
                                '${set.weight!.toStringAsFixed(1)} lbs',
                                style: const TextStyle(fontSize: 16),
                              )
                            else
                              Text(
                                '-',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                            const SizedBox(width: 12),
                            if (set.reps != null)
                              Text(
                                '${set.reps} reps',
                                style: const TextStyle(fontSize: 16),
                              )
                            else
                              Text(
                                '-',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                            const Spacer(),
                            if (set.weight != null && set.reps != null)
                              Text(
                                '1RM: ${calculate1RM(set.weight, set.reps)!.toStringAsFixed(1)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[400],
                                ),
                              ),
                          ],
                        ),
                      )),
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

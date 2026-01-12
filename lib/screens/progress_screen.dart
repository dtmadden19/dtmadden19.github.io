import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/exercise.dart';
import '../widgets/progress_chart.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<Exercise> _exercises = [];
  bool _isLoading = true;
  Exercise? _selectedExercise;

  @override
  void initState() {
    super.initState();
    _loadExercises();
  }

  Future<void> _loadExercises() async {
    setState(() => _isLoading = true);
    try {
      final exercises = await _db.getAllExercises();
      setState(() {
        _exercises = exercises;
        if (exercises.isNotEmpty && _selectedExercise == null) {
          _selectedExercise = exercises.first;
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading exercises: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _exercises.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.trending_up,
                        size: 64,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No exercises yet',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.grey[600],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Create exercises and complete workouts to see progress',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[500],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Exercise Selector
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: DropdownButton<Exercise>(
                            value: _selectedExercise,
                            isExpanded: true,
                            underline: const SizedBox(),
                            items: _exercises.map((exercise) {
                              return DropdownMenuItem<Exercise>(
                                value: exercise,
                                child: Text(
                                  exercise.name,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              );
                            }).toList(),
                            onChanged: (Exercise? newValue) {
                              if (newValue != null) {
                                setState(() {
                                  _selectedExercise = newValue;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    // Progress Chart
                    Expanded(
                      child: _selectedExercise != null
                          ? SingleChildScrollView(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: ProgressChart(
                                  key: ValueKey(_selectedExercise!.id),
                                  exerciseId: _selectedExercise!.id!,
                                  exerciseName: _selectedExercise!.name,
                                ),
                              ),
                            )
                          : const SizedBox(),
                    ),
                  ],
                ),
    );
  }
}

import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/exercise.dart';
import '../models/workout.dart';
import '../models/set.dart';
import '../utils/one_rep_max.dart';
import '../utils/set_formatter.dart';
import '../widgets/progress_chart.dart';
import 'exercise_selection_screen.dart';
import 'workout_summary_screen.dart';

class WorkoutSessionScreen extends StatefulWidget {
  final Workout? workout; // Optional: if provided, resume this workout

  const WorkoutSessionScreen({super.key, this.workout});

  @override
  State<WorkoutSessionScreen> createState() => _WorkoutSessionScreenState();
}

class _WorkoutSessionScreenState extends State<WorkoutSessionScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  Workout? _currentWorkout;
  List<WorkoutSet> _sets = [];
  bool _isLoading = true;
  bool _showProgressCharts = true;
  final Map<int, bool> _collapsedExercises = {}; // exerciseId -> isCollapsed
  final Map<String, GlobalKey<_SetRowState>> _setRowKeys = {}; // unique key -> GlobalKey
  final TextEditingController _workoutNameController = TextEditingController(
    text: 'Workout ${DateTime.now().toString().substring(0, 16)}',
  );

  @override
  void initState() {
    super.initState();
    if (widget.workout != null) {
      _currentWorkout = widget.workout;
      _workoutNameController.text = widget.workout!.name;
      _loadExistingWorkout();
    } else {
      _initializeWorkout();
    }
  }

  Future<void> _initializeWorkout() async {
    setState(() => _isLoading = true);
    try {
      final workout = Workout(
        name: _workoutNameController.text,
        startTime: DateTime.now(),
        createdAt: DateTime.now(),
      );
      _currentWorkout = await _db.createWorkout(workout);
      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e, stackTrace) {
      debugPrint('Error initializing workout: $e');
      debugPrint('Stack trace: $stackTrace');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error initializing workout: $e'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _loadExistingWorkout() async {
    setState(() => _isLoading = true);
    try {
      if (_currentWorkout?.id != null) {
        final sets = await _db.getSetsByWorkout(_currentWorkout!.id!);
        if (mounted) {
          setState(() {
            _sets = sets;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      debugPrint('Error loading existing workout: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading workout: $e'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _selectExercise() async {
    if (_currentWorkout == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Workout is still initializing. Please wait...'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    try {
      final exercise = await Navigator.of(context).push<Exercise>(
        MaterialPageRoute(
          builder: (context) => const ExerciseSelectionScreen(),
        ),
      );

      if (exercise != null && mounted) {
        _addSetForExercise(exercise);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening exercise selection: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _addSetForExercise(Exercise exercise) async {
    if (exercise.id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Exercise must be saved before adding sets')),
      );
      return;
    }

    // Auto-save the previous set if it exists
    final existingSetsForExercise = _sets
        .where((s) => s.exerciseId == exercise.id)
        .toList();
    
    if (existingSetsForExercise.isNotEmpty) {
      // Find the last set for this exercise
      existingSetsForExercise.sort((a, b) => b.setNumber.compareTo(a.setNumber));
      final lastSet = existingSetsForExercise.first;
      
      // Get the key for the last set and auto-save it
      final setKey = _getSetKey(lastSet);
      final setRowKey = _setRowKeys[setKey];
      if (setRowKey?.currentState != null) {
        await setRowKey!.currentState!._autoSave();
      }
    }

    setState(() {
      final maxSetNumber = existingSetsForExercise.isEmpty
          ? 0
          : existingSetsForExercise.map((s) => s.setNumber).reduce((a, b) => a > b ? a : b);
      final nextSetNumber = maxSetNumber + 1;

      _sets.add(WorkoutSet(
        workoutId: _currentWorkout!.id!,
        exerciseId: exercise.id!,
        setNumber: nextSetNumber,
        createdAt: DateTime.now(),
      ));
    });
  }

  String _getSetKey(WorkoutSet set) {
    // Create a unique key for the set
    return '${set.exerciseId}_${set.setNumber}_${set.id ?? set.createdAt.millisecondsSinceEpoch}';
  }

  Future<void> _saveSet(WorkoutSet set, double? weight, int? reps) async {
    try {
      final updatedSet = set.copyWith(
        weight: weight,
        reps: reps,
      );
      
      if (set.id == null) {
        final createdSet = await _db.createSet(updatedSet);
        setState(() {
          final index = _sets.indexOf(set);
          _sets[index] = createdSet;
        });
      } else {
        await _db.updateSet(updatedSet);
        setState(() {
          final index = _sets.indexOf(set);
          _sets[index] = updatedSet;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving set: $e')),
        );
      }
    }
  }

  Future<void> _deleteSet(WorkoutSet set) async {
    if (set.id != null) {
      try {
        await _db.deleteSet(set.id!);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting set: $e')),
          );
        }
        return;
      }
    }
    setState(() {
      _sets.remove(set);
    });
  }

  Future<void> _finishWorkout() async {
    if (_currentWorkout == null) return;

    try {
      final updatedWorkout = _currentWorkout!.copyWith(
        endTime: DateTime.now(),
      );
      await _db.updateWorkout(updatedWorkout);

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => WorkoutSummaryScreen(workout: updatedWorkout),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error finishing workout: $e')),
        );
      }
    }
  }

  Future<void> _deleteWorkout() async {
    if (_currentWorkout == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Workout'),
        content: Text(
          'Are you sure you want to delete "${_currentWorkout!.name}"? This will also delete all sets associated with this workout.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && _currentWorkout?.id != null) {
      try {
        // Delete all sets first (they have foreign key to workout)
        for (final set in _sets) {
          if (set.id != null) {
            await _db.deleteSet(set.id!);
          }
        }
        // Then delete the workout
        await _db.deleteWorkout(_currentWorkout!.id!);
        if (mounted) {
          Navigator.of(context).pop(); // Go back to home screen
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Workout deleted')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting workout: $e')),
          );
        }
      }
    }
  }

  Future<void> _updateWorkoutName() async {
    if (_currentWorkout == null) return;

    try {
      final updatedWorkout = _currentWorkout!.copyWith(
        name: _workoutNameController.text,
      );
      await _db.updateWorkout(updatedWorkout);
      setState(() {
        _currentWorkout = updatedWorkout;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating workout name: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _workoutNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Workout'),
        actions: [
          IconButton(
            icon: Icon(_showProgressCharts ? Icons.show_chart : Icons.visibility_off),
            onPressed: () {
              setState(() {
                _showProgressCharts = !_showProgressCharts;
              });
            },
            tooltip: _showProgressCharts ? 'Hide Progress Charts' : 'Show Progress Charts',
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _deleteWorkout,
            tooltip: 'Delete Workout',
          ),
          IconButton(
            icon: const Icon(Icons.check),
            onPressed: _finishWorkout,
            tooltip: 'Finish Workout',
          ),
        ],
      ),
      body: _sets.isEmpty
          ? SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Workout Name Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: TextField(
                          controller: _workoutNameController,
                          decoration: const InputDecoration(
                            labelText: 'Workout Name',
                            border: OutlineInputBorder(),
                          ),
                          onSubmitted: (_) => _updateWorkoutName(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Add Exercise Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: (_isLoading || _currentWorkout == null) ? null : _selectExercise,
                        icon: const Icon(Icons.add),
                        label: const Text('Add Exercise'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 48),
                    // Empty State
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.fitness_center,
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
                          'Tap "Add Exercise" to get started',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 48),
                    // Complete Workout Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _finishWorkout,
                        icon: const Icon(Icons.check, size: 24),
                        label: const Text(
                          'Complete Workout',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : FutureBuilder<List<Exercise>>(
              future: _db.getAllExercises(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final exercises = snapshot.data!;
                final groupedSets = <int, List<WorkoutSet>>{};
                
                for (final set in _sets) {
                  groupedSets.putIfAbsent(set.exerciseId, () => []).add(set);
                }

                return SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Workout Name Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: TextField(
                              controller: _workoutNameController,
                              decoration: const InputDecoration(
                                labelText: 'Workout Name',
                                border: OutlineInputBorder(),
                              ),
                              onSubmitted: (_) => _updateWorkoutName(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Add Exercise Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: (_isLoading || _currentWorkout == null) ? null : _selectExercise,
                            icon: const Icon(Icons.add),
                            label: const Text('Add Exercise'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Sets List
                        ...groupedSets.keys.map((exerciseId) {
                          final exerciseSets = groupedSets[exerciseId]!..sort((a, b) => a.setNumber.compareTo(b.setNumber));
                          final exerciseMatches = exercises.where((e) => e.id == exerciseId);
                          if (exerciseMatches.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          final exercise = exerciseMatches.first;
                          final isCollapsed = _collapsedExercises[exercise.id] ?? false;

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 24),
                            child: Card(
                              child: Column(
                                children: [
                                  // Exercise Header (always visible)
                                  InkWell(
                                    onTap: () {
                                      setState(() {
                                        _collapsedExercises[exercise.id!] = !isCollapsed;
                                      });
                                    },
                                    child: FutureBuilder<List<WorkoutSet>>(
                                      future: _db.getMostRecentWorkoutSetsForExercise(exercise.id!),
                                      builder: (context, snapshot) {
                                        final recentSetsText = snapshot.hasData && snapshot.data!.isNotEmpty
                                            ? formatSetsDisplay(snapshot.data!)
                                            : null;
                                        
                                        return Padding(
                                          padding: const EdgeInsets.all(20.0),
                                          child: Row(
                                            children: [
                                              Expanded(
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
                                                    if (recentSetsText != null && recentSetsText.isNotEmpty) ...[
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        'Last: $recentSetsText',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          color: Colors.grey[400],
                                                          fontStyle: FontStyle.italic,
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.delete_outline),
                                                onPressed: () {
                                                  for (final set in exerciseSets) {
                                                    _deleteSet(set);
                                                  }
                                                },
                                                tooltip: 'Delete Exercise',
                                              ),
                                              Icon(
                                                isCollapsed ? Icons.expand_more : Icons.expand_less,
                                                color: Colors.grey[400],
                                              ),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  // Exercise Content (collapsible)
                                  if (!isCollapsed)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          ...exerciseSets.map((set) {
                                            final setKey = _getSetKey(set);
                                            _setRowKeys.putIfAbsent(setKey, () => GlobalKey<_SetRowState>());
                                            return _SetRow(
                                              key: _setRowKeys[setKey],
                                              set: set,
                                              onSave: (weight, reps) => _saveSet(set, weight, reps),
                                            );
                                          }),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: OutlinedButton.icon(
                                                  onPressed: () => _addSetForExercise(exercise),
                                                  icon: const Icon(Icons.add, size: 18),
                                                  label: const Text(
                                                    'Add Set',
                                                    style: TextStyle(fontSize: 14),
                                                  ),
                                                  style: OutlinedButton.styleFrom(
                                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              OutlinedButton.icon(
                                                onPressed: () {
                                                  setState(() {
                                                    _collapsedExercises[exercise.id!] = true;
                                                  });
                                                },
                                                icon: const Icon(Icons.check_circle_outline, size: 18),
                                                label: const Text(
                                                  'Complete',
                                                  style: TextStyle(fontSize: 14),
                                                ),
                                                style: OutlinedButton.styleFrom(
                                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (_showProgressCharts) ...[
                                            const SizedBox(height: 16),
                                            // Progress Chart
                                            ProgressChart(
                                              key: ValueKey('progress_${exercise.id}_${_sets.length}'),
                                              exerciseId: exercise.id!,
                                              exerciseName: exercise.name,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 24),
                        // Complete Workout Button at Bottom
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _finishWorkout,
                            icon: const Icon(Icons.check, size: 24),
                            label: const Text(
                              'Complete Workout',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _SetRow extends StatefulWidget {
  final WorkoutSet set;
  final Function(double?, int?) onSave;

  const _SetRow({
    super.key,
    required this.set,
    required this.onSave,
  });

  @override
  State<_SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<_SetRow> {
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _repsController = TextEditingController();
  final FocusNode _weightFocusNode = FocusNode();
  final FocusNode _repsFocusNode = FocusNode();
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _weightController.text = widget.set.weight?.toString() ?? '';
    _repsController.text = widget.set.reps?.toString() ?? '';
    _weightController.addListener(_onChanged);
    _repsController.addListener(_onChanged);
    
    // Set up focus node transitions
    _weightFocusNode.addListener(() {
      if (!_weightFocusNode.hasFocus && _weightController.text.isNotEmpty) {
        // Auto-save when weight field loses focus
        _autoSave();
      }
    });
    
    _repsFocusNode.addListener(() {
      if (!_repsFocusNode.hasFocus && _repsController.text.isNotEmpty) {
        // Auto-save when reps field loses focus
        _autoSave();
      }
    });
  }

  void _onChanged() {
    if (!_hasChanges) {
      setState(() => _hasChanges = true);
    }
  }

  void _save() {
    final weight = _weightController.text.isEmpty
        ? null
        : double.tryParse(_weightController.text);
    final reps = _repsController.text.isEmpty
        ? null
        : int.tryParse(_repsController.text);

    widget.onSave(weight, reps);
    setState(() => _hasChanges = false);
    
    FocusScope.of(context).unfocus();
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Set saved'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _autoSave() async {
    final weight = _weightController.text.isEmpty
        ? null
        : double.tryParse(_weightController.text);
    final reps = _repsController.text.isEmpty
        ? null
        : int.tryParse(_repsController.text);
    
    // Only auto-save if there are actual values entered
    if (weight != null || reps != null) {
      widget.onSave(weight, reps);
      setState(() => _hasChanges = false);
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _repsController.dispose();
    _weightFocusNode.dispose();
    _repsFocusNode.dispose();
    super.dispose();
  }

  double? _calculateCurrent1RM() {
    final weight = _weightController.text.isEmpty
        ? null
        : double.tryParse(_weightController.text);
    final reps = _repsController.text.isEmpty
        ? null
        : int.tryParse(_repsController.text);
    return calculate1RM(weight, reps);
  }

  @override
  Widget build(BuildContext context) {
    final current1RM = _calculateCurrent1RM();
    final saved1RM = calculate1RM(widget.set.weight, widget.set.reps);
    final display1RM = current1RM ?? saved1RM;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Mobile-optimized layout: Stack inputs vertically on small screens
          LayoutBuilder(
            builder: (context, constraints) {
              final isMobile = constraints.maxWidth < 600;
              
              if (isMobile) {
                // Mobile layout: vertical stack
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Text(
                              '${widget.set.setNumber}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _weightController,
                            focusNode: _weightFocusNode,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Weight (lbs)',
                              isDense: true,
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            ),
                            onSubmitted: (_) {
                              _weightFocusNode.unfocus();
                              _repsFocusNode.requestFocus();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: Icon(
                            _hasChanges ? Icons.save : Icons.check_circle,
                            color: _hasChanges ? Colors.orange : Colors.green,
                          ),
                          onPressed: _hasChanges ? _save : null,
                          tooltip: 'Save',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.only(left: 52),
                      child: TextField(
                        controller: _repsController,
                        focusNode: _repsFocusNode,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Reps',
                          isDense: true,
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        ),
                        onSubmitted: (_) {
                          _repsFocusNode.unfocus();
                          if (_hasChanges) {
                            _save();
                          }
                        },
                      ),
                    ),
                  ],
                );
              } else {
                // Desktop layout: horizontal row
                return Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          '${widget.set.setNumber}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _weightController,
                        focusNode: _weightFocusNode,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Weight (lbs)',
                          isDense: true,
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        ),
                        onSubmitted: (_) {
                          _weightFocusNode.unfocus();
                          _repsFocusNode.requestFocus();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _repsController,
                        focusNode: _repsFocusNode,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Reps',
                          isDense: true,
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        ),
                        onSubmitted: (_) {
                          _repsFocusNode.unfocus();
                          if (_hasChanges) {
                            _save();
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      icon: Icon(
                        _hasChanges ? Icons.save : Icons.check_circle,
                        color: _hasChanges ? Colors.orange : Colors.green,
                      ),
                      onPressed: _hasChanges ? _save : null,
                      tooltip: 'Save',
                    ),
                  ],
                );
              }
            },
          ),
          if (display1RM != null)
            Padding(
              padding: const EdgeInsets.only(left: 52, top: 4),
              child: Text(
                '1RM: ${display1RM.toStringAsFixed(1)} lbs',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[400],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

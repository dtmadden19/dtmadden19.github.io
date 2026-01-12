import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/exercise.dart';
import 'exercise_creation_dialog.dart';
import 'exercise_rename_dialog.dart';

class ExerciseSelectionScreen extends StatefulWidget {
  const ExerciseSelectionScreen({super.key});

  @override
  State<ExerciseSelectionScreen> createState() => _ExerciseSelectionScreenState();
}

class _ExerciseSelectionScreenState extends State<ExerciseSelectionScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<Exercise> _exercises = [];
  List<Exercise> _filteredExercises = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();
  String? _selectedMuscleGroup;

  @override
  void initState() {
    super.initState();
    _loadExercises();
    _searchController.addListener(_filterExercises);
  }

  Future<void> _loadExercises() async {
    setState(() => _isLoading = true);
    try {
      final exercises = await _db.getAllExercises();
      setState(() {
        _exercises = exercises;
        _filteredExercises = exercises;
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

  void _filterExercises() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      var filtered = _exercises;
      
      // Filter by muscle group
      if (_selectedMuscleGroup != null) {
        filtered = filtered.where((exercise) => 
          exercise.muscleGroup == _selectedMuscleGroup
        ).toList();
      }
      
      // Filter by search query
      if (query.isNotEmpty) {
        filtered = filtered.where((exercise) =>
          exercise.name.toLowerCase().contains(query) ||
          (exercise.muscleGroup?.toLowerCase().contains(query) ?? false)
        ).toList();
      }
      
      _filteredExercises = filtered;
    });
  }

  List<String> _getMuscleGroups() {
    final groups = _exercises
        .where((e) => e.muscleGroup != null && e.muscleGroup!.isNotEmpty)
        .map((e) => e.muscleGroup!)
        .toSet()
        .toList()
      ..sort();
    return groups;
  }

  Future<void> _createNewExercise() async {
    final exercise = await showDialog<Exercise>(
      context: context,
      builder: (context) => const ExerciseCreationDialog(),
    );

    if (exercise != null) {
      try {
        final createdExercise = await _db.createExercise(exercise);
        await _loadExercises();
        if (mounted) {
          Navigator.of(context).pop(createdExercise);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error creating exercise: $e')),
          );
        }
      }
    }
  }

  Future<void> _renameExercise(Exercise exercise) async {
    final updatedExercise = await showDialog<Exercise>(
      context: context,
      builder: (context) => ExerciseRenameDialog(exercise: exercise),
    );

    if (updatedExercise != null) {
      try {
        await _db.updateExercise(updatedExercise);
        await _loadExercises();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Exercise renamed successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error renaming exercise: $e')),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Exercise'),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search exercises...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Theme.of(context).inputDecorationTheme.fillColor,
              ),
            ),
          ),
          
          // Muscle Group Filter
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                const Icon(Icons.filter_list, size: 20, color: Colors.grey),
                const SizedBox(width: 8),
                const Text(
                  'Muscle Group:',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButton<String>(
                    value: _selectedMuscleGroup,
                    isExpanded: true,
                    hint: const Text('All'),
                    underline: Container(),
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('All'),
                      ),
                      ..._getMuscleGroups().map((group) => 
                        DropdownMenuItem<String>(
                          value: group,
                          child: Text(group),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedMuscleGroup = value;
                        _filterExercises();
                      });
                    },
                  ),
                ),
                if (_selectedMuscleGroup != null)
                  IconButton(
                    icon: const Icon(Icons.clear, size: 20),
                    onPressed: () {
                      setState(() {
                        _selectedMuscleGroup = null;
                        _filterExercises();
                      });
                    },
                    tooltip: 'Clear filter',
                  ),
              ],
            ),
          ),

          // Create New Exercise Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _createNewExercise,
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Create New Exercise'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(color: Colors.blue),
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Exercise List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredExercises.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 64,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _exercises.isEmpty
                                  ? 'No exercises yet'
                                  : 'No exercises found',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _exercises.isEmpty
                                  ? 'Create your first exercise to get started'
                                  : 'Try a different search term',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _filteredExercises.length,
                        itemBuilder: (context, index) {
                          final exercise = _filteredExercises[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                                title: Text(
                                  exercise.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: exercise.muscleGroup != null
                                    ? Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          exercise.muscleGroup!,
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey[400],
                                          ),
                                        ),
                                      )
                                    : null,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, size: 20),
                                      onPressed: () => _renameExercise(exercise),
                                      tooltip: 'Rename',
                                    ),
                                    const Icon(Icons.chevron_right),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.of(context).pop(exercise);
                                },
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

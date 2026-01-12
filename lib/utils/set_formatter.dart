import '../models/set.dart';

/// Formats a list of sets as a string like "8 x 35 lb; 6 x 40 lb; 4 x 45 lb"
String formatSetsDisplay(List<WorkoutSet> sets) {
  if (sets.isEmpty) return '';
  
  final formatted = sets
      .where((set) => set.weight != null && set.reps != null)
      .map((set) => '${set.reps} x ${set.weight!.toStringAsFixed(0)} lb')
      .join('; ');
  
  return formatted;
}

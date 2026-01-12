/// Calculates 1RM (One Rep Max) using the Brzycki formula
/// Formula: 1RM = weight × (1 + reps/30)
double? calculate1RM(double? weight, int? reps) {
  if (weight == null || reps == null || weight <= 0 || reps <= 0) {
    return null;
  }
  return weight * (1 + reps / 30);
}

/// Calculates weight for a given 1RM and rep count (reverse of Brzycki formula)
/// Formula: weight = 1RM / (1 + reps/30)
double? calculateWeightFrom1RM(double? oneRM, int reps) {
  if (oneRM == null || oneRM <= 0 || reps <= 0) {
    return null;
  }
  return oneRM / (1 + reps / 30);
}

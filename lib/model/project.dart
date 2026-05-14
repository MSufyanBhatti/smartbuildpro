class Project {
  String id;
  String name;
  String location;
  double totalBudget;   // Project ka kul budget
  double spentAmount;   // Kitna paisa kharch ho gaya
  double progress;      // Progress (0.0 se 1.0 tak, e.g., 0.5 = 50%)

  Project({
    required this.id,
    required this.name,
    required this.location,
    this.totalBudget = 0.0,
    this.spentAmount = 0.0,
    this.progress = 0.0,
  });
}
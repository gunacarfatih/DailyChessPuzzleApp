class ProfileAchievement {
  final String id;
  final String title;
  final String description;
  final bool unlocked;
  final int progress;
  final int goal;
  final DateTime? unlockedAtUtc;

  const ProfileAchievement({
    required this.id,
    required this.title,
    required this.description,
    required this.unlocked,
    required this.progress,
    required this.goal,
    required this.unlockedAtUtc,
  });

  factory ProfileAchievement.fromJson(Map<String, dynamic> json) {
    return ProfileAchievement(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      unlocked: json['unlocked'] as bool,
      progress: (json['progress'] as num).toInt(),
      goal: (json['goal'] as num).toInt(),
      unlockedAtUtc: json['unlockedAtUtc'] == null
          ? null
          : DateTime.parse(json['unlockedAtUtc'] as String).toUtc(),
    );
  }

  double get progressRatio {
    if (unlocked) return 1.0;
    if (goal <= 0) return 0.0;

    return (progress / goal).clamp(0.0, 1.0).toDouble();
  }

  int get progressPercentage {
    return (progressRatio * 100).round();
  }
}

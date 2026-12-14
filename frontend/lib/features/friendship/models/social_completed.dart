class SocialCompleted {
  const SocialCompleted({required this.completed});

  final bool completed;

  factory SocialCompleted.fromJson(Map<String, dynamic> json) {
    return SocialCompleted(completed: json['completed'] as bool);
  }
}

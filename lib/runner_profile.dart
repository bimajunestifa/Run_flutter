class RunnerProfile {
  const RunnerProfile({this.name = '', this.weeklyKm = 10});

  final String name;
  final int weeklyKm;

  String get displayName => name.isEmpty ? 'Pelari' : name;

  Map<String, Object> toJson() => {'name': name, 'weeklyKm': weeklyKm};

  factory RunnerProfile.fromJson(Map<String, dynamic> json) => RunnerProfile(
    name: (json['name'] as String? ?? '').trim(),
    weeklyKm: (json['weeklyKm'] as num? ?? 10).round().clamp(1, 300),
  );
}

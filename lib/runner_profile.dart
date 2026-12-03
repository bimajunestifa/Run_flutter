import 'dart:convert';
import 'dart:typed_data';

class RunnerProfile {
  const RunnerProfile({this.name = '', this.weeklyKm = 10, this.photo});

  final String name;
  final int weeklyKm;
  final Uint8List? photo;

  String get displayName => name.isEmpty ? 'Pelari' : name;

  Map<String, Object> toJson() => {
    'name': name,
    'weeklyKm': weeklyKm,
    if (photo != null) 'photo': base64Encode(photo!),
  };

  factory RunnerProfile.fromJson(Map<String, dynamic> json) => RunnerProfile(
    name: (json['name'] as String? ?? '').trim(),
    weeklyKm: (json['weeklyKm'] as num? ?? 10).round().clamp(1, 300),
    photo: _decodePhoto(json['photo']),
  );

  static Uint8List? _decodePhoto(Object? value) {
    if (value is! String || value.isEmpty) return null;
    try {
      return base64Decode(value);
    } on FormatException {
      return null;
    }
  }
}

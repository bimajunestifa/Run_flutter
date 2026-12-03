import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.photo,
    required this.size,
    required this.fallback,
  });

  final Uint8List? photo;
  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final bytes = photo;
    if (bytes == null) return fallback;
    return SizedBox.square(
      dimension: size,
      child: ClipOval(
        child: Image.memory(
          bytes,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => Center(child: fallback),
        ),
      ),
    );
  }
}

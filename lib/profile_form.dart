import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'profile_avatar.dart';
import 'profile_photo_crop.dart';
import 'runner_profile.dart';

class ProfileForm extends StatefulWidget {
  const ProfileForm({super.key, required this.profile});
  final RunnerProfile profile;

  @override
  State<ProfileForm> createState() => ProfileFormState();
}

class ProfileFormState extends State<ProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _goal = TextEditingController(
    text: widget.profile.weeklyKm.toString(),
  );
  late Uint8List? _photo = widget.profile.photo;
  bool _pickingPhoto = false;
  String? _photoError;

  Future<void> _pickPhoto() async {
    setState(() {
      _pickingPhoto = true;
      _photoError = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1536,
        maxHeight: 1536,
        imageQuality: 90,
      );
      if (file == null || !mounted) return;
      if (await file.length() > 12 * 1024 * 1024) {
        if (mounted) {
          setState(() => _photoError = 'Pilih foto yang lebih kecil.');
        }
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final codec = await ui.instantiateImageCodecWithSize(
        await ui.ImmutableBuffer.fromUint8List(bytes),
        getTargetSize: (width, height) {
          if (width >= height && width > 1536) {
            return const ui.TargetImageSize(width: 1536);
          }
          if (height > 1536) return const ui.TargetImageSize(height: 1536);
          return const ui.TargetImageSize();
        },
      );
      try {
        final image = (await codec.getNextFrame()).image;
        try {
          if (!mounted) return;
          final route = MaterialPageRoute<Uint8List>(
            builder: (_) => ProfilePhotoCrop(image: image),
          );
          final cropped = await Navigator.of(context).push(route);
          await route.completed;
          if (mounted && cropped != null) setState(() => _photo = cropped);
        } finally {
          image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } catch (_) {
      if (mounted) setState(() => _photoError = 'Foto tidak bisa dibuka.');
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _goal.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      RunnerProfile(
        name: _name.text.trim(),
        weeklyKm: int.parse(_goal.text.trim()),
        photo: _photo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit profil & target'),
    content: SingleChildScrollView(
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ProfileAvatar(
              photo: _photo,
              size: 64,
              fallback: const CircleAvatar(
                radius: 32,
                child: Icon(Icons.person_outline_rounded),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: _pickingPhoto ? null : _pickPhoto,
                  icon: const Icon(Icons.photo_outlined),
                  label: Text(_photo == null ? 'Pilih foto' : 'Ganti foto'),
                ),
                if (_photo != null)
                  TextButton(
                    onPressed: _pickingPhoto
                        ? null
                        : () => setState(() {
                            _photo = null;
                            _photoError = null;
                          }),
                    child: const Text('Hapus foto'),
                  ),
              ],
            ),
            if (_photoError case final error?) Text(error),
            TextFormField(
              controller: _name,
              maxLength: 30,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama panggilan'),
            ),
            TextFormField(
              controller: _goal,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Target mingguan',
                suffixText: 'km',
              ),
              validator: (raw) {
                final value = int.tryParse(raw?.trim() ?? '');
                return value == null || value < 1 || value > 300
                    ? 'Masukkan 1–300 km.'
                    : null;
              },
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: _pickingPhoto ? null : _submit,
        child: const Text('Simpan'),
      ),
    ],
  );
}

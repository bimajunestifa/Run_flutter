import 'package:material_ui/material_ui.dart';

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
      FilledButton(onPressed: _submit, child: const Text('Simpan')),
    ],
  );
}

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'app_theme.dart';
import 'app_widgets.dart';
import 'profile_avatar.dart';
import 'profile_form.dart';
import 'profile_trend.dart';
import 'run_details.dart';
import 'runner_profile.dart';
import 'training_stats.dart';
import 'tracker.dart';

enum _ProfileTab { progress, activity, records }

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.profile,
    required this.runs,
    required this.onSave,
  });
  final RunnerProfile profile;
  final List<RunSummary> runs;
  final ValueChanged<RunnerProfile> onSave;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  _ProfileTab _tab = _ProfileTab.progress;
  bool _sharing = false;

  Future<void> _edit(BuildContext context) async {
    final updated = await showDialog<RunnerProfile>(
      context: context,
      builder: (_) => ProfileForm(profile: widget.profile),
    );
    if (updated != null && context.mounted) widget.onSave(updated);
  }

  Future<void> _share(BuildContext anchor, TrainingStats stats) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final box = anchor.findRenderObject()! as RenderBox;
      await SharePlus.instance.share(
        ShareParams(
          text:
              '${widget.profile.displayName} · coTaRun\n'
              '${stats.totals.count} aktivitas · ${km(stats.totals.meters)} km\n'
              'Minggu ini ${km(stats.thisWeek.meters)} dari ${widget.profile.weeklyKm} km.',
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ringkasan profil belum bisa dibagikan.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = TrainingStats(widget.runs, DateTime.now());
    final name = widget.profile.displayName;
    return ListView(
      key: const PageStorageKey('runner-profile'),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 26),
      children: [
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: [Color(0xff142e24), Color(0xff2d533d)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ProfileAvatar(
                    photo: widget.profile.photo,
                    size: 54,
                    fallback: CircleAvatar(
                      radius: 27,
                      foregroundColor: ink,
                      backgroundColor: lime,
                      child: Text(
                        name.characters.first.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            height: 1.06,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${stats.totals.count} aktivitas',
                          style: const TextStyle(color: Color(0xffd1e3d6)),
                        ),
                      ],
                    ),
                  ),
                  Builder(
                    builder: (buttonContext) => IconButton.filledTonal(
                      tooltip: 'Bagikan ringkasan profil',
                      onPressed: _sharing
                          ? null
                          : () => _share(buttonContext, stats),
                      icon: const Icon(Icons.ios_share_rounded),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: Color(0xffffa072),
                    size: 20,
                  ),
                  Text(
                    stats.streak > 0
                        ? '${stats.streak} minggu berturut-turut'
                        : 'Belum ada minggu beruntun',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              FilledButton.icon(
                onPressed: () => _edit(context),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 43)),
                icon: const Icon(Icons.edit_outlined, size: 19),
                label: const Text('Edit profil & target'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 7,
          runSpacing: 4,
          children: [
            for (final (tab, label) in [
              (_ProfileTab.progress, 'Progres'),
              (_ProfileTab.activity, 'Aktivitas'),
              (_ProfileTab.records, 'Rekor'),
            ])
              ChoiceChip(
                label: Text(label),
                selected: tab == _tab,
                selectedColor: lime,
                onSelected: (_) => setState(() => _tab = tab),
              ),
          ],
        ),
        const SizedBox(height: 12),
        ...switch (_tab) {
          _ProfileTab.progress => [
            _WeekSummary(
              totals: stats.thisWeek,
              target: widget.profile.weeklyKm,
            ),
            const SizedBox(height: 12),
            ProfileTrend(stats: stats),
          ],
          _ProfileTab.activity => [
            const SectionTitle('Riwayat lari'),
            const SizedBox(height: 9),
            if (widget.runs.isEmpty)
              const Panel(
                child: Text('Aktivitas yang kamu simpan akan muncul di sini.'),
              )
            else
              for (final run in widget.runs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Panel(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.directions_run_rounded),
                      title: Text('${km(run.meters)} km'),
                      subtitle: Text(
                        '${run.date.day}/${run.date.month}/${run.date.year} · ${clock(run.duration)}',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showRun(context, run),
                    ),
                  ),
                ),
          ],
          _ProfileTab.records => [
            const SectionTitle('Rekor pribadi'),
            const SizedBox(height: 9),
            _RecordRow(
              icon: Icons.straighten_rounded,
              label: 'Lari terjauh',
              value: stats.longest == null
                  ? '—'
                  : '${km(stats.longest!.meters)} km',
              run: stats.longest,
            ),
            const SizedBox(height: 7),
            _RecordRow(
              icon: Icons.speed_rounded,
              label: 'Pace tercepat · minimal 1 km',
              value: stats.fastest == null
                  ? '—'
                  : pace(stats.fastest!.meters, stats.fastest!.duration),
              run: stats.fastest,
            ),
            const SizedBox(height: 15),
            const SectionTitle('Total sejak mulai'),
            const SizedBox(height: 9),
            _TotalsRow(totals: stats.totals),
          ],
        },
      ],
    );
  }
}

class _WeekSummary extends StatelessWidget {
  const _WeekSummary({required this.totals, required this.target});
  final TrainingTotals totals;
  final int target;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Minggu ini'),
        const SizedBox(height: 10),
        _TotalsRow(totals: totals),
        const SizedBox(height: 13),
        Text(
          'Target ${km(totals.meters)} / $target km',
          style: const TextStyle(color: muted),
        ),
        const SizedBox(height: 5),
        LinearProgressIndicator(
          value: (totals.meters / (target * 1000)).clamp(0.0, 1.0),
          borderRadius: BorderRadius.circular(7),
          minHeight: 5,
          semanticsLabel: 'Target jarak mingguan',
        ),
      ],
    ),
  );
}

class _TotalsRow extends StatelessWidget {
  const _TotalsRow({required this.totals});
  final TrainingTotals totals;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (title, value) in [
        ('Jarak', '${km(totals.meters)} km'),
        ('Durasi', clock(totals.duration)),
        ('Aktivitas', totals.count.toString()),
      ])
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: muted, fontSize: 12)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.run,
  });
  final IconData icon;
  final String label;
  final String value;
  final RunSummary? run;

  @override
  Widget build(BuildContext context) => Panel(
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(
        value,
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
      trailing: run == null ? null : const Icon(Icons.chevron_right_rounded),
      onTap: run == null ? null : () => showRun(context, run!),
    ),
  );
}

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'app_widgets.dart';
import 'profile_avatar.dart';
import 'route_art.dart';
import 'run_details.dart';
import 'runner_profile.dart';
import 'tracker.dart';
import 'weekly_activity.dart';

class Dashboard extends StatelessWidget {
  const Dashboard({
    super.key,
    required this.runs,
    required this.profile,
    required this.onRun,
    required this.onProfile,
    this.recording = false,
  });
  final List<RunSummary> runs;
  final RunnerProfile profile;
  final VoidCallback onRun;
  final VoidCallback onProfile;
  final bool recording;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 13, 20, 22),
    children: [
      Row(
        children: [
          const Flexible(
            child: FittedBox(fit: BoxFit.scaleDown, child: Brand()),
          ),
          const Spacer(),
          IconButton.filledTonal(
            onPressed: onProfile,
            tooltip: 'Buka profil',
            icon: ProfileAvatar(
              photo: profile.photo,
              size: 32,
              fallback: const Icon(Icons.person_outline_rounded),
            ),
          ),
        ],
      ),
      const SizedBox(height: 15),
      Text(
        'Halo, ${profile.displayName}',
        style: const TextStyle(
          fontSize: 29,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.2,
          height: 1.05,
        ),
      ),
      const SizedBox(height: 13),
      _RunHero(onRun: onRun, recording: recording),
      const SizedBox(height: 20),
      const SectionTitle('Minggu ini'),
      const SizedBox(height: 9),
      WeeklyActivity(runs: runs, targetKm: profile.weeklyKm),
      const SizedBox(height: 22),
      const SectionTitle('Riwayat lari'),
      const SizedBox(height: 9),
      if (runs.isEmpty)
        const Panel(
          child: Row(
            children: [
              Icon(Icons.history_rounded, color: muted),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Lari yang kamu simpan akan muncul di sini.',
                  style: TextStyle(color: muted),
                ),
              ),
            ],
          ),
        )
      else
        for (final run in runs)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: _RouteTile(run: run),
                title: Text(
                  '${km(run.meters)} km',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${run.date.day}/${run.date.month}/${run.date.year}  ·  ${clock(run.duration)}',
                  style: const TextStyle(color: muted),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showRun(context, run),
              ),
            ),
          ),
    ],
  );
}

class _RunHero extends StatelessWidget {
  const _RunHero({required this.onRun, required this.recording});
  final VoidCallback onRun;
  final bool recording;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(17, 11, 17, 16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(25),
      gradient: const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [Color(0xff12291f), Color(0xff224936)],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                recording ? 'Sesi lari aktif' : 'Siap untuk lari?',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  height: 1.04,
                  letterSpacing: -.8,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: SvgPicture.asset(
                'assets/illustrations/stride.svg',
                width: 122,
                height: 98,
                excludeFromSemantics: true,
              ),
            ),
          ],
        ),
        FilledButton.icon(
          onPressed: onRun,
          icon: const Icon(Icons.directions_run),
          label: Text(recording ? 'Buka sesi lari' : 'Rekam lari'),
        ),
      ],
    ),
  );
}

class _RouteTile extends StatelessWidget {
  const _RouteTile({required this.run});
  final RunSummary run;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(
      color: const Color(0xffe8edda),
      borderRadius: BorderRadius.circular(12),
    ),
    child: run.route.isEmpty
        ? const Icon(Icons.directions_run_rounded, color: ink)
        : Padding(
            padding: const EdgeInsets.all(3),
            child: CustomPaint(
              painter: RouteArt(
                route: run.route,
                color: ink,
                gridColor: Colors.transparent,
                stroke: 2,
              ),
            ),
          ),
  );
}

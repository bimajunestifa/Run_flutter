import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'app_widgets.dart';
import 'run_details.dart';
import 'tracker.dart';

enum _Order { distance, pace }

class Leaderboard extends StatefulWidget {
  const Leaderboard({super.key, required this.runs});
  final List<RunSummary> runs;

  @override
  State<Leaderboard> createState() => _LeaderboardState();
}

class _LeaderboardState extends State<Leaderboard> {
  _Order _order = _Order.distance;

  double _secondsPerKm(RunSummary run) =>
      run.duration.inMilliseconds / run.meters;

  @override
  Widget build(BuildContext context) {
    final ranked =
        widget.runs
            .where(
              (run) =>
                  run.meters > 0 &&
                  run.duration > Duration.zero &&
                  (_order == _Order.distance || run.meters >= 1000),
            )
            .toList()
          ..sort((a, b) {
            final score = _order == _Order.distance
                ? b.meters.compareTo(a.meters)
                : _secondsPerKm(a).compareTo(_secondsPerKm(b));
            return score != 0 ? score : b.date.compareTo(a.date);
          });
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
      children: [
        const Headline(
          'Peringkat pribadi',
          'Bandingkan hasil lari yang sudah tersimpan di HP.',
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          children: [
            for (final (order, label) in [
              (_Order.distance, 'Jarak terjauh'),
              (_Order.pace, 'Pace tercepat'),
            ])
              ChoiceChip(
                selected: _order == order,
                selectedColor: lime,
                label: Text(label),
                onSelected: (_) => setState(() => _order = order),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (_order == _Order.pace)
          const Padding(
            padding: EdgeInsets.only(bottom: 11),
            child: Text(
              'Pace dibandingkan untuk lari minimal 1 km.',
              style: TextStyle(color: muted),
            ),
          ),
        if (ranked.isEmpty)
          const Panel(child: Text('Belum ada lari yang memenuhi kriteria.'))
        else
          for (final (index, run) in ranked.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: index == 0 ? lime : line,
                    foregroundColor: ink,
                    child: Text('${index + 1}'),
                  ),
                  title: Text(
                    _order == _Order.distance
                        ? '${km(run.meters)} km'
                        : pace(run.meters, run.duration),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text(
                    '${run.date.day}/${run.date.month}/${run.date.year} · ${clock(run.duration)}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showRun(context, run),
                ),
              ),
            ),
        const SizedBox(height: 13),
        const Text(
          'Peringkat wilayah antarpengguna memerlukan server dan verifikasi aktivitas.',
          style: TextStyle(color: muted),
        ),
      ],
    );
  }
}

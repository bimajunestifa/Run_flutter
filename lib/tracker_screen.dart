import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'run_map.dart';
import 'tracker.dart';

class TrackerScreen extends StatefulWidget {
  const TrackerScreen({
    super.key,
    required this.tracker,
    required this.onSave,
    required this.onDiscard,
    required this.onVoiceChanged,
    required this.mapVisible,
  });
  final RunTracker tracker;
  final ValueChanged<RunSummary> onSave;
  final ValueChanged<RunSummary> onDiscard;
  final ValueChanged<bool> onVoiceChanged;
  final bool mapVisible;

  @override
  State<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends State<TrackerScreen> {
  bool _showStreet = true;
  RunTracker get tracker => widget.tracker;

  Future<void> finish(BuildContext context) async {
    if (tracker.tracking) tracker.pause();
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Simpan lari ini?'),
        content: const Text(
          'Aktivitas akan disimpan ke riwayat dan peringkat pribadimu di HP.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Kembali'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Buang'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (!context.mounted || save == null) return;
    final run = tracker.finish();
    if (save) {
      widget.onSave(run);
    } else {
      widget.onDiscard(run);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: tracker,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              RunMapCanvas(
                route: tracker.mapRoute,
                relative: tracker.route,
                live: true,
                showStreet: widget.mapVisible && _showStreet,
              ),
              Positioned(
                top: 8,
                left: 10,
                right: 10,
                child: Material(
                  color: paper,
                  elevation: 3,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 3,
                    ),
                    child: Row(
                      children: [
                        const Text(
                          'Lari',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(child: GpsStatus(tracker: tracker)),
                        if (tracker.voice.available)
                          IconButton(
                            isSelected: tracker.voice.enabled,
                            tooltip: tracker.voice.enabled
                                ? 'Matikan suara tiap kilometer'
                                : 'Nyalakan suara tiap kilometer',
                            onPressed: () =>
                                widget.onVoiceChanged(!tracker.voice.enabled),
                            icon: const Icon(Icons.volume_off_outlined),
                            selectedIcon: const Icon(Icons.volume_up_rounded),
                          ),
                        IconButton(
                          tooltip: _showStreet ? 'Jejak saja' : 'Peta jalan',
                          onPressed: () =>
                              setState(() => _showStreet = !_showStreet),
                          icon: Icon(
                            _showStreet
                                ? Icons.route_rounded
                                : Icons.map_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        _RunFooter(tracker: tracker, onFinish: () => finish(context)),
      ],
    ),
  );
}

class _RunFooter extends StatelessWidget {
  const _RunFooter({required this.tracker, required this.onFinish});
  final RunTracker tracker;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) => Material(
    color: paper,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tracker.error case final error?)
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
                if (tracker.settingsAction != null)
                  TextButton(
                    onPressed: tracker.settingsAction,
                    child: const Text('Pengaturan'),
                  ),
              ],
            ),
          Row(
            children: [
              Expanded(child: _Reading('Jarak', '${km(tracker.meters)} km')),
              Expanded(child: _Reading('Durasi', clock(tracker.elapsed))),
              Expanded(
                child: _Reading(
                  'Pace rata-rata',
                  pace(tracker.meters, tracker.elapsed),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          if (!tracker.active)
            FilledButton.icon(
              onPressed: tracker.starting ? null : tracker.start,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 45)),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(tracker.starting ? 'Menyiapkan GPS…' : 'Mulai lari'),
            )
          else
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: tracker.tracking
                        ? tracker.pause
                        : tracker.resume,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 45),
                    ),
                    icon: Icon(
                      tracker.tracking
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(tracker.tracking ? 'Jeda' : 'Lanjutkan'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onFinish,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 45),
                    ),
                    icon: const Icon(Icons.stop_rounded),
                    label: const Text('Selesai'),
                  ),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

class _Reading extends StatelessWidget {
  const _Reading(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            letterSpacing: -.6,
          ),
        ),
      ),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(label, style: const TextStyle(fontSize: 12, color: muted)),
      ),
    ],
  );
}

class GpsStatus extends StatelessWidget {
  const GpsStatus({super.key, required this.tracker});
  final RunTracker tracker;

  @override
  Widget build(BuildContext context) {
    final accuracy = tracker.accuracy;
    final (label, icon, color) = switch ((
      tracker.active,
      tracker.tracking,
      tracker.hasFix,
      accuracy,
    )) {
      (false, _, _, _) => ('GPS belum aktif', Icons.gps_off, line),
      (_, false, _, _) => ('Lari dijeda', Icons.pause_rounded, line),
      (_, _, true, final double meters) when meters <= 30 => (
        'GPS aktif · ±${meters.round()} m',
        Icons.gps_fixed,
        lime,
      ),
      (_, _, _, final double meters) when meters > 22 => (
        'GPS lemah · ±${meters.round()} m',
        Icons.gps_not_fixed,
        const Color(0xffffdfab),
      ),
      _ => ('Mencari sinyal GPS…', Icons.gps_not_fixed, line),
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import 'route_art.dart';
import 'tracker.dart';

const _forest = Color(0xff142e24);
const _cream = Color(0xfffbf9ea);
const _green = Color(0xffcdf575);
const _orange = Color(0xffffa36c);

class StoryCard extends StatelessWidget {
  const StoryCard({
    super.key,
    required this.run,
    required this.replay,
    this.route,
  });
  final RunSummary run;
  final Animation<double> replay;
  final RunRoute? route;

  @override
  Widget build(BuildContext context) {
    final visibleRoute = route ?? run.route;
    final date = run.date;
    return ColoredBox(
      color: _forest,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(25, 28, 25, 24),
          child: DefaultTextStyle(
            style: const TextStyle(color: _cream, fontSize: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.bolt_rounded, color: _green, size: 25),
                    SizedBox(width: 5),
                    Text(
                      'coTaRun',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.8,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text(
                  'Hasil lari',
                  style: TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    height: 1,
                    letterSpacing: -1.9,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${date.day.toString().padLeft(2, '0')} / ${date.month.toString().padLeft(2, '0')} / ${date.year}',
                  style: const TextStyle(
                    color: Color(0xffbed0bc),
                    letterSpacing: 1.7,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 19),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: ColoredBox(
                      color: const Color(0xff1b3b2f),
                      child: AnimatedBuilder(
                        animation: replay,
                        builder: (context, _) => CustomPaint(
                          painter: RouteArt(
                            route: visibleRoute,
                            color: _orange,
                            gridColor: const Color(0xff2e4b3d),
                            progress: Curves.easeInOutCubic.transform(
                              replay.value,
                            ),
                            stroke: 5,
                          ),
                          child: visibleRoute.isEmpty
                              ? const Center(
                                  child: Icon(
                                    Icons.directions_run_rounded,
                                    size: 94,
                                    color: _green,
                                  ),
                                )
                              : const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  '${km(run.meters)} km',
                  maxLines: 1,
                  style: const TextStyle(
                    color: _green,
                    fontSize: 52,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -2.7,
                    height: 1.08,
                  ),
                ),
                const SizedBox(height: 6),
                const Text('Jarak', style: TextStyle(color: Color(0xffbed0bc))),
                const SizedBox(height: 13),
                const Divider(color: Color(0xff456353), height: 1),
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: _StoryMetric('Durasi', clock(run.duration)),
                    ),
                    Expanded(
                      child: _StoryMetric(
                        'Pace rata-rata',
                        pace(run.meters, run.duration),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StoryMetric extends StatelessWidget {
  const _StoryMetric(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: Color(0xffbed0bc))),
      const SizedBox(height: 4),
      Text(
        value,
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
      ),
    ],
  );
}

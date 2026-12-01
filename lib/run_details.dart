import 'package:material_ui/material_ui.dart';

import 'app_widgets.dart';
import 'run_map.dart';
import 'share_editor.dart';
import 'story_card.dart';
import 'tracker.dart';

void showRun(BuildContext context, RunSummary run) {
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => RunDetails(run: run)));
}

class RunDetails extends StatelessWidget {
  const RunDetails({super.key, required this.run});
  final RunSummary run;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Hasil lari')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 6, 22, 20),
        children: [
          if (run.mapRoute.isNotEmpty) ...[
            const SectionTitle('Rute pribadi'),
            const SizedBox(height: 8),
            RunMapPreview(
              route: run.mapRoute,
              relative: GpsTrack.restored(run).route,
            ),
            const SizedBox(height: 14),
          ],
          if (run.splits.isNotEmpty) ...[
            const SectionTitle('Split kilometer'),
            for (final (index, split) in run.splits.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  split.meters == 1000
                      ? 'Km ${index + 1}'
                      : '${km(split.meters)} km terakhir',
                ),
                subtitle: Text(clock(split.duration)),
                trailing: Text(pace(split.meters, split.duration)),
              ),
            const SizedBox(height: 12),
          ],
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 350),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: AspectRatio(
                  aspectRatio: 9 / 16,
                  child: FittedBox(
                    child: SizedBox(
                      width: 360,
                      height: 640,
                      child: StoryCard(
                        run: run,
                        replay: const AlwaysStoppedAnimation(1),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 6, 22, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 350),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => openShareEditor(context, run),
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Bagikan lari'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void openShareEditor(BuildContext context, RunSummary run) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 410),
      reverseTransitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 230),
      pageBuilder: (_, _, _) => ShareEditor(run: run),
      transitionsBuilder: (_, animation, _, child) {
        final eased = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: eased,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .12),
              end: Offset.zero,
            ).animate(eased),
            child: child,
          ),
        );
      },
    ),
  );
}

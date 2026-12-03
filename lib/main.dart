import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';
import 'dashboard.dart';
import 'launch_curtain.dart';
import 'launch_screen.dart';
import 'leaderboard.dart';
import 'onboarding.dart';
import 'profile_avatar.dart';
import 'profile_screen.dart';
import 'run_details.dart';
import 'run_draft_store.dart';
import 'runner_profile.dart';
import 'tracker.dart';
import 'tracker_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CoTaRun());
}

class CoTaRun extends StatelessWidget {
  const CoTaRun({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'coTaRun',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: ink,
        primary: ink,
        surface: paper,
      ),
      scaffoldBackgroundColor: paper,
      textTheme: ThemeData.light().textTheme.apply(
        bodyColor: ink,
        displayColor: ink,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: lime,
          foregroundColor: ink,
          minimumSize: const Size(0, 56),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
    ),
    home: const StrideHome(),
  );
}

class StrideHome extends StatefulWidget {
  const StrideHome({super.key});

  @override
  State<StrideHome> createState() => _StrideHomeState();
}

class _StrideHomeState extends State<StrideHome> with WidgetsBindingObserver {
  final preferences = SharedPreferencesAsync();
  late final drafts = RunDraftStore(preferences);
  final tracker = RunTracker();
  final runs = <RunSummary>[];
  RunnerProfile profile = const RunnerProfile();
  bool? onboarded;
  bool introFinished = false;
  int tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    tracker.onCheckpoint = (run) => unawaited(persistDraft(run));
    load();
  }

  Future<void> load() async {
    var seen = false;
    var restored = <RunSummary>[];
    var savedProfile = const RunnerProfile();
    try {
      seen = await preferences.getBool('onboarded') ?? false;
      final records = await preferences.getStringList('runs') ?? [];
      restored = records
          .map((value) => RunSummary.fromJson(jsonDecode(value)))
          .toList();
    } catch (_) {
      if (mounted) message('Penyimpanan lokal tidak dapat dibaca.');
    }
    try {
      final json = await preferences.getString('runnerProfile');
      if (json != null) savedProfile = RunnerProfile.fromJson(jsonDecode(json));
    } catch (_) {
      if (mounted) message('Profil lokal tidak dapat dibaca.');
    }
    if (!mounted) return;
    var recovered = false;
    try {
      tracker.voice.enabled = await preferences.getBool('voiceCoach') ?? false;
      final draft = await drafts.load();
      if (!mounted) return;
      if (draft != null) {
        if (restored.any((run) => run.date == draft.date)) {
          await drafts.clear(draft.date);
        } else {
          tracker.restore(draft);
          recovered = true;
        }
      }
    } catch (_) {
      if (mounted) message('Sesi lari sebelumnya tidak dapat dipulihkan.');
    }
    if (!mounted) return;
    setState(() {
      onboarded = seen;
      runs.addAll(restored);
      profile = savedProfile;
      if (recovered) tab = 1;
    });
  }

  Future<void> persistDraft(RunSummary run) async {
    try {
      await drafts.write(run);
    } catch (_) {
      if (mounted) message('Sesi berjalan belum berhasil dicadangkan.');
    }
  }

  Future<void> discardDraft(RunSummary run) async {
    try {
      await drafts.clear(run.date);
    } catch (_) {
      if (mounted) message('Cadangan sesi belum berhasil dihapus.');
    }
  }

  Future<void> setVoice(bool enabled) async {
    tracker.voice.enabled = enabled;
    if (!enabled) unawaited(tracker.voice.stop());
    setState(() {});
    try {
      await preferences.setBool('voiceCoach', enabled);
    } catch (_) {
      if (mounted) message('Pengaturan suara belum tersimpan.');
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> finishOnboarding() async {
    setState(() => onboarded = true);
    try {
      await preferences.setBool('onboarded', true);
    } catch (_) {
      if (mounted) message('Status pengenalan tidak bisa disimpan.');
    }
  }

  Future<void> save(RunSummary run) async {
    setState(() {
      runs.insert(0, run);
      tab = 0;
    });
    showRun(context, run);
    try {
      await preferences.setStringList(
        'runs',
        runs.map((run) => jsonEncode(run.toJson())).toList(),
      );
      await drafts.clear(run.date);
      if (mounted) message('Lari tersimpan di perangkat ini.');
    } catch (_) {
      if (mounted) message('Lari tampil di sesi ini. Penyimpanan lokal gagal.');
    }
  }

  Future<void> saveProfile(RunnerProfile updated) async {
    try {
      await preferences.setString(
        'runnerProfile',
        jsonEncode(updated.toJson()),
      );
      if (!mounted) return;
      setState(() => profile = updated);
      message('Profil tersimpan.');
    } catch (_) {
      if (mounted) message('Profil belum tersimpan. Coba lagi.');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && tracker.tracking) {
      if (recordsWithScreenLocked) {
        tracker.checkpoint();
      } else {
        tracker.pause();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    tracker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LaunchCurtain(
    visible: onboarded == null || !introFinished,
    content: _screen(context),
    curtain: LaunchScreen(
      onReady: () => setState(() => introFinished = true),
    ),
  );

  Widget _screen(BuildContext context) {
    if (onboarded == null) return const ColoredBox(color: paper);
    if (!onboarded!) return Onboarding(onDone: finishOnboarding);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: tab == 1 ? double.infinity : 620,
            ),
            child: IndexedStack(
              index: tab,
              children: [
                Dashboard(
                  runs: runs,
                  profile: profile,
                  recording: tracker.active,
                  onRun: () => setState(() => tab = 1),
                  onProfile: () => setState(() => tab = 3),
                ),
                TrackerScreen(
                  tracker: tracker,
                  onSave: save,
                  onDiscard: discardDraft,
                  mapVisible: tab == 1,
                  onVoiceChanged: setVoice,
                ),
                Leaderboard(runs: runs),
                ProfileScreen(
                  profile: profile,
                  runs: runs,
                  onSave: saveProfile,
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: paper,
        indicatorColor: lime,
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          const NavigationDestination(
            icon: Icon(Icons.directions_run),
            label: 'Lari',
          ),
          const NavigationDestination(
            icon: Icon(Icons.leaderboard_outlined),
            selectedIcon: Icon(Icons.leaderboard),
            label: 'Peringkat',
          ),
          NavigationDestination(
            icon: ProfileAvatar(
              photo: profile.photo,
              size: 26,
              fallback: const Icon(Icons.person_outline_rounded),
            ),
            selectedIcon: ProfileAvatar(
              photo: profile.photo,
              size: 26,
              fallback: const Icon(Icons.person_rounded),
            ),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

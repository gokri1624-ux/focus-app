import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------- Foreground service (keeps timer alive in background) ----------
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(TimerHandler());
}

class TimerHandler extends TaskHandler {
  DateTime? _start;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    _start = timestamp;
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    final m = timestamp.difference(_start ?? timestamp).inMinutes;
    FlutterForegroundTask.updateService(
      notificationText: 'Studying ${m ~/ 60}h ${m % 60}m',
    );
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {}
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterForegroundTask.init(
    androidNotificationOptions: AndroidNotificationOptions(
      channelId: 'study_timer',
      channelName: 'Study timer',
      channelImportance: NotificationChannelImportance.LOW,
      priority: NotificationPriority.LOW,
    ),
    iosNotificationOptions: const IOSNotificationOptions(),
        foregroundTaskOptions: ForegroundTaskOptions(
      eventAction: ForegroundTaskEventAction.repeat(15000),
      autoRunOnBoot: false,
      allowWakeLock: true,
      allowWifiLock: false,
    ),
  );
  runApp(const FocusApp());
}

class FocusApp extends StatelessWidget {
  const FocusApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Focus',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(useMaterial3: true).copyWith(
          colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF6C63FF), brightness: Brightness.dark),
        ),
        home: const TimerPage(),
      );
}

// ---------- Data ----------
class Session {
  final String subject;
  final int startMs;
  final int seconds;
  Session(this.subject, this.startMs, this.seconds);
  Map<String, dynamic> toJson() =>
      {'s': subject, 't': startMs, 'd': seconds};
  factory Session.fromJson(Map<String, dynamic> j) =>
      Session(j['s'], j['t'], j['d']);
}

class TimerPage extends StatefulWidget {
  const TimerPage({super.key});
  @override
  State<TimerPage> createState() => _TimerPageState();
}

class _TimerPageState extends State<TimerPage> {
  late SharedPreferences _p;
  bool _ready = false;
  List<String> _subjects = ['General'];
  List<Session> _sessions = [];
  String _selected = 'General';
  DateTime? _runningStart;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _p = await SharedPreferences.getInstance();
    _subjects = _p.getStringList('subjects') ?? ['General'];
    _sessions = (jsonDecode(_p.getString('sessions') ?? '[]') as List)
        .map((e) => Session.fromJson(e))
        .toList();
    _selected = _p.getString('running_subject') ?? _subjects.first;
    final rs = _p.getInt('running_start');
    if (rs != null) {
      _runningStart = DateTime.fromMillisecondsSinceEpoch(rs);
      _startTicker();
    }
    setState(() => _ready = true);
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(
        const Duration(seconds: 1), (_) => setState(() {}));
  }

  Future<void> _start() async {
    final perm = await FlutterForegroundTask.checkNotificationPermission();
    if (perm != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }
    _runningStart = DateTime.now();
    await _p.setInt('running_start', _runningStart!.millisecondsSinceEpoch);
    await _p.setString('running_subject', _selected);
    await FlutterForegroundTask.startService(
      notificationTitle: 'Focus: $_selected',
      notificationText: 'Studying 0h 0m',
      callback: startCallback,
    );
    _startTicker();
    setState(() {});
  }

  Future<void> _stop() async {
    final start = _runningStart!;
    final secs = DateTime.now().difference(start).inSeconds;
    _ticker?.cancel();
    await FlutterForegroundTask.stopService();
    if (secs >= 5) {
      _sessions.add(Session(_selected, start.millisecondsSinceEpoch, secs));
      await _p.setString(
          'sessions', jsonEncode(_sessions.map((s) => s.toJson()).toList()));
    }
    await _p.remove('running_start');
    await _p.remove('running_subject');
    _runningStart = null;
    setState(() {});
  }

  Future<void> _addSubject() async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('New subject'),
        content: TextField(controller: c, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, c.text.trim()),
              child: const Text('Add')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty && !_subjects.contains(name)) {
      _subjects.add(name);
      await _p.setStringList('subjects', _subjects);
      setState(() => _selected = name);
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _fmt(int s) {
    final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(h)}:${two(m)}:${two(sec)}';
  }

  bool _isToday(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms), n = DateTime.now();
    return d.year == n.year && d.month == n.month && d.day == n.day;
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final running = _runningStart != null;
    final elapsed =
        running ? DateTime.now().difference(_runningStart!).inSeconds : 0;

    final todayBySubject = <String, int>{};
    for (final s in _sessions.where((s) => _isToday(s.startMs))) {
      todayBySubject[s.subject] = (todayBySubject[s.subject] ?? 0) + s.seconds;
    }
    if (running) {
      todayBySubject[_selected] = (todayBySubject[_selected] ?? 0) + elapsed;
    }
    final todayTotal = todayBySubject.values.fold<int>(0, (a, b) => a + b);

    return Scaffold(
      appBar: AppBar(title: const Text('Focus')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 12),
            Center(
              child: Text(_fmt(elapsed),
                  style: const TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.w300,
                      fontFeatures: [FontFeature.tabularFigures()])),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final s in _subjects)
                  ChoiceChip(
                    label: Text(s),
                    selected: s == _selected,
                    onSelected: running ? null : (_) => setState(() => _selected = s),
                  ),
                if (!running)
                  ActionChip(
                      avatar: const Icon(Icons.add, size: 18),
                      label: const Text('Subject'),
                      onPressed: _addSubject),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  backgroundColor: running ? Colors.redAccent : null),
              onPressed: running ? _stop : _start,
              icon: Icon(running ? Icons.stop : Icons.play_arrow),
              label: Text(running ? 'Stop' : 'Start studying'),
            ),
            const SizedBox(height: 32),
            Text('Today  ${_fmt(todayTotal)}',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final e in todayBySubject.entries)
              ListTile(
                dense: true,
                title: Text(e.key),
                trailing: Text(_fmt(e.value)),
              ),
          ],
        ),
      ),
    );
  }
}

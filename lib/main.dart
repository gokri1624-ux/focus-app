import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'ui.dart';
part 'focus.dart';
part 'insights.dart';
part 'extras.dart';

// =====================================================================
//  FOREGROUND SERVICE (keeps the timer alive in the background)
// =====================================================================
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

// =====================================================================
//  MODELS
// =====================================================================
const palette = [
  Color(0xFF2848F5), Color(0xFF12B886), Color(0xFFF59F00), Color(0xFFE8590C),
  Color(0xFFAE3EC9), Color(0xFF1098AD), Color(0xFFE64980), Color(0xFF5C7CFA),
  Color(0xFF74B816), Color(0xFFF03E3E), Color(0xFF0CA678), Color(0xFF7048E8),
  Color(0xFFD6336C),
];

class Accent {
  final String name;
  final Color light, dark;
  const Accent(this.name, this.light, this.dark);
}

const accents = [
  Accent('Indigo', Color(0xFF2848F5), Color(0xFF7189FF)),
  Accent('Violet', Color(0xFF6D3CF0), Color(0xFF9B7BFF)),
  Accent('Teal', Color(0xFF0B9A74), Color(0xFF2DD4A7)),
  Accent('Rose', Color(0xFFD6336C), Color(0xFFFF6B9A)),
  Accent('Amber', Color(0xFFE07B00), Color(0xFFFFB347)),
  Accent('Graphite', Color(0xFF2B3445), Color(0xFFC9D1E4)),
];

const defaultSubjects = [
  'Medicine', 'Surgery', 'Obstetrics & Gynaecology', 'Paediatrics',
  'Orthopaedics', 'ENT', 'Ophthalmology', 'Community Medicine',
  'Forensic Medicine', 'Psychiatry', 'Dermatology', 'Radiology', 'Anaesthesia',
];

class Subject {
  String name;
  final int colorIdx;
  Subject(this.name, this.colorIdx);
  Color get color => palette[colorIdx % palette.length];
  Map<String, dynamic> toJson() => {'n': name, 'c': colorIdx};
  factory Subject.fromJson(Map<String, dynamic> j) =>
      Subject(j['n'] as String, j['c'] as int);
}

class Session {
  String subject;
  final int startMs;
  final int seconds;
  final bool live;
  Session(this.subject, this.startMs, this.seconds, {this.live = false});
  DateTime get start => DateTime.fromMillisecondsSinceEpoch(startMs);
  double get startMin {
    final d = start;
    return d.hour * 60 + d.minute + d.second / 60;
  }

  double get endMin => startMin + seconds / 60;
  Map<String, dynamic> toJson() => {'s': subject, 't': startMs, 'd': seconds};
  factory Session.fromJson(Map<String, dynamic> j) =>
      Session(j['s'] as String, j['t'] as int, j['d'] as int);
}

// =====================================================================
//  APP STATE
// =====================================================================
final app = AppState();

class AppState extends ChangeNotifier {
  late SharedPreferences _p;
  final ValueNotifier<int> tick = ValueNotifier<int>(0);
  List<Subject> subjects = [];
  List<Session> sessions = [];
  String subject = 'Medicine';
  int goal = 6 * 3600;
  ThemeMode mode = ThemeMode.system;
  int accent = 0;
  Set<String> blocked = {};
  Map<String, String> blockedNames = {};
  List<Map<String, String>> installed = [];
  DateTime? runStart;
  Timer? _t;

  bool get running => runStart != null;
  int get elapsed =>
      running ? DateTime.now().difference(runStart!).inSeconds : 0;
  int get shieldCount => blocked.length;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    final sj = _p.getString('subjects');
    if (sj != null) {
      subjects = (jsonDecode(sj) as List)
          .map((e) => Subject.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    if (subjects.isEmpty) {
      subjects = [
        for (var i = 0; i < defaultSubjects.length; i++)
          Subject(defaultSubjects[i], i)
      ];
    }
    final ss = _p.getString('sessions');
    if (ss != null) {
      sessions = (jsonDecode(ss) as List)
          .map((e) => Session.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    subject = _p.getString('subject') ?? subjects.first.name;
    if (!subjects.any((s) => s.name == subject)) subject = subjects.first.name;
    goal = _p.getInt('goal') ?? goal;
    final mi = _p.getInt('mode') ?? 0;
    mode = ThemeMode.values[mi.clamp(0, 2).toInt()];
    accent = (_p.getInt('accent') ?? 0).clamp(0, accents.length - 1).toInt();
    blocked = (_p.getStringList('blocked') ?? <String>[]).toSet();
    final bn = _p.getString('blocked_names');
    if (bn != null) {
      blockedNames = (jsonDecode(bn) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, v as String));
    }
    final rs = _p.getInt('run_start');
    if (rs != null) {
      runStart = DateTime.fromMillisecondsSinceEpoch(rs);
      subject = _p.getString('run_subject') ?? subject;
      await syncBlock();
      await Blocker.setActive(true, subject);
      _startTicker();
      final up = await FlutterForegroundTask.isRunningService;
      if (!up) await _startService();
    }
  }

  void _startTicker() {
    _t?.cancel();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => tick.value++);
  }

  Future<void> _startService() async {
    await FlutterForegroundTask.startService(
      notificationTitle: 'Focus: $subject',
      notificationText: 'Studying',
      callback: startCallback,
    );
  }

  Future<void> start() async {
    if (running) return;
    final perm = await FlutterForegroundTask.checkNotificationPermission();
    if (perm != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }
    runStart = DateTime.now();
    await _p.setInt('run_start', runStart!.millisecondsSinceEpoch);
    await _p.setString('run_subject', subject);
    await syncBlock();
    await Blocker.setActive(true, subject);
    await _startService();
    _startTicker();
    notifyListeners();
  }

  Future<void> stop() async {
    if (!running) return;
    final st = runStart!;
    final secs = DateTime.now().difference(st).inSeconds;
    _t?.cancel();
    runStart = null;
    await Blocker.setActive(false, subject);
    await FlutterForegroundTask.stopService();
    if (secs >= 30) {
      sessions.add(Session(subject, st.millisecondsSinceEpoch, secs));
      await _saveSessions();
    }
    await _p.remove('run_start');
    await _p.remove('run_subject');
    tick.value++;
    notifyListeners();
  }

  Future<void> _saveSessions() => _p.setString(
      'sessions', jsonEncode(sessions.map((s) => s.toJson()).toList()));
  Future<void> _saveSubjects() => _p.setString(
      'subjects', jsonEncode(subjects.map((s) => s.toJson()).toList()));

  void selectSubject(String n) {
    subject = n;
    _p.setString('subject', n);
    notifyListeners();
  }

  void addSubject(String n) {
    n = n.trim();
    if (n.isEmpty || subjects.any((s) => s.name == n)) return;
    subjects.add(Subject(n, subjects.length));
    _saveSubjects();
    notifyListeners();
  }

  // Silent (no notify) so the text field keeps focus while typing.
  void renameSubject(int i, String v) {
    v = v.trim();
    final old = subjects[i].name;
    if (v.isEmpty || v == old || subjects.any((s) => s.name == v)) return;
    subjects[i].name = v;
    if (subject == old) {
      subject = v;
      _p.setString('subject', v);
    }
    for (final s in sessions) {
      if (s.subject == old) s.subject = v;
    }
    _saveSubjects();
    _saveSessions();
  }

  void deleteSubject(int i) {
    if (subjects.length < 2) return;
    final n = subjects[i].name;
    subjects.removeAt(i);
    if (subject == n) selectSubject(subjects.first.name);
    _saveSubjects();
    notifyListeners();
  }

  void changed() => notifyListeners();

  void setGoal(int s) {
    goal = s.clamp(1800, 16 * 3600).toInt();
    _p.setInt('goal', goal);
    notifyListeners();
  }

  void setMode(ThemeMode m) {
    mode = m;
    _p.setInt('mode', m.index);
    notifyListeners();
  }

  void setAccent(int i) {
    accent = i;
    _p.setInt('accent', i);
    notifyListeners();
  }

  Future<void> syncBlock() =>
      Blocker.configure(blocked.toList(), accentArgb[accent]);

  void toggleBlocked(String pkg, String name) {
    if (blocked.contains(pkg)) {
      blocked.remove(pkg);
      blockedNames.remove(pkg);
    } else {
      blocked.add(pkg);
      blockedNames[pkg] = name;
    }
    _p.setStringList('blocked', blocked.toList());
    _p.setString('blocked_names', jsonEncode(blockedNames));
    syncBlock();
    notifyListeners();
  }

  Future<void> loadInstalled() async {
    installed = await Blocker.apps();
    notifyListeners();
  }

  // ---- stats helpers ----
  List<Session> sessionsOn(DateTime d) {
    bool same(DateTime a) =>
        a.year == d.year && a.month == d.month && a.day == d.day;
    final l = sessions.where((s) => same(s.start)).toList();
    if (running && same(runStart!)) {
      l.add(Session(subject, runStart!.millisecondsSinceEpoch, elapsed,
          live: true));
    }
    l.sort((a, b) => a.startMs.compareTo(b.startMs));
    return l;
  }

  int secondsOn(DateTime d) =>
      sessionsOn(d).fold<int>(0, (a, s) => a + s.seconds);
  int get today => secondsOn(DateTime.now());

  Map<String, int> bySubject(DateTime d) {
    final m = <String, int>{};
    for (final s in sessionsOn(d)) {
      m[s.subject] = (m[s.subject] ?? 0) + s.seconds;
    }
    return m;
  }

  Color colorOf(String n) {
    for (final s in subjects) {
      if (s.name == n) return s.color;
    }
    return const Color(0xFF8590A8);
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  Map<String, bool> shield = {
    'Instagram': true, 'YouTube': true, 'WhatsApp': false,
    'Games': true, 'X': true, 'Shopping': false,
  };
  DateTime? runStart;
  Timer? _t;

  bool get running => runStart != null;
  int get elapsed =>
      running ? DateTime.now().difference(runStart!).inSeconds : 0;
  int get shieldCount => shield.values.where((v) => v).length;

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
    final sh = _p.getString('shield');
    if (sh != null) {
      shield = (jsonDecode(sh) as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, v as bool));
    }
    final rs = _p.getInt('run_start');
    if (rs != null) {
      runStart = DateTime.fromMillisecondsSinceEpoch(rs);
      subject = _p.getString('run_subject') ?? subject;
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

  void toggleShield(String k) {
    shield[k] = !(shield[k] ?? false);
    _p.setString('shield', jsonEncode(shield));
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

// =====================================================================
//  UI HELPERS
// =====================================================================
String two(int n) => n.toString().padLeft(2, '0');
String gl(int s) {
  final h = s ~/ 3600, m = (s % 3600) ~/ 60;
  return '${h}h${m > 0 ? ' ${m}m' : ''}';
}

String hm(int s) => '${s ~/ 3600}h ${two((s % 3600) ~/ 60)}m';
String dur(double m) {
  final r = m.round();
  if (r < 60) return '$r min';
  return '${r ~/ 60}h${r % 60 > 0 ? ' ${two(r % 60)}m' : ''}';
}

String t12(double m) {
  final r = m.round();
  var h = (r ~/ 60) % 24;
  final mm = r % 60;
  final a = h >= 12 ? 'pm' : 'am';
  h = h % 12 == 0 ? 12 : h % 12;
  return '$h:${two(mm)} $a';
}

const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const wd3 = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class Pal {
  final bool dark;
  final Color bg, sheet, ink, mut, line, ac, soft, on;
  Pal._(this.dark, this.bg, this.sheet, this.ink, this.mut, this.line, this.ac,
      this.soft, this.on);
  factory Pal.of(BuildContext c) {
    final dark = Theme.of(c).brightness == Brightness.dark;
    final a = dark ? accents[app.accent].dark : accents[app.accent].light;
    final bg = dark ? const Color(0xFF0A0D18) : const Color(0xFFF6F7FB);
    return Pal._(
      dark,
      bg,
      dark ? const Color(0xFF12172A) : Colors.white,
      dark ? const Color(0xFFEDF0FB) : const Color(0xFF0F172A),
      dark ? const Color(0xFF8590A8) : const Color(0xFF6B7488),
      dark ? const Color(0xFF212944) : const Color(0xFFE6E9F2),
      a,
      Color.alphaBlend(a.withAlpha(dark ? 41 : 31), bg),
      dark ? const Color(0xFF080C18) : Colors.white,
    );
  }
}

Future<void> showSheet(BuildContext context, Widget child) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return ListenableBuilder(
        listenable: app,
        builder: (c, _) {
          final p = Pal.of(c);
          final mq = MediaQuery.of(c);
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: mq.size.height * 0.8),
            child: Container(
              decoration: BoxDecoration(
                color: p.sheet,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: EdgeInsets.fromLTRB(
                  24, 22, 24, 18 + mq.viewInsets.bottom + mq.padding.bottom),
              child: child,
            ),
          );
        },
      );
    },
  );
}

Widget sheetHead(Pal p, String title, Widget action) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Text(title,
            style: TextStyle(
                fontSize: 18, fontWeight: FontWeight.w600, color: p.ink)),
        const Spacer(),
        action,
      ]),
    );

Widget textAction(Pal p, String t, VoidCallback f) => GestureDetector(
      onTap: f,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Text(t,
            style: TextStyle(
                color: p.ac, fontWeight: FontWeight.w600, fontSize: 15)),
      ),
    );

Widget dot(Color c, [double s = 10]) => Container(
    width: s, height: s, decoration: BoxDecoration(color: c, shape: BoxShape.circle));

Widget thinBar(Pal p, double frac, Color c, {double h = 3}) => ClipRRect(
      borderRadius: BorderRadius.circular(h),
      child: Container(
        height: h,
        color: p.line,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: frac.clamp(0.0, 1.0).toDouble(),
          child: Container(color: c),
        ),
      ),
    );

Widget hair(Pal p) => Divider(height: 1, thickness: 1, color: p.line);

// =====================================================================
//  MAIN
// =====================================================================
Future<void> main() async {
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
  await app.load();
  runApp(const FocusApp());
}

class FocusApp extends StatelessWidget {
  const FocusApp({super.key});

  ThemeData _theme(Brightness b) {
    final dark = b == Brightness.dark;
    final a = dark ? accents[app.accent].dark : accents[app.accent].light;
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: ColorScheme.fromSeed(seedColor: a, brightness: b),
      scaffoldBackgroundColor:
          dark ? const Color(0xFF0A0D18) : const Color(0xFFF6F7FB),
      splashFactory: NoSplash.splashFactory,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (c, _) => MaterialApp(
        title: 'Focus',
        debugShowCheckedModeBanner: false,
        themeMode: app.mode,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        home: const Shell(),
      ),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;
  static const tabs = [
    [Icons.timer_outlined, 'Focus'],
    [Icons.bar_chart_rounded, 'Insights'],
    [Icons.group_outlined, 'Circle'],
    [Icons.shield_outlined, 'Shield'],
  ];

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final mq = MediaQuery.of(context);
    final pages = <Widget>[
      const FocusPage(),
      const InsightsPage(),
      const CirclePage(),
      const ShieldPage(),
    ];
    return Scaffold(
      backgroundColor: p.bg,
      body: Stack(children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.75),
                radius: 0.9,
                colors: [p.ac.withAlpha(p.dark ? 46 : 24), Colors.transparent],
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(26, 10, 18, 0),
              child: Row(children: [
                Text('Focus',
                    style: TextStyle(
                        color: p.ink, fontSize: 17, fontWeight: FontWeight.w700)),
                const Spacer(),
                GestureDetector(
                  onTap: () => showSheet(context, const AppearanceSheet()),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.sheet,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.line),
                    ),
                    child: Icon(
                        p.dark
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                        size: 20,
                        color: p.ink),
                  ),
                ),
              ]),
            ),
            Expanded(child: pages[i]),
          ]),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: mq.padding.bottom + 16,
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: p.sheet.withAlpha(235),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: p.line),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x1F0E1B2C), blurRadius: 30, offset: Offset(0, 8))
                ],
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var k = 0; k < tabs.length; k++)
                  GestureDetector(
                    onTap: () => setState(() => i = k),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 46,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: i == k ? p.soft : Colors.transparent,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(children: [
                        Icon(tabs[k][0] as IconData,
                            size: 22, color: i == k ? p.ac : p.mut),
                        if (i == k) ...[
                          const SizedBox(width: 8),
                          Text(tabs[k][1] as String,
                              style: TextStyle(
                                  color: p.ac,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                        ],
                      ]),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

// =====================================================================
//  APPEARANCE SHEET
// =====================================================================
class AppearanceSheet extends StatelessWidget {
  const AppearanceSheet({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (c, _) {
        final p = Pal.of(c);
        const names = ['System', 'Light', 'Dark'];
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sheetHead(p, 'Appearance', textAction(p, 'Done', () => Navigator.pop(c))),
         

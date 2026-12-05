part of 'main.dart';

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
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  color: p.soft, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                for (var k = 0; k < 3; k++)
                  Expanded(
                    child: GestureDetector(
                      onTap: () => app.setMode(ThemeMode.values[k]),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: app.mode == ThemeMode.values[k]
                              ? p.sheet
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Text(names[k],
                            style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: app.mode == ThemeMode.values[k]
                                    ? p.ink
                                    : p.mut)),
                      ),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 22),
            Text('Accent colour', style: TextStyle(color: p.mut, fontSize: 13)),
            const SizedBox(height: 14),
            Wrap(spacing: 14, runSpacing: 14, children: [
              for (var k = 0; k < accents.length; k++)
                GestureDetector(
                  onTap: () => app.setAccent(k),
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.dark ? accents[k].dark : accents[k].light,
                      border: app.accent == k
                          ? Border.all(color: p.ink, width: 2)
                          : null,
                    ),
                    child: app.accent == k
                        ? Icon(Icons.check_rounded, size: 18, color: p.on)
                        : null,
                  ),
                ),
            ]),
          ],
        );
      },
    );
  }
}

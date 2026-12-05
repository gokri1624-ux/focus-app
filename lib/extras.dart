part of 'main.dart';

// =====================================================================
//  CIRCLE (preview until accounts + Firebase are added)
// =====================================================================
class CirclePage extends StatelessWidget {
  const CirclePage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.tick]),
      builder: (c, _) {
        final p = Pal.of(c);
        final rows = <List<Object>>[
          ['You', app.today, app.running, app.subject],
          ['Riya', 12600, true, 'Pathology'],
          ['Aman', 9000, true, 'Medicine'],
          ['Karan', 5400, false, ''],
          ['Neha', 4500, false, ''],
        ]..sort((a, b) => (b[1] as int).compareTo(a[1] as int));
        return ListView(
          padding: const EdgeInsets.fromLTRB(26, 18, 26, 140),
          children: [
            Text('Preview', style: TextStyle(color: p.mut, fontSize: 13)),
            const SizedBox(height: 6),
            Text('NEET PG Warriors',
                style: TextStyle(
                    color: p.ink,
                    fontSize: 30,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -0.6)),
            const SizedBox(height: 10),
            Text(
                'Real friends, live status and chat arrive in the next update. This shows how the leaderboard will look.',
                style: TextStyle(color: p.mut, fontSize: 13, height: 1.5)),
            const SizedBox(height: 18),
            for (var i = 0; i < rows.length; i++) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(children: [
                  SizedBox(
                    width: 18,
                    child: Text('${i + 1}',
                        style: TextStyle(color: p.mut, fontSize: 13)),
                  ),
                  Stack(clipBehavior: Clip.none, children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration:
                          BoxDecoration(color: p.soft, shape: BoxShape.circle),
                      child: Text((rows[i][0] as String)[0],
                          style: TextStyle(
                              color: p.ac, fontWeight: FontWeight.w600)),
                    ),
                    if (rows[i][2] as bool)
                      Positioned(
                        right: -1,
                        bottom: -1,
                        child: Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            color: const Color(0xFF12B886),
                            shape: BoxShape.circle,
                            border: Border.all(color: p.bg, width: 2),
                          ),
                        ),
                      ),
                  ]),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(rows[i][0] as String,
                              style: TextStyle(
                                  color: p.ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600)),
                          Text(
                              (rows[i][2] as bool)
                                  ? 'Studying ${rows[i][3]}'
                                  : 'Offline',
                              style: TextStyle(color: p.mut, fontSize: 13)),
                        ]),
                  ),
                  Text(hm(rows[i][1] as int),
                      style: TextStyle(
                          color: p.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w500)),
                ]),
              ),
              hair(p),
            ],
          ],
        );
      },
    );
  }
}

// =====================================================================
//  APP BLOCKING (talks to the native Android service)
// =====================================================================
const accentArgb = [
  0xFF7189FF, 0xFF9B7BFF, 0xFF2DD4A7, 0xFFFF6B9A, 0xFFFFB347, 0xFFC9D1E4,
];

const quotes = [
  'Future you is already grateful for this hour.',
  'Discipline is choosing what you want most over what you want now.',
  'Every hour you study now is a patient you will help later.',
  'Small sessions, done daily, beat heroic cramming.',
  'The scroll will still be there. This hour will not.',
  'You did not come this far to only come this far.',
  'Focus now. Rest properly later.',
  'Distraction is a loan from tomorrow. Do not take it.',
  'Consistency beats intensity.',
  'A great rank is built from hours exactly like this one.',
];

class Blocker {
  static const _ch = MethodChannel('focus/blocker');

  static Future<List<Map<String, String>>> apps() async {
    try {
      final r = await _ch.invokeMethod<List<dynamic>>('apps');
      return (r ?? []).map((e) => Map<String, String>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> configure(List<String> blocked, int accent) async {
    try {
      await _ch.invokeMethod('configure', {'blocked': blocked, 'accent': accent});
    } catch (_) {}
  }

  static Future<void> setActive(bool on, String subject) async {
    try {
      await _ch.invokeMethod('active', {'on': on, 'subject': subject});
    } catch (_) {}
  }

  static Future<Map<String, bool>> perms() async {
    try {
      final r = await _ch.invokeMethod<Map<dynamic, dynamic>>('perms');
      return {
        'usage': (r?['usage'] ?? false) as bool,
        'overlay': (r?['overlay'] ?? false) as bool,
      };
    } catch (_) {
      return {'usage': false, 'overlay': false};
    }
  }

  static Future<void> openUsage() async {
    try {
      await _ch.invokeMethod('openUsage');
    } catch (_) {}
  }

  static Future<void> openOverlay() async {
    try {
      await _ch.invokeMethod('openOverlay');
    } catch (_) {}
  }
}

// =====================================================================
//  SHIELD PAGE
// =====================================================================
class ShieldPage extends StatefulWidget {
  const ShieldPage({super.key});
  @override
  State<ShieldPage> createState() => _ShieldPageState();
}

class _ShieldPageState extends State<ShieldPage> with WidgetsBindingObserver {
  bool? usageOk;
  bool? overlayOk;
  String q = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
    if (app.installed.isEmpty) app.loadInstalled();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    final r = await Blocker.perms();
    if (mounted) {
      setState(() {
        usageOk = r['usage'];
        overlayOk = r['overlay'];
      });
    }
  }

  Widget _permRow(Pal p, String title, String sub, bool? ok, VoidCallback open) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Icon(
              ok == true
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: ok == true ? p.ac : p.mut,
              size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(
                      color: p.ink, fontSize: 14, fontWeight: FontWeight.w600)),
              Text(sub, style: TextStyle(color: p.mut, fontSize: 12)),
            ]),
          ),
          if (ok != true)
            GestureDetector(
              onTap: open,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                decoration: BoxDecoration(
                    color: p.ac, borderRadius: BorderRadius.circular(20)),
                child: Text('Allow',
                    style: TextStyle(
                        color: p.on, fontSize: 13, fontWeight: FontWeight.w600)),
              ),
            ),
        ]),
      );

  Widget _status(Pal p) {
    if (usageOk == null) return const SizedBox.shrink();
    final ready = usageOk == true && overlayOk == true;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: p.soft, borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(ready ? 'Blocking is ready' : 'Two quick permissions to switch blocking on',
            style: TextStyle(
                color: p.ink, fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Text(
            ready
                ? 'Start the timer and your chosen apps will be covered.'
                : 'Tap Allow, find Focus in the list, turn it on, then come back here.',
            style: TextStyle(color: p.mut, fontSize: 13, height: 1.4)),
        const SizedBox(height: 8),
        _permRow(p, 'Usage access', 'Lets Focus see which app is open',
            usageOk, Blocker.openUsage),
        _permRow(p, 'Display over other apps',
            'Lets Focus show the Stay with it screen', overlayOk, Blocker.openOverlay),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (c, _) {
        final p = Pal.of(c);
        final list = app.installed
            .where((a) => a['name']!.toLowerCase().contains(q.toLowerCase()))
            .toList()
          ..sort((a, b) {
            final x = app.blocked.contains(a['pkg']) ? 0 : 1;
            final y = app.blocked.contains(b['pkg']) ? 0 : 1;
            if (x != y) return x - y;
            return a['name']!.toLowerCase().compareTo(b['name']!.toLowerCase());
          });
        return ListView(
          padding: const EdgeInsets.fromLTRB(26, 18, 26, 140),
          children: [
            Text('Shield',
                style: TextStyle(
                    color: p.ink,
                    fontSize: 30,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -0.6)),
            const SizedBox(height: 8),
            Text(
                'Pick the apps to cover while your timer runs. A calm screen with a short quote appears instead.',
                style: TextStyle(color: p.mut, fontSize: 13, height: 1.5)),
            const SizedBox(height: 20),
            _status(p),
            const SizedBox(height: 20),
            TextField(
              onChanged: (v) => setState(() => q = v),
              style: TextStyle(color: p.ink),
              decoration: InputDecoration(
                hintText: 'Search apps',
                hintStyle: TextStyle(color: p.mut),
                prefixIcon: Icon(Icons.search_rounded, color: p.mut),
                filled: true,
                fillColor: p.soft,
                isDense: true,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 8),
            if (app.installed.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text('Loading your apps...',
                    style: TextStyle(color: p.mut, fontSize: 14)),
              ),
            for (final a in list) ...[
              GestureDetector(
                onTap: () => app.toggleBlocked(a['pkg']!, a['name']!),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration:
                          BoxDecoration(color: p.soft, shape: BoxShape.circle),
                      child: Text(
                          a['name']!.isEmpty ? '?' : a['name']![0].toUpperCase(),
                          style: TextStyle(
                              color: p.ac,
                              fontWeight: FontWeight.w600,
                              fontSize: 15)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(a['name']!,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: p.ink, fontSize: 15)),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 44,
                      height: 26,
                      padding: const EdgeInsets.all(3),
                      alignment: app.blocked.contains(a['pkg'])
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color:
                            app.blocked.contains(a['pkg']) ? p.ac : p.line,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle),
                      ),
                    ),
                  ]),
                ),
              ),
              hair(p),
            ],
          ],
        );
      },
    );
  }
}

// =====================================================================
//  "STAY FOCUSED" SCREEN (in-app preview of what covers blocked apps)
// =====================================================================
class StayFocusedPage extends StatelessWidget {
  const StayFocusedPage({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final name = app.blockedNames.isEmpty
        ? 'This app'
        : app.blockedNames.values.first;
    final quote = quotes[DateTime.now().second % quotes.length];
    return Scaffold(
      backgroundColor: p.bg,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(color: p.soft, shape: BoxShape.circle),
              child: Center(
                child: Container(
                  width: 80,
                  height: 80,
                  decoration:
                      BoxDecoration(color: p.ac, shape: BoxShape.circle),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text('Stay with it',
                style: TextStyle(
                    color: p.ink,
                    fontSize: 30,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -0.6)),
            const SizedBox(height: 10),
            Text('$name is shielded while you study ${app.subject}.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.mut, fontSize: 14, height: 1.5)),
            const SizedBox(height: 24),
            Text('\u201C$quote\u201D',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: p.ink,
                    fontSize: 17,
                    fontStyle: FontStyle.italic,
                    height: 1.5)),
            const SizedBox(height: 38),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                decoration: BoxDecoration(
                    color: p.ink, borderRadius: BorderRadius.circular(30)),
                child: Text('Back to studying',
                    style: TextStyle(
                        color: p.bg, fontWeight: FontWeight.w600, fontSize: 15)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

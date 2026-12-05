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
//  SHIELD (choices are saved; real blocking is the next update)
// =====================================================================
class ShieldPage extends StatelessWidget {
  const ShieldPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (c, _) {
        final p = Pal.of(c);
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
                'Choose the apps to cover while your timer runs. Your choices are saved now. Real blocking switches on in the next update.',
                style: TextStyle(color: p.mut, fontSize: 13, height: 1.5)),
            const SizedBox(height: 22),
            for (final k in app.shield.keys) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(children: [
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration:
                        BoxDecoration(color: p.soft, shape: BoxShape.circle),
                    child: Text(k.substring(0, math.min(2, k.length)),
                        style: TextStyle(
                            color: p.ac,
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Text(k,
                          style: TextStyle(color: p.ink, fontSize: 15))),
                  GestureDetector(
                    onTap: () => app.toggleShield(k),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 44,
                      height: 26,
                      padding: const EdgeInsets.all(3),
                      alignment: app.shield[k]!
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      decoration: BoxDecoration(
                        color: app.shield[k]! ? p.ac : p.line,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(
                            color: Colors.white, shape: BoxShape.circle),
                      ),
                    ),
                  ),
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
//  "STAY FOCUSED" SCREEN (preview of what covers blocked apps)
// =====================================================================
class StayFocusedPage extends StatelessWidget {
  const StayFocusedPage({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final mins = math.max(1, app.elapsed ~/ 60);
    return Scaffold(
      backgroundColor: p.bg,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(color: p.soft, shape: BoxShape.circle),
              child: Center(
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(color: p.ac, shape: BoxShape.circle),
                ),
              ),
            ),
            const SizedBox(height: 40),
            Text('Stay with it',
                style: TextStyle(
                    color: p.ink,
                    fontSize: 30,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -0.6)),
            const SizedBox(height: 10),
            Text(
                'Instagram is shielded while you study ${app.subject}.\nYou are $mins minutes in.',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.mut, fontSize: 14, height: 1.5)),
            const SizedBox(height: 36),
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
            const SizedBox(height: 18),
            GestureDetector(
              onTap: () {
                app.stop();
                Navigator.pop(context);
              },
              child: Text('End session',
                  style: TextStyle(color: p.mut, fontSize: 13)),
            ),
          ]),
        ),
      ),
    );
  }
}

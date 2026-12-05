part of 'main.dart';

// =====================================================================
//  INSIGHTS PAGE
// =====================================================================
class InsightsPage extends StatefulWidget {
  const InsightsPage({super.key});
  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> {
  int r = 0; // 0 day, 1 week, 2 month

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.tick]),
      builder: (c, _) {
        final p = Pal.of(c);
        const labels = ['Day', 'Week', 'Month'];
        return ListView(
          padding: const EdgeInsets.fromLTRB(26, 18, 26, 140),
          children: [
            Row(children: [
              for (var k = 0; k < 3; k++)
                Padding(
                  padding: const EdgeInsets.only(right: 22),
                  child: GestureDetector(
                    onTap: () => setState(() => r = k),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                              color: r == k ? p.ac : Colors.transparent,
                              width: 2),
                        ),
                      ),
                      child: Text(labels[k],
                          style: TextStyle(
                              fontSize: 15, color: r == k ? p.ink : p.mut)),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 26),
            if (r == 0) ..._day(p) else ..._range(p, r == 1),
          ],
        );
      },
    );
  }

  Widget _big(Pal p, String t) => Text(t,
      style: TextStyle(
          color: p.ink,
          fontSize: 56,
          fontWeight: FontWeight.w200,
          letterSpacing: -1.5));

  List<Widget> _day(Pal p) {
    final A = app.sessionsOn(DateTime.now());
    final st = A.fold<int>(0, (a, s) => a + s.seconds);
    if (A.isEmpty) {
      return [
        Text('Today', style: TextStyle(color: p.mut, fontSize: 13)),
        _big(p, '0 min'),
        const SizedBox(height: 14),
        Text('No sessions yet. Start the timer and your day appears here.',
            style: TextStyle(color: p.mut, fontSize: 14, height: 1.5)),
      ];
    }
    final br = <double>[];
    for (var i = 1; i < A.length; i++) {
      final g = A[i].startMin - A[i - 1].endMin;
      br.add(g > 0 ? g : 0);
    }
    final lg = A.map((s) => s.seconds / 60).reduce(math.max);
    final ab = br.isEmpty ? 0.0 : br.reduce((a, b) => a + b) / br.length;
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute.toDouble();
    final f0 = ((A.first.startMin - 10) / 60).floor() * 60.0;
    final e1 = math.max(A.last.endMin, nowMin);
    var to = (e1 / 60).ceil() * 60.0;
    if (to - f0 < 360) to = f0 + 360;
    final sp = to - f0;
    final step = (sp / 60 / 5).ceil();
    final ticks = <double>[];
    for (var h = f0; h <= to; h += step * 60.0) {
      ticks.add(h);
    }

    Widget fig(String l, String v) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l, style: TextStyle(color: p.mut, fontSize: 13)),
            const SizedBox(height: 4),
            Text(v,
                style: TextStyle(
                    color: p.ink, fontSize: 26, fontWeight: FontWeight.w300)),
          ]),
        );

    return [
      Text('Today', style: TextStyle(color: p.mut, fontSize: 13)),
      _big(p, dur(st / 60)),
      const SizedBox(height: 14),
      Text('${(st / app.goal * 100).round()}% of your ${gl(app.goal)} target',
          style: TextStyle(color: p.mut, fontSize: 13)),
      const SizedBox(height: 10),
      thinBar(p, st / app.goal, p.ac),
      const SizedBox(height: 26),
      Row(children: [fig('Sessions', '${A.length}'), fig('Longest session', dur(lg))]),
      const SizedBox(height: 24),
      Row(children: [
        fig('Average break', br.isEmpty ? 'â€“' : dur(ab)),
        fig('Study time', dur(st / 60)),
      ]),
      const SizedBox(height: 32),
      Text('Your day', style: TextStyle(color: p.mut, fontSize: 13)),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (c, box) {
        final w = box.maxWidth;
        return Column(children: [
          Container(
            height: 44,
            width: w,
            decoration: BoxDecoration(
                color: p.soft, borderRadius: BorderRadius.circular(12)),
            clipBehavior: Clip.antiAlias,
            child: Stack(children: [
              for (final s in A)
                Positioned(
                  left: (s.startMin - f0) / sp * w,
                  width: math.max(3.0, s.seconds / 60 / sp * w),
                  top: 0,
                  bottom: 0,
                  child: Container(
                    decoration: BoxDecoration(
                        color: app.colorOf(s.subject),
                        borderRadius: BorderRadius.circular(4)),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 18,
            width: w,
            child: Stack(children: [
              for (final h in ticks)
                Positioned(
                  left: (h - f0) / sp * w - 24,
                  width: 48,
                  child: Center(
                    child: Text(t12(h).replaceAll(':00', ''),
                        style: TextStyle(color: p.mut, fontSize: 11)),
                  ),
                ),
            ]),
          ),
        ]);
      }),
      const SizedBox(height: 4),
      Text('Coloured blocks are study sessions. The empty gaps are breaks.',
          style: TextStyle(color: p.mut, fontSize: 13, height: 1.5)),
      const SizedBox(height: 30),
      Text('Sessions and breaks', style: TextStyle(color: p.mut, fontSize: 13)),
      const SizedBox(height: 6),
      for (var i = 0; i < A.length; i++) ...[
        if (i > 0 && br[i - 1] > 0)
          Container(
            margin: const EdgeInsets.only(left: 4),
            padding: const EdgeInsets.fromLTRB(20, 6, 0, 6),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: p.line, width: 2)),
            ),
            child: Row(children: [
              Text('Break', style: TextStyle(color: p.mut, fontSize: 13)),
              const Spacer(),
              Text(dur(br[i - 1]), style: TextStyle(color: p.mut, fontSize: 13)),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(children: [
            dot(app.colorOf(A[i].subject)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(A[i].subject,
                    style: TextStyle(
                        color: p.ink, fontSize: 15, fontWeight: FontWeight.w600)),
                Text(
                    '${t12(A[i].startMin)} â€“ ${A[i].live ? 'now' : t12(A[i].endMin)}',
                    style: TextStyle(color: p.mut, fontSize: 13)),
              ]),
            ),
            Text(dur(A[i].seconds / 60),
                style: TextStyle(
                    color: p.ink, fontSize: 15, fontWeight: FontWeight.w500)),
          ]),
        ),
      ],
    ];
  }

  List<Widget> _range(Pal p, bool week) {
    final now = DateTime.now();
    final vals = <double>[];
    final lbl = <String>[];
    if (week) {
      for (var i = 6; i >= 0; i--) {
        final d = now.subtract(Duration(days: i));
        vals.add(app.secondsOn(d) / 3600);
        lbl.add(i == 0 ? 'Today' : wd3[d.weekday - 1]);
      }
    } else {
      for (var k = 3; k >= 0; k--) {
        var t = 0;
        for (var j = 0; j < 7; j++) {
          t += app.secondsOn(now.subtract(Duration(days: k * 7 + j)));
        }
        vals.add(t / 3600);
        lbl.add(k == 0 ? 'This wk' : 'Wk ${4 - k}');
      }
    }
    final n = vals.length;
    final tot = vals.fold<double>(0, (a, b) => a + b);
    final mx = math.max(0.1, vals.reduce(math.max));
    final m = app.bySubject(now);
    final ks = m.keys.toList()..sort((a, b) => m[b]!.compareTo(m[a]!));
    final top = ks.isEmpty ? 1 : m[ks.first]!;

    return [
      Text('Total studied', style: TextStyle(color: p.mut, fontSize: 13)),
      _big(p, hm((tot * 3600).round())),
      const SizedBox(height: 6),
      Text('Average ${hm((tot / n * 3600).round())} per ${week ? 'day' : 'week'}',
          style: TextStyle(color: p.mut, fontSize: 13)),
      const SizedBox(height: 28),
      SizedBox(
        height: 175,
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          for (var i = 0; i < n; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text(
                      vals[i] >= 10
                          ? '${vals[i].round()}h'
                          : '${vals[i].toStringAsFixed(1)}h',
                      style: TextStyle(
                          color: p.ink, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Container(
                    height: math.max(4.0, vals[i] / mx * 110),
                    decoration: BoxDecoration(
                      color: i == n - 1 ? p.ac : p.ac.withAlpha(77),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(lbl[i], style: TextStyle(color: p.mut, fontSize: 11)),
                ]),
              ),
            ),
        ]),
      ),
      const SizedBox(height: 34),
      Text('Today by subject', style: TextStyle(color: p.mut, fontSize: 13)),
      const SizedBox(height: 6),
      if (ks.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('Nothing yet today.',
              style: TextStyle(color: p.mut, fontSize: 14)),
        ),
      for (final k in ks)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(children: [
            Row(children: [
              dot(app.colorOf(k), 8),
              const SizedBox(width: 10),
              Expanded(child: Text(k, style: TextStyle(color: p.ink, fontSize: 15))),
              Text(hm(m[k]!),
                  style: TextStyle(
                      color: p.ink, fontSize: 15, fontWeight: FontWeight.w500)),
            ]),
            const SizedBox(height: 9),
            thinBar(p, m[k]! / top, app.colorOf(k), h: 4),
          ]),
        ),
    ];
  }
}

part of 'main.dart';

// =====================================================================
//  FOCUS PAGE
// =====================================================================
class FocusPage extends StatelessWidget {
  const FocusPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.tick]),
      builder: (c, _) {
        final p = Pal.of(c);
        final run = app.running;
        final el = app.elapsed;
        final td = app.today;
        return ListView(
          padding: const EdgeInsets.fromLTRB(26, 14, 26, 140),
          children: [
            Text(weekdays[DateTime.now().weekday - 1],
                style: TextStyle(color: p.mut, fontSize: 13)),
            const SizedBox(height: 6),
            Text(run ? 'Deep focus' : 'Ready when you are',
                style: TextStyle(
                    color: p.ink,
                    fontSize: 30,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -0.6)),
            const SizedBox(height: 22),
            Align(
              alignment: Alignment.centerLeft,
              child: GestureDetector(
                onTap: run
                    ? null
                    : () => showSheet(c, const SubjectSheet())
                        .whenComplete(app.changed),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  decoration: BoxDecoration(
                    color: p.sheet,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: p.line),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    dot(app.colorOf(app.subject)),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(app.subject,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: p.ink,
                              fontSize: 15,
                              fontWeight: FontWeight.w500)),
                    ),
                    if (!run) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.keyboard_arrow_down_rounded,
                          size: 20, color: p.mut),
                    ],
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 54),
            Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: '${two(el ~/ 3600)}:${two((el % 3600) ~/ 60)}',
                      style: TextStyle(
                        color: p.ink,
                        fontSize: 88,
                        fontWeight: FontWeight.w200,
                        letterSpacing: -3,
                        height: 1,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    TextSpan(
                      text: ' :${two(el % 60)}',
                      style: TextStyle(
                        color: p.ac,
                        fontSize: 30,
                        fontWeight: FontWeight.w300,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(run ? '${app.shieldCount} apps are shielded' : 'This session',
                style: TextStyle(color: p.mut, fontSize: 13)),
            const SizedBox(height: 34),
            GestureDetector(
              onTap: () => showSheet(c, const TargetSheet()),
              behavior: HitTestBehavior.opaque,
              child: Row(children: [
                Text('${hm(td)} of ${gl(app.goal)} today',
                    style: TextStyle(color: p.mut, fontSize: 13)),
                Icon(Icons.chevron_right_rounded, size: 18, color: p.mut),
              ]),
            ),
            const SizedBox(height: 10),
            thinBar(p, td / app.goal, p.ac),
            const SizedBox(height: 54),
            Center(
              child: GestureDetector(
                onTap: () => run ? app.stop() : app.start(),
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: run ? p.ac : p.ink,
                    boxShadow: run
                        ? [
                            BoxShadow(
                                color: p.ac.withAlpha(110),
                                blurRadius: 36,
                                offset: const Offset(0, 10))
                          ]
                        : null,
                  ),
                  child: Icon(
                      run ? Icons.stop_rounded : Icons.play_arrow_rounded,
                      size: 42,
                      color: run ? p.on : p.bg),
                ),
              ),
            ),
            if (run) ...[
              const SizedBox(height: 18),
              Center(
                child: GestureDetector(
                  onTap: () => Navigator.push(c,
                      MaterialPageRoute(builder: (_) => const StayFocusedPage())),
                  child: Text('Preview blocked-app screen',
                      style: TextStyle(color: p.mut, fontSize: 13)),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

// ---- subject sheet with editor ----
class SubjectSheet extends StatefulWidget {
  const SubjectSheet({super.key});
  @override
  State<SubjectSheet> createState() => _SubjectSheetState();
}

class _SubjectSheetState extends State<SubjectSheet> {
  bool edit = false;
  final nc = TextEditingController();

  @override
  void dispose() {
    nc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (c, _) {
        final p = Pal.of(c);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sheetHead(
                p,
                edit ? 'Edit subjects' : 'Choose subject',
                textAction(p, edit ? 'Done' : 'Edit',
                    () => setState(() => edit = !edit))),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (var i = 0; i < app.subjects.length; i++) ...[
                    edit ? _editRow(p, i) : _pickRow(c, p, i),
                    hair(p),
                  ],
                  if (edit)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        dot(p.line),
                        const SizedBox(width: 14),
                        Expanded(
                          child: TextField(
                            controller: nc,
                            style: TextStyle(color: p.ink, fontSize: 16),
                            decoration: InputDecoration(
                              hintText: 'Add a subject',
                              hintStyle: TextStyle(color: p.mut),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                            onSubmitted: (v) {
                              app.addSubject(v);
                              nc.clear();
                            },
                          ),
                        ),
                        textAction(p, 'Add', () {
                          app.addSubject(nc.text);
                          nc.clear();
                        }),
                      ]),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _pickRow(BuildContext c, Pal p, int i) {
    final s = app.subjects[i];
    return InkWell(
      onTap: () {
        app.selectSubject(s.name);
        Navigator.pop(c);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(children: [
          dot(s.color),
          const SizedBox(width: 14),
          Expanded(child: Text(s.name, style: TextStyle(color: p.ink, fontSize: 16))),
          if (s.name == app.subject) Icon(Icons.check_rounded, size: 20, color: p.ac),
        ]),
      ),
    );
  }

  Widget _editRow(Pal p, int i) {
    final s = app.subjects[i];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        dot(s.color),
        const SizedBox(width: 14),
        Expanded(
          child: TextFormField(
            key: ObjectKey(s),
            initialValue: s.name,
            style: TextStyle(color: p.ink, fontSize: 16),
            decoration:
                const InputDecoration(border: InputBorder.none, isDense: true),
            onChanged: (v) => app.renameSubject(i, v),
          ),
        ),
        IconButton(
          icon: Icon(Icons.close_rounded, color: p.mut, size: 20),
          onPressed: () => app.deleteSubject(i),
        ),
      ]),
    );
  }
}

// ---- daily target sheet ----
class TargetSheet extends StatelessWidget {
  const TargetSheet({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (c, _) {
        final p = Pal.of(c);
        Widget step(IconData ic, int d) => GestureDetector(
              onTap: () => app.setGoal(app.goal + d),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                    shape: BoxShape.circle, border: Border.all(color: p.line)),
                child: Icon(ic, color: p.ink),
              ),
            );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sheetHead(p, 'Daily target', textAction(p, 'Done', () => Navigator.pop(c))),
            const SizedBox(height: 18),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              step(Icons.remove_rounded, -1800),
              SizedBox(
                width: 170,
                child: Text(gl(app.goal),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: p.ink,
                        fontSize: 48,
                        fontWeight: FontWeight.w200,
                        letterSpacing: -1.5)),
              ),
              step(Icons.add_rounded, 1800),
            ]),
            const SizedBox(height: 22),
            Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  for (final h in [4, 6, 8, 10])
                    GestureDetector(
                      onTap: () => app.setGoal(h * 3600),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color:
                              app.goal == h * 3600 ? p.ac : Colors.transparent,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                              color: app.goal == h * 3600 ? p.ac : p.line),
                        ),
                        child: Text('${h}h',
                            style: TextStyle(
                                fontSize: 14,
                                color: app.goal == h * 3600 ? p.on : p.ink)),
                      ),
                    ),
                ]),
            const SizedBox(height: 16),
            Center(
              child: Text('Your progress bar follows this target.',
                  style: TextStyle(color: p.mut, fontSize: 13)),
            ),
          ],
        );
      },
    );
  }
}

import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../draw_board.dart';
import '../l10n.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

/// The only way to open a note: a locked one always asks for the PIN.
Future<void> openNote(BuildContext context, Note n, {bool isNew = false}) async {
  if (n.locked && !await askPin(context)) return;
  if (!context.mounted) return;
  await Navigator.push(context, MaterialPageRoute(builder: (_) => NoteEditor(n, isNew: isNew)));
}

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});
  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  String q = '';
  int tab = 0; // 0 all, 1 note, 2 paint, 3 smart, 4 checklist
  bool archive = false;

  bool inTab(Note n) => switch (tab) {
        1 => !n.smart && n.page < 3,
        2 => n.isPaint,
        3 => n.smart,
        4 => n.page == 3,
        _ => true,
      };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (c, _) {
          final ql = q.toLowerCase();
          final list = store.notes.where((n) => !n.trashed).where((n) {
            return n.archived == archive && inTab(n);
          }).where((n) => ql.isEmpty || n.title.toLowerCase().contains(ql) ||
              (!n.locked && (n.body.toLowerCase().contains(ql) || n.items.any((i) => i.text.toLowerCase().contains(ql))))).toList()
            ..sort((a, b) {
              if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
              return b.id.compareTo(a.id);
            });
          return Scaffold(
            backgroundColor: Colors.transparent,
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () {
                final n = Note(newId())..color = kPastels[DateTime.now().second % kPastels.length].value;
                n.page = tab == 2 ? 4 : tab == 4 ? 3 : 1;
                n.checklist = n.page == 3;
                n.smart = tab == 3;
                openNote(context, n, isNew: true);
              },
              icon: const Icon(Icons.edit_rounded), label: Text(t('newNote')),
            ),
            body: Column(children: [
              PageTitle(t('notes'), trailing: ToolButton(Icons.inventory_2_outlined, () => setState(() => archive = !archive), on: archive, tip: t('archive'))),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: PaperCard(
                  radius: 28, padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: (v) => setState(() => q = v),
                    decoration: InputDecoration(icon: const Icon(Icons.search_rounded), hintText: t('search'), border: InputBorder.none),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final (i, k) in const ['all', 'note', 'paint', 'smart', 'checklist'].indexed)
                      TagChip(t(k), tab == i, () => setState(() => tab = i)),
                  ]),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? EmptyState(Icons.edit_note_rounded, t('empty'))
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 96),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 240, mainAxisExtent: 200, crossAxisSpacing: 14, mainAxisSpacing: 18),
                        itemCount: list.length,
                        itemBuilder: (_, i) => _card(list[i]),
                      ),
              ),
            ]),
          );
        },
      );

  Widget _card(Note n) {
    final pastel = n.color != 0;
    final fg = n.fontColor != 0 ? Color(n.fontColor) : (pastel ? P.ink : null);
    final seed = int.parse(n.id) % 7;
    return PaperCard(
      color: pastel ? Color(n.color) : null,
      tape: kTapes[seed % 4], angle: (seed - 3) * 0.008,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 10),
      onTap: () => openNote(context, n),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(n.title.isEmpty ? '—' : n.title, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: fg, fontFamily: serifFor()))),
          if (n.pinned) const Icon(Icons.push_pin_rounded, size: 17, color: P.terracotta),
        ]),
        const SizedBox(height: 6),
        Expanded(
          child: n.locked
              ? Center(child: Icon(Icons.lock_rounded, size: 38, color: fg?.withOpacity(.5) ?? P.inkSoft))
              : n.isPaint
                  ? SizedBox.expand(child: n.draw == null ? null : DrawingView(n.draw!))
                  : Text(n.checklist ? n.items.map((e) => '${e.done ? '☑' : '☐'} ${e.text}').join('\n') : n.body,
                  overflow: TextOverflow.fade, style: TextStyle(color: fg, height: 1.35)),
        ),
        Row(children: [
          if (n.marked) const Icon(Icons.star_rounded, size: 18, color: P.mustard),
          if (n.images.isNotEmpty) Icon(Icons.image_outlined, size: 17, color: fg ?? P.inkSoft),
          if (n.audio.isNotEmpty) Icon(Icons.mic_none_rounded, size: 17, color: fg ?? P.inkSoft),
          const Spacer(),
          if (n.remind != null) ...[
            Icon(Icons.alarm_rounded, size: 15, color: fg ?? P.inkSoft), const SizedBox(width: 3),
            Text(fmtTime(n.remind!.hour, n.remind!.minute), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg ?? P.inkSoft)),
          ],
        ]),
      ]),
    );
  }
}

class TrashPage extends StatelessWidget {
  const TrashPage({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (c, _) {
          final items = <(IconData, String, VoidCallback, VoidCallback)>[
            for (final n in store.notes.where((n) => n.trashed))
              (n.isPaint ? Icons.brush_rounded : Icons.sticky_note_2_rounded, n.title.isNotEmpty ? n.title : n.locked ? '🔒' : n.body,
                  () => store.restoreNote(n), () => store.purgeNote(n)),
            for (final d in store.dailies.where((d) => d.trashed))
              (d.alarm ? Icons.alarm_rounded : Icons.auto_awesome_rounded, d.title.isEmpty ? fmtTime(d.hour, d.minute) : d.title,
                  () => store.restoreDaily(d), () => store.purgeDaily(d)),
            for (final d in store.tables.where((d) => d.trashed))
              (Icons.grid_on_rounded, d.title.isEmpty ? '—' : d.title, () => store.trashTable(d, false), () => store.purgeTable(d)),
          ];
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: Column(children: [
              PageTitle(t('trash'), trailing: items.isEmpty ? null : IconButton.filledTonal(
                icon: const Icon(Icons.delete_forever_rounded),
                onPressed: () async { if (await confirm(c, t('purgeAsk'))) store.emptyTrash(); },
              )),
              Expanded(
                child: items.isEmpty
                    ? EmptyState(Icons.delete_outline_rounded, t('empty'))
                    : Narrow(ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), children: [
                        for (final (icon, label, restore, purge) in items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: PaperCard(
                              child: Row(children: [
                                Icon(icon, color: P.inkSoft), const SizedBox(width: 10),
                                Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                                IconButton(icon: const Icon(Icons.restore_rounded), tooltip: t('restore'), onPressed: restore),
                                IconButton(icon: const Icon(Icons.delete_forever_rounded, color: P.terracotta), tooltip: t('delete'), onPressed: () async { if (await confirm(c, t('purgeAsk'))) purge(); }),
                              ]),
                            ),
                          ),
                      ])),
              ),
            ]),
          );
        },
      );
}

class NoteEditor extends StatefulWidget {
  final Note n;
  final bool isNew;
  const NoteEditor(this.n, {super.key, this.isNew = false});
  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late final Note n = widget.n;
  late final title = TextEditingController(text: n.title);
  late final body = TextEditingController(text: n.body);
  final player = AudioPlayer();
  String group = ''; // open toolbar row

  @override
  void dispose() { player.dispose(); title.dispose(); body.dispose(); super.dispose(); }

  Future<void> commit() async {
    n.title = title.text; n.body = body.text;
    final empty = n.title.isEmpty && n.body.isEmpty && n.items.isEmpty && n.images.isEmpty && n.audio.isEmpty && (n.draw?.strokes.isEmpty ?? true);
    if (empty && widget.isNew && !store.notes.contains(n)) return;
    await store.upsertNote(n);
  }

  Future<String> keep(String path) async {
    final dir = await getApplicationDocumentsDirectory();
    final f = await File(path).copy('${dir.path}/${newId()}_${path.split(Platform.pathSeparator).last}');
    return f.path;
  }

  Future<void> addImage() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 1600);
    if (x != null) { final p = await keep(x.path); setState(() => n.images.add(p)); }
  }

  Future<void> addAudio() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.audio);
    final p = r?.files.single.path;
    if (p != null) { final k = await keep(p); setState(() => n.audio.add(k)); }
  }

  Future<void> pickReminder() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: n.remind ?? now, firstDate: now.subtract(const Duration(days: 1)), lastDate: DateTime(now.year + 10));
    if (d == null || !mounted) return;
    final tm = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(n.remind ?? now));
    if (tm == null) return;
    setState(() => n.remind = DateTime(d.year, d.month, d.day, tm.hour, tm.minute));
  }

  Widget _tb(IconData i, VoidCallback f, {bool on = false, String? tip}) => IconButton(
      icon: Icon(i, color: on ? Theme.of(context).colorScheme.primary : null), tooltip: tip, onPressed: f,
      style: on ? IconButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(.14)) : null);

  void setPage(int p) => setState(() {
        if (p == 3 && n.items.isEmpty && body.text.isNotEmpty) n.items = [for (final l in body.text.split('\n')) CheckItem(l)];
        if (n.page == 3 && p != 3 && p != 4 && body.text.isEmpty) body.text = n.items.map((e) => e.text).join('\n');
        n.page = p;
        n.checklist = p == 3;
        group = '';
      });

  Future<void> delete() async {
    await commit(); // a new note goes to the Trash too, if it has content
    if (store.notes.contains(n)) await store.trashNote(n);
    if (mounted) Navigator.pop(context);
  }

  Widget _group(String g, IconData i, String tip) => _tb(i, () => setState(() => group = group == g ? '' : g), on: group == g, tip: t(tip));

  List<Widget> _sub() => switch (group) {
        'page' => [
            for (final (p, k) in const [(0, 'blank'), (1, 'lined'), (2, 'grid'), (3, 'checklist'), (4, 'paint')])
              Padding(padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6), child: TagChip(t(k), n.page == p, () => setPage(p))),
          ],
        'format' => [
            _tb(Icons.format_bold_rounded, () => setState(() => n.bold = !n.bold), on: n.bold),
            _tb(Icons.format_italic_rounded, () => setState(() => n.italic = !n.italic), on: n.italic),
            _tb(Icons.format_underlined_rounded, () => setState(() => n.underline = !n.underline), on: n.underline),
            DropdownButton<String>(
              value: n.font, underline: const SizedBox(),
              items: [for (final (v, label) in const [('', 'Aa'), ('serif', 'Serif'), ('monospace', 'Mono'), ('cursive', 'Cursive')])
                DropdownMenuItem(value: v, child: Text(label, style: TextStyle(fontFamily: v.isEmpty ? null : v)))],
              onChanged: (v) => setState(() => n.font = v ?? ''),
            ),
            SizedBox(width: 120, child: Slider(min: 12, max: 36, value: n.fontSize, onChanged: (v) => setState(() => n.fontSize = v))),
          ],
        'color' => [
            _tb(Icons.format_color_text_rounded, () async { final c = await pickColor(context, text: true); if (c != null) setState(() => n.fontColor = c); }),
            _tb(Icons.palette_outlined, () async { final c = await pickColor(context); if (c != null) setState(() => n.color = c); }),
          ],
        'insert' => [_tb(Icons.image_outlined, addImage), _tb(Icons.audio_file_outlined, addAudio)],
        _ => [],
      };

  Widget _ticket(bool pastel) => PaperCard(
                        color: pastel ? Colors.white.withOpacity(.55) : null, radius: 12, onTap: pickReminder,
                        child: Column(children: [
                          Row(children: [
                            const IconBadge(Icons.alarm_rounded, P.terracotta), const SizedBox(width: 12),
                            Expanded(child: Text(
                              n.remind == null ? t('reminder') : '${fmtDate(n.remind!)}   ${fmtTime(n.remind!.hour, n.remind!.minute)}',
                              style: TextStyle(fontWeight: FontWeight.w700, color: pastel ? P.ink : null))),
                            if (n.remind != null) IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => n.remind = null)),
                          ]),
                          if (n.remind != null)
                            Wrap(spacing: 10, children: [
                              DropdownButton<String>(
                                value: n.repeat,
                                items: [
                                  DropdownMenuItem(value: 'none', child: Text(t('once'))),
                                  DropdownMenuItem(value: 'daily', child: Text(t('daily'))),
                                  DropdownMenuItem(value: 'weekly', child: Text(t('weekly'))),
                                  DropdownMenuItem(value: 'monthly', child: Text(t('monthly'))),
                                ],
                                onChanged: (v) => setState(() => n.repeat = v ?? 'none'),
                              ),
                              SizedBox(width: 190, child: SoundPicker(value: n.sound, onChanged: (v) => setState(() => n.sound = v))),
                            ]),
                        ]),
                      );

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    final pastel = n.color != 0;
    final sheet = pastel ? Color(n.color) : (dark ? P.nightCard : P.paper);
    final fg = n.fontColor != 0 ? Color(n.fontColor) : (pastel ? P.ink : null);
    final style = TextStyle(
      fontSize: n.fontSize, height: 1.7, color: fg,
      fontWeight: n.bold ? FontWeight.bold : FontWeight.normal,
      fontStyle: n.italic ? FontStyle.italic : FontStyle.normal,
      decoration: n.underline ? TextDecoration.underline : TextDecoration.none,
      fontFamily: n.font.isEmpty ? null : n.font,
    );
    final strut = StrutStyle(fontSize: n.fontSize, height: 1.7, forceStrutHeight: true);
    final lineColor = (pastel ? P.ink : P.inkSoft).withOpacity(.16);

    return PopScope(
      onPopInvoked: (_) => commit(),
      child: Scaffold(
        appBar: AppBar(
          actions: [
            _tb(n.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined, () => setState(() => n.pinned = !n.pinned), on: n.pinned, tip: t('pin')),
            _tb(n.marked ? Icons.star_rounded : Icons.star_border_rounded, () => setState(() => n.marked = !n.marked), on: n.marked),
            _tb(n.locked ? Icons.lock_rounded : Icons.lock_open_rounded, () async {
              if (!n.locked && !store.unlocked && !await askPin(context)) return;
              setState(() => n.locked = !n.locked);
            }, on: n.locked, tip: t('lock')),
            _tb(Icons.inventory_2_outlined, () async { n.archived = !n.archived; await commit(); if (mounted) Navigator.pop(context); }, tip: t('archive')),
            _tb(Icons.ios_share_rounded, () => Share.share('${title.text}\n${n.checklist ? n.items.map((e) => e.text).join('\n') : body.text}')),
            _tb(Icons.delete_outline_rounded, delete, tip: t('delete')),
          ],
        ),
        body: PaperBackground(
          child: Narrow(Column(children: [
            if (!n.isPaint)
              Toolbar([
                _group('page', Icons.description_outlined, 'pageType'),
                _group('format', Icons.edit_rounded, 'write'),
                _group('color', Icons.color_lens_rounded, 'colors'),
                _group('insert', Icons.add_photo_alternate_outlined, 'add'),
              ], _sub()),
            if (n.isPaint) ...[
              Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: TextField(controller: title,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, fontFamily: serifFor()),
                  decoration: InputDecoration(hintText: t('paint'), border: InputBorder.none, isDense: true))),
              Expanded(child: DrawBoard(n, onDelete: delete, onPageType: setPage)),
            ] else
            // the paper sheet
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                decoration: BoxDecoration(
                  color: sheet, borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: dark ? Colors.white10 : P.line),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? .4 : .12), blurRadius: 14, offset: const Offset(0, 6))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(children: [
                    if (n.page == 2) Positioned.fill(child: CustomPaint(painter: _GridPainter(lineColor))),
                    PositionedDirectional(start: 46, top: 0, bottom: 0, child: Container(width: 1.4, color: P.terracotta.withOpacity(.35))),
                    ListView(padding: const EdgeInsetsDirectional.fromSTEB(60, 16, 18, 24), children: [
                      TextField(
                        controller: title,
                        style: style.copyWith(fontSize: n.fontSize + 6, fontWeight: FontWeight.w800, height: 1.3, fontFamily: n.font.isEmpty ? serifFor() : n.font),
                        decoration: InputDecoration(hintText: t('newNote'), border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                      ),
                      const SizedBox(height: 8),
                      if (!n.checklist)
                        CustomPaint(
                          painter: n.page == 1 ? LinesPainter(n.fontSize * 1.7, lineColor) : null,
                          child: TextField(
                            controller: body, style: style, strutStyle: strut, maxLines: null, minLines: 10,
                            decoration: const InputDecoration(border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
                          ),
                        )
                      else ...[
                        for (var i = 0; i < n.items.length; i++)
                          Row(children: [
                            Checkbox(value: n.items[i].done, activeColor: P.sage, onChanged: (v) => setState(() => n.items[i].done = v ?? false)),
                            Expanded(child: TextFormField(
                              key: ValueKey('${n.items[i].hashCode}'), initialValue: n.items[i].text,
                              style: style.copyWith(decoration: n.items[i].done ? TextDecoration.lineThrough : style.decoration),
                              onChanged: (v) => n.items[i].text = v,
                              decoration: const InputDecoration(border: InputBorder.none, isDense: true),
                            )),
                            IconButton(icon: const Icon(Icons.close_rounded, size: 18), onPressed: () => setState(() => n.items.removeAt(i))),
                          ]),
                        TextButton.icon(onPressed: () => setState(() => n.items.add(CheckItem(''))), icon: const Icon(Icons.add_rounded), label: Text(t('add'))),
                      ],
                      const SizedBox(height: 10),
                      Wrap(spacing: 10, runSpacing: 10, children: [
                        for (final p in n.images)
                          Stack(clipBehavior: Clip.none, children: [
                            Container(
                              padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(.18), blurRadius: 6, offset: const Offset(0, 3))]),
                              child: Image.file(File(p), width: 130, height: 130, fit: BoxFit.cover, cacheWidth: 400),
                            ),
                            Positioned(top: -8, right: -8, child: InkWell(onTap: () => setState(() => n.images.remove(p)), child: const CircleAvatar(radius: 12, backgroundColor: P.terracotta, child: Icon(Icons.close_rounded, size: 15, color: Colors.white)))),
                          ]),
                      ]),
                      for (final a in n.audio)
                        ListTile(
                          dense: true, contentPadding: EdgeInsets.zero,
                          leading: const IconBadge(Icons.play_arrow_rounded, P.sky),
                          title: Text(a.split(Platform.pathSeparator).last, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg)),
                          onTap: () => player.play(DeviceFileSource(a)),
                          trailing: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(() => n.audio.remove(a))),
                        ),
                    ]),
                  ]),
                ),
              ),
            ),
            // reminder ticket pinned to the bottom of the screen
            SafeArea(
              top: false,
              child: Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 10), child: _ticket(pastel)),
            ),
          ])),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final Color color;
  _GridPainter(this.color);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = color;
    for (var y = 28.0; y < s.height; y += 28) { c.drawLine(Offset(0, y), Offset(s.width, y), p); }
    for (var x = 28.0; x < s.width; x += 28) { c.drawLine(Offset(x, 0), Offset(x, s.height), p); }
  }
  @override
  bool shouldRepaint(covariant _GridPainter o) => o.color != color;
}

import 'package:flutter/material.dart';
import '../draw_board.dart';
import '../l10n.dart';
import '../store.dart';
import '../widgets.dart';
import '../theme.dart';
class DrawPage extends StatefulWidget {
  const DrawPage({super.key});
  static Note? current; // the page being drawn survives switching sections
  @override
  State<DrawPage> createState() => _DrawPageState();
}

class _DrawPageState extends State<DrawPage> {
  Note fresh() => Note(newId())..page = 4..title = t('paint');

  @override
  Widget build(BuildContext context) {
    var n = DrawPage.current;
    if (n == null || n.trashed || n.locked) n = DrawPage.current = fresh();
    final note = n;
    return Column(children: [
      PageTitle(t('paint'), trailing: IconButton.filledTonal(
          icon: const Icon(Icons.note_add_rounded), tooltip: t('newPage'), onPressed: () => setState(() => DrawPage.current = fresh()))),
      Expanded(child: DrawBoard(note, key: ValueKey(note.id), onDelete: () async {
        if (store.notes.contains(note)) await store.trashNote(note);
        if (mounted) setState(() => DrawPage.current = fresh());
      })),
    ]);
  }
}

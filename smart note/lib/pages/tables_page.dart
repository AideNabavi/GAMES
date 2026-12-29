import 'package:flutter/material.dart';
import '../l10n.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class TablesPage extends StatelessWidget {
  const TablesPage({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (c, _) => Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton(
            child: const Icon(Icons.add_rounded),
            onPressed: () {
              final doc = TableDoc(newId())..rows = [List<String>.filled(3, '', growable: true)];
              store.tables.add(doc);
              Navigator.push(c, MaterialPageRoute(builder: (_) => TableEditor(doc)));
            },
          ),
          body: Column(children: [
            PageTitle(t('tables')),
            Expanded(
              child: store.liveTables.isEmpty
                  ? EmptyState(Icons.grid_on_rounded, t('empty'))
                  : Narrow(ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), children: [
                      for (final doc in store.liveTables)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: PaperCard(
                            tape: P.sky,
                            onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => TableEditor(doc))),
                            child: Row(children: [
                              const IconBadge(Icons.grid_on_rounded, P.sky), const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(doc.title.isEmpty ? '—' : doc.title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, fontFamily: serifFor())),
                                Text(lz('${doc.cols} × ${doc.rows.length}'), style: const TextStyle(color: P.inkSoft)),
                              ])),
                              IconButton(icon: const Icon(Icons.delete_outline_rounded, color: P.inkSoft), onPressed: () => store.trashTable(doc)),
                            ]),
                          ),
                        ),
                    ])),
            ),
          ]),
        ),
      );
}

class TableEditor extends StatefulWidget {
  final TableDoc doc;
  const TableEditor(this.doc, {super.key});
  @override
  State<TableEditor> createState() => _TableEditorState();
}

class _TableEditorState extends State<TableEditor> {
  late final doc = widget.doc..rows = (widget.doc.rows.isEmpty ? [List<String>.filled(widget.doc.cols, '', growable: true)] : widget.doc.rows);
  late final title = TextEditingController(text: doc.title);

  @override
  void initState() {
    super.initState();
    doc.rows = [for (final r in doc.rows) List<String>.of(r)]; // make every row growable
    for (final r in doc.rows) { while (r.length < doc.cols) { r.add(''); } while (r.length > doc.cols) { r.removeLast(); } }
  }

  void setCols(int n) => setState(() {
        doc.cols = n;
        for (final r in doc.rows) {
          while (r.length < n) { r.add(''); }
          while (r.length > n) { r.removeLast(); }
        }
      });

  @override
  Widget build(BuildContext context) {
    final dark = isDark(context);
    return PopScope(
      onPopInvoked: (_) { doc.title = title.text; store.save(); },
      child: Scaffold(
        appBar: AppBar(
          title: TextField(controller: title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, fontFamily: serifFor()),
              decoration: InputDecoration(hintText: t('tables'), border: InputBorder.none)),
          actions: [
            DropdownButton<int>(
              value: doc.cols, underline: const SizedBox(),
              items: [for (var i = 2; i <= 10; i++) DropdownMenuItem(value: i, child: Text('${lz(i)} ▥'))],
              onChanged: (v) => setCols(v ?? doc.cols),
            ),
            IconButton(icon: const Icon(Icons.remove_circle_outline_rounded), onPressed: doc.rows.length <= 1 ? null : () => setState(doc.rows.removeLast)),
            const SizedBox(width: 4),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => setState(() => doc.rows.add(List<String>.filled(doc.cols, '', growable: true))),
          child: const Icon(Icons.add_rounded),
        ),
        body: PaperBackground(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 100),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                decoration: BoxDecoration(
                  color: dark ? P.nightCard : P.paper, borderRadius: BorderRadius.circular(10),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(dark ? .4 : .12), blurRadius: 12, offset: const Offset(0, 5))],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Table(
                    defaultColumnWidth: const FixedColumnWidth(140),
                    border: TableBorder.all(color: dark ? Colors.white12 : P.line),
                    children: [
                      for (var r = 0; r < doc.rows.length; r++)
                        TableRow(
                          decoration: BoxDecoration(color: r == 0 ? P.terracotta.withOpacity(.12) : null),
                          children: [
                            for (var c = 0; c < doc.cols; c++)
                              TextFormField(
                                key: ValueKey('${doc.id}-$r-$c-${doc.rows.length}'),
                                initialValue: doc.rows[r][c], maxLines: null,
                                style: TextStyle(fontWeight: r == 0 ? FontWeight.w800 : FontWeight.normal),
                                onChanged: (v) => doc.rows[r][c] = v,
                                decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.all(10)),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crypto/crypto.dart';
import 'notif.dart';

String newId() => DateTime.now().microsecondsSinceEpoch.toString();
String dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';
int _base(String id) => (int.parse(id) % 100000000) * 10;

class CheckItem {
  String text; bool done;
  CheckItem(this.text, [this.done = false]);
  Map toJson() => {'t': text, 'd': done};
  factory CheckItem.fromJson(Map j) => CheckItem(j['t'] ?? '', j['d'] ?? false);
}

/// A drawing is saved as data (not a picture), so it reopens exactly as it was drawn.
class Stroke {
  final int color, shape;
  final double width;
  final bool square, erase;
  final List<Offset> p;
  Stroke(this.color, this.width, this.shape, this.p, {this.square = false, this.erase = false});
  Map toJson() => {'c': color, 'w': width, 'k': shape, 'q': square, 'e': erase, 'p': [for (final o in p) ...[o.dx, o.dy]]};
  factory Stroke.fromJson(Map j) {
    final v = [for (final x in j['p'] as List) (x as num).toDouble()];
    return Stroke(j['c'], (j['w'] as num).toDouble(), j['k'], [for (var i = 0; i + 1 < v.length; i += 2) Offset(v[i], v[i + 1])],
        square: j['q'] ?? false, erase: j['e'] ?? false);
  }
}

class Drawing {
  double w = 0, h = 0;
  int paper = 0; // 0 blank, 1 lined, 2 grid
  int bg = 0xFFFFFCF5;
  List<Stroke> strokes = [];
  Drawing();
  Map toJson() => {'w': w, 'h': h, 'paper': paper, 'bg': bg, 's': strokes.map((e) => e.toJson()).toList()};
  Drawing.fromJson(Map j) {
    w = (j['w'] as num).toDouble(); h = (j['h'] as num).toDouble(); paper = j['paper']; bg = j['bg'];
    strokes = [for (final s in j['s'] as List) Stroke.fromJson(s)];
  }
}

class Note {
  final String id;
  String title = '', body = '', repeat = 'none', font = '';
  String? sound;
  List<CheckItem> items = [];
  List<String> images = [], audio = [];
  bool checklist = false, pinned = false, archived = false, trashed = false,
      locked = false, marked = false, smart = false, bold = false, italic = false, underline = false;
  int color = 0, fontColor = 0;
  double fontSize = 16;
  DateTime? remind;
  int page = 1; // 0 blank, 1 lined, 2 grid, 3 checklist, 4 paint
  Drawing? draw;
  String enc = ''; // encrypted content of a locked note
  Note(this.id);
  bool get isPaint => page == 4;
  int get nid => _base(id);

  Map<String, dynamic> toJson() {
    if (!locked) enc = '';
    if (locked && store.unlocked) {
      enc = store.seal(jsonEncode({'b': body, 'i': items.map((e) => e.toJson()).toList(), 'd': draw?.toJson()}));
    }
    final hide = locked && enc.isNotEmpty;
    return {
      'id': id, 'title': title, 'body': hide ? '' : body, 'repeat': repeat, 'font': font, 'sound': sound,
      'items': hide ? [] : items.map((e) => e.toJson()).toList(), 'images': images, 'audio': audio,
      'checklist': checklist, 'pinned': pinned, 'archived': archived, 'trashed': trashed,
      'locked': locked, 'marked': marked, 'smart': smart, 'bold': bold, 'italic': italic, 'underline': underline,
      'color': color, 'fontColor': fontColor, 'fontSize': fontSize, 'remind': remind?.millisecondsSinceEpoch,
      'page': page, 'draw': hide ? null : draw?.toJson(), 'enc': enc,
    };
  }

  Note.fromJson(Map j) : id = j['id'] {
    title = j['title'] ?? ''; body = j['body'] ?? ''; repeat = j['repeat'] ?? 'none';
    font = j['font'] ?? ''; sound = j['sound'];
    items = ((j['items'] ?? []) as List).map((e) => CheckItem.fromJson(e)).toList();
    images = List<String>.from(j['images'] ?? []); audio = List<String>.from(j['audio'] ?? []);
    checklist = j['checklist'] ?? false; pinned = j['pinned'] ?? false;
    archived = j['archived'] ?? false; trashed = j['trashed'] ?? false;
    locked = j['locked'] ?? false; marked = j['marked'] ?? false; smart = j['smart'] ?? false;
    bold = j['bold'] ?? false; italic = j['italic'] ?? false; underline = j['underline'] ?? false;
    color = j['color'] ?? 0; fontColor = j['fontColor'] ?? 0;
    fontSize = (j['fontSize'] ?? 16).toDouble();
    remind = j['remind'] == null ? null : DateTime.fromMillisecondsSinceEpoch(j['remind']);
    page = j['page'] ?? (checklist ? 3 : 1);
    draw = j['draw'] == null ? null : Drawing.fromJson(j['draw']);
    enc = j['enc'] ?? '';
  }
}

class Daily {
  final String id;
  String title = '';
  int hour = 8, minute = 0;
  List<int> days = [1, 2, 3, 4, 5, 6, 7]; // DateTime.weekday
  String? sound, noteId; // noteId = note linked to this schedule
  bool enabled = true, alarm = false, trashed = false;
  DateTime created = DateTime.now();
  Set<String> done = {};
  Daily(this.id);
  int get nid => _base(id);
  bool get doneToday => done.contains(dayKey(DateTime.now()));
  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'hour': hour, 'minute': minute, 'days': days, 'sound': sound, 'noteId': noteId,
        'enabled': enabled, 'alarm': alarm, 'created': created.millisecondsSinceEpoch, 'done': done.toList(), 'trashed': trashed,
      };
  Daily.fromJson(Map j) : id = j['id'] {
    title = j['title'] ?? ''; hour = j['hour'] ?? 8; minute = j['minute'] ?? 0;
    days = List<int>.from(j['days'] ?? days); sound = j['sound']; noteId = j['noteId'];
    enabled = j['enabled'] ?? true; alarm = j['alarm'] ?? false;
    created = DateTime.fromMillisecondsSinceEpoch(j['created'] ?? 0);
    done = Set<String>.from(j['done'] ?? []);
    trashed = j['trashed'] ?? false;
  }
}

class TableDoc {
  final String id;
  String title = '';
  int cols = 3;
  bool trashed = false;
  List<List<String>> rows = [];
  TableDoc(this.id);
  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'cols': cols, 'rows': rows, 'trashed': trashed};
  TableDoc.fromJson(Map j) : id = j['id'] {
    title = j['title'] ?? ''; cols = j['cols'] ?? 3; trashed = j['trashed'] ?? false;
    rows = ((j['rows'] ?? []) as List).map((r) => List<String>.from(r)).toList();
    if (rows.isEmpty) rows = [List<String>.filled(cols, '', growable: true)];
    for (final r in rows) { while (r.length < cols) { r.add(''); } while (r.length > cols) { r.removeLast(); } }
  }
}

class Store extends ChangeNotifier {
  List<Note> notes = [];
  List<Daily> dailies = [];
  List<TableDoc> tables = [];
  String lang = 'fa', cal = 'jalali', pinHash = '';
  bool dark = false, sound = true, vibrate = true;
  SharedPreferences? _sp;
  List<int>? _key; // derived from the PIN, kept in memory only
  int cdEnd = 0, cdTotal = 0; // running countdown (ms)
  bool get unlocked => _key != null;
  List<Daily> get liveDailies => dailies.where((d) => !d.trashed).toList();
  List<TableDoc> get liveTables => tables.where((d) => !d.trashed).toList();
  ThemeMode get themeMode => dark ? ThemeMode.dark : ThemeMode.light;

  Future<void> load() async {
    _sp = await SharedPreferences.getInstance();
    final s = _sp!.getString('data');
    if (s == null) return;
    final j = jsonDecode(s);
    notes = ((j['notes'] ?? []) as List).map((e) => Note.fromJson(e)).toList();
    dailies = ((j['dailies'] ?? []) as List).map((e) => Daily.fromJson(e)).toList();
    tables = ((j['tables'] ?? []) as List).map((e) => TableDoc.fromJson(e)).toList();
    cdEnd = j['cdEnd'] ?? 0; cdTotal = j['cdTotal'] ?? 0;
    lang = j['lang'] ?? lang; cal = j['cal'] ?? cal; pinHash = j['pin'] ?? '';
    dark = j['dark'] ?? false; sound = j['sound'] ?? true; vibrate = j['vibrate'] ?? true;
  }

  Future<void> save() async {
    await _sp?.setString('data', jsonEncode({
      'notes': notes.map((e) => e.toJson()).toList(),
      'dailies': dailies.map((e) => e.toJson()).toList(),
      'tables': tables.map((e) => e.toJson()).toList(),
      'cdEnd': cdEnd, 'cdTotal': cdTotal,
      'lang': lang, 'cal': cal, 'pin': pinHash, 'dark': dark, 'sound': sound, 'vibrate': vibrate,
    }));
    notifyListeners();
  }

  // ---- PIN (10 digits) + encryption of locked notes
  List<int> _mac(List<int> key, List<int> data) => Hmac(sha256, key).convert(data).bytes;
  List<int> _stretch(String pin, String salt) {
    final h = Hmac(sha256, utf8.encode(pin));
    var x = h.convert(utf8.encode(salt)).bytes;
    for (var i = 0; i < 20000; i++) { x = h.convert(x).bytes; }
    return x;
  }
  List<int> _random(int n) { final r = Random.secure(); return List.generate(n, (_) => r.nextInt(256)); }
  List<int> _xor(List<int> iv, List<int> data) {
    final k = _mac(_key!, utf8.encode('enc'));
    final out = <int>[];
    for (var c = 0; out.length < data.length; c++) {
      final block = _mac(k, [...iv, ...utf8.encode('$c')]);
      for (var i = 0; i < block.length && out.length < data.length; i++) { out.add(data[out.length] ^ block[i]); }
    }
    return out;
  }
  String seal(String plain) {
    final iv = _random(16), body = [...iv, ..._xor(iv, utf8.encode(plain))];
    return base64Encode([...body, ..._mac(_mac(_key!, utf8.encode('mac')), body)]);
  }
  String? unseal(String s) {
    final all = base64Decode(s), body = all.sublist(0, all.length - 32);
    if (base64Encode(_mac(_mac(_key!, utf8.encode('mac')), body)) != base64Encode(all.sublist(body.length))) return null;
    return utf8.decode(_xor(body.sublist(0, 16), body.sublist(16)));
  }

  Future<void> setPin(String p) {
    final salt = base64Encode(_random(16));
    _key = _stretch(p, salt);
    pinHash = 'v2:$salt:${base64Encode(_mac(_key!, utf8.encode('verify')))}';
    return save();
  }

  Future<bool> unlock(String p) async {
    if (pinHash.startsWith('v2:')) {
      final part = pinHash.split(':');
      final k = _stretch(p, part[1]);
      if (base64Encode(_mac(k, utf8.encode('verify'))) != part[2]) return false;
      _key = k;
    } else {
      if (sha256.convert(utf8.encode('sn::$p')).toString() != pinHash) return false;
      await setPin(p); // upgrade the old PIN format
    }
    for (final n in notes.where((n) => n.locked && n.enc.isNotEmpty)) {
      final plain = unseal(n.enc);
      if (plain == null) continue;
      final j = jsonDecode(plain);
      n.body = j['b'];
      n.items = [for (final e in j['i'] as List) CheckItem.fromJson(e)];
      n.draw = j['d'] == null ? null : Drawing.fromJson(j['d']);
    }
    await save(); // also encrypts locked notes saved by the old version
    return true;
  }

  // ---- notes
  Note? noteById(String? id) {
    if (id == null) return null;
    for (final n in notes) { if (n.id == id) return n; }
    return null;
  }
  /// Text shown in notifications; never the content of a locked note.
  String noteText(Note n) => n.locked ? '🔒' : n.trashed ? '' : n.checklist ? n.items.map((e) => e.text).join(', ') : n.body;

  Future<void> upsertNote(Note n) {
    if (!notes.contains(n) && !notes.any((x) => x.id == n.id)) notes.add(n);
    syncNote(n);
    for (final d in dailies.where((d) => d.noteId == n.id)) { syncDaily(d); } // alarm shows the note text
    return save();
  }
  void syncNote(Note n) {
    Notif.cancel(n.nid);
    if (n.remind != null && !n.trashed && !n.archived) {
      Notif.scheduleAt(n.nid, n.title.isEmpty ? 'Reminder' : n.title,
          noteText(n), n.remind!, n.repeat, n.sound);
    }
  }
  Future<void> trashNote(Note n) { n.trashed = true; n.pinned = false; Notif.cancel(n.nid); return save(); }
  Future<void> restoreNote(Note n) { n.trashed = false; syncNote(n); return save(); }
  Future<void> purgeNote(Note n) { notes.remove(n); Notif.cancel(n.nid); return save(); }
  Future<void> emptyTrash() {
    notes.removeWhere((n) => n.trashed);
    dailies.removeWhere((d) => d.trashed);
    tables.removeWhere((d) => d.trashed);
    return save();
  }
  /// moves every note to the Trash (can be restored); permanent delete happens from the Trash
  Future<void> deleteAllNotes() {
    for (final n in notes) { n.trashed = true; n.pinned = false; Notif.cancel(n.nid); }
    for (final d in dailies) { d.trashed = true; syncDaily(d); }
    for (final d in tables) { d.trashed = true; }
    return save();
  }

  // ---- dailies / alarms
  void syncDaily(Daily d) {
    for (var w = 1; w <= 7; w++) { Notif.cancel(d.nid + w); }
    if (!d.enabled || d.trashed) return;
    final n = noteById(d.noteId);
    final title = d.title.isEmpty ? (n?.title ?? '') : d.title;
    for (final w in d.days) {
      Notif.scheduleWeekly(d.nid + w, title, n == null ? '' : noteText(n), w, d.hour, d.minute, d.sound);
    }
  }
  Future<void> upsertDaily(Daily d) { if (!dailies.contains(d)) dailies.add(d); syncDaily(d); return save(); }
  Future<void> removeDaily(Daily d) {
    d.trashed = true; syncDaily(d);
    final n = noteById(d.noteId);
    if (n != null && n.smart && !liveDailies.any((x) => x.noteId == n.id)) { n.trashed = true; Notif.cancel(n.nid); }
    return save();
  }
  Future<void> restoreDaily(Daily d) {
    d.trashed = false;
    final n = noteById(d.noteId);
    if (n != null && n.trashed) { n.trashed = false; syncNote(n); }
    syncDaily(d);
    return save();
  }
  Future<void> purgeDaily(Daily d) { dailies.remove(d); return save(); }
  Future<void> trashTable(TableDoc d, [bool v = true]) { d.trashed = v; return save(); }
  Future<void> purgeTable(TableDoc d) { tables.remove(d); return save(); }

  // ---- countdown
  static const cdId = 900001;
  void startCountdown(Duration d, String title) {
    final end = DateTime.now().add(d);
    cdEnd = end.millisecondsSinceEpoch; cdTotal = d.inMilliseconds;
    Notif.scheduleAt(cdId, title, '', end, 'none', null);
    save();
  }
  void stopCountdown() { cdEnd = 0; Notif.cancel(cdId); save(); }
  Duration get cdLeft {
    final ms = cdEnd - DateTime.now().millisecondsSinceEpoch;
    return Duration(milliseconds: ms < 0 ? 0 : ms);
  }
  Future<void> toggleToday(Daily d) { final k = dayKey(DateTime.now()); d.done.contains(k) ? d.done.remove(k) : d.done.add(k); return save(); }

  void rescheduleAll() {
    for (final n in notes) { syncNote(n); }
    for (final d in dailies) { syncDaily(d); }
  }

  Future<void> resetSettings() { lang = 'fa'; cal = 'jalali'; dark = false; sound = true; vibrate = true;
    if (!notes.any((n) => n.locked)) { pinHash = ''; _key = null; } /* keep the PIN while locked notes exist */ return save(); }
}

final store = Store();

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'l10n.dart';
import 'store.dart';

// TODO: put your own version.json URL here (leave '' to disable the check)
const kUpdateUrl = '';

int _cmp(String a, String b) {
  List<int> p(String s) => s.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  final x = p(a), y = p(b);
  for (var i = 0; i < 3; i++) {
    final u = i < x.length ? x[i] : 0, v = i < y.length ? y[i] : 0;
    if (u != v) return u.compareTo(v);
  }
  return 0;
}

/// version.json: {"latest":"1.1.0","min":"1.0.5","url":"https://...","message":{"en":"...","fa":"..."}}
/// current < min  -> forced update (dialog cannot be closed)
/// current < latest -> optional update
Future<void> checkForUpdate(BuildContext context) async {
  if (kUpdateUrl.isEmpty) return;
  try {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    final res = await (await client.getUrl(Uri.parse(kUpdateUrl))).close();
    if (res.statusCode != 200) return;
    final j = jsonDecode(await res.transform(utf8.decoder).join());
    final cur = (await PackageInfo.fromPlatform()).version;
    final latest = j['latest'] as String;
    final min = (j['min'] ?? '0.0.0') as String;
    if (_cmp(cur, latest) >= 0) return;
    final force = _cmp(cur, min) < 0;
    final msgs = (j['message'] ?? {}) as Map;
    final msg = (msgs[store.lang] ?? msgs['en'] ?? 'New version available') as String;
    if (!context.mounted) return;
    await showDialog(
      context: context,
      barrierDismissible: !force,
      builder: (d) => PopScope(
        canPop: !force,
        child: AlertDialog(
          icon: const Icon(Icons.system_update, size: 36),
          title: Text('v$latest'),
          content: Text(msg),
          actions: [
            if (!force) TextButton(onPressed: () => Navigator.pop(d), child: Text(t('later'))),
            FilledButton(
              onPressed: () => launchUrl(Uri.parse(j['url']), mode: LaunchMode.externalApplication),
              child: Text(t('update')),
            ),
          ],
        ),
      ),
    );
  } catch (_) {}
}

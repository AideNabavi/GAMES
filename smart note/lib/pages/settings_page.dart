import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n.dart';
import '../notif.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

const kAppName = 'Smart Notes';
const kVersion = '1.0.0';
const kSupportUrl = 'https://aidenabavi.github.io/support_dev/';
// Put each hosted page link here. While empty, the text inside the app is shown.
const kPrivacyUrl = '';
const kTermsUrl = '';

Future<void> _open(String url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

class _Group extends StatelessWidget {
  final String? label; final List<Widget> children;
  const _Group(this.children, {this.label});
  @override
  Widget build(BuildContext c) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (label != null) Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 8), child: Text(label!, style: const TextStyle(color: P.inkSoft, fontWeight: FontWeight.w700))),
          PaperCard(padding: EdgeInsets.zero, child: Column(children: [
            for (var i = 0; i < children.length; i++) ...[children[i], if (i < children.length - 1) const Divider(height: 1, indent: 16, endIndent: 16)],
          ])),
        ]),
      );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void legal(BuildContext c, String titleKey, String textKey) => showDialog(
        context: c,
        builder: (d) => AlertDialog(
          icon: const Icon(Icons.gavel_rounded),
          title: Text(t(titleKey)),
          content: SingleChildScrollView(child: Text(t(textKey), style: const TextStyle(height: 1.6))),
          actions: [TextButton(onPressed: () => Navigator.pop(d), child: Text(t('ok')))],
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (c, _) => Narrow(ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 40), children: [
          PageTitle(t('settings')),
          PaperCard(
            tape: P.terracotta,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(color: P.terracotta, borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.edit_note_rounded, color: Colors.white, size: 34),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(kAppName, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, fontFamily: serifFor())),
                Text('v${lz(kVersion)}', style: const TextStyle(color: P.inkSoft)),
              ])),
              IconButton(icon: const Icon(Icons.ios_share_rounded), onPressed: () => Share.share(kAppName)),
            ]),
              const SizedBox(height: 10),
              Text(t('aboutText'), style: const TextStyle(height: 1.6)),
            ]),
          ),
          const SizedBox(height: 18),
          _Group([
            SwitchListTile(secondary: const IconBadge(Icons.dark_mode_rounded, P.inkSoft), title: Text(t('theme')), value: store.dark, onChanged: (v) { store.dark = v; store.save(); }),
            SwitchListTile(secondary: const IconBadge(Icons.volume_up_rounded, P.sky), title: Text(t('sound')), value: store.sound, onChanged: (v) { store.sound = v; store.save(); store.rescheduleAll(); }),
            SwitchListTile(secondary: const IconBadge(Icons.vibration_rounded, P.mustard), title: Text(t('vibrate')), value: store.vibrate, onChanged: (v) { store.vibrate = v; store.save(); store.rescheduleAll(); }),
          ]),
          _Group([
            ListTile(
              leading: const IconBadge(Icons.translate_rounded, P.sage), title: Text(t('language')),
              trailing: DropdownButton<String>(
                value: store.lang, underline: const SizedBox(),
                items: [for (var i = 0; i < kLangs.length; i++) DropdownMenuItem(value: kLangs[i], child: Text(kLangNames[i]))],
                onChanged: (v) { store.lang = v ?? 'en'; store.save(); },
              ),
            ),
            ListTile(
              leading: const IconBadge(Icons.calendar_month_rounded, P.terracotta), title: Text(t('calendar')),
              trailing: DropdownButton<String>(
                value: store.cal, underline: const SizedBox(),
                items: [
                  for (final k in const ['gregorian', 'jalali', 'hijri']) DropdownMenuItem(value: k, child: Text(t(k))), // names follow the app language
                ],
                onChanged: (v) { store.cal = v ?? 'gregorian'; store.save(); },
              ),
            ),
          ]),
          _Group([
            ListTile(leading: const IconBadge(Icons.notifications_active_rounded, P.terracotta), title: Text(t('notifPerm')), onTap: Notif.askPermissions),
            ListTile(leading: const IconBadge(Icons.battery_saver_rounded, P.sage), title: Text(t('bgRun')), subtitle: Text(t('bgRunHint')), onTap: Notif.askBackgroundPermission),
          ]),
          _Group(label: t('support'), [
            ListTile(leading: const IconBadge(Icons.favorite_rounded, Colors.red), title: const Text('Support us'),
                trailing: const Icon(Icons.open_in_new_rounded, size: 20), onTap: () => _open(kSupportUrl)),
          ]),
          _Group(label: t('legal'), [
            ListTile(leading: const IconBadge(Icons.privacy_tip_rounded, P.sky), title: Text(t('privacy')), trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => kPrivacyUrl.isEmpty ? legal(c, 'privacy', 'privacyText') : _open(kPrivacyUrl)),
            ListTile(leading: const IconBadge(Icons.description_rounded, P.sage), title: Text(t('terms')), trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => kTermsUrl.isEmpty ? legal(c, 'terms', 'termsText') : _open(kTermsUrl)),
          ]),
          _Group([
            ListTile(leading: const IconBadge(Icons.restore_rounded, P.mustard), title: Text(t('resetAll')),
                onTap: () async { if (await confirm(c, t('resetAll'))) store.resetSettings(); }),
            ListTile(leading: const IconBadge(Icons.delete_forever_rounded, Colors.red), title: Text(t('deleteAll')),
                onTap: () async { if (await confirm(c, t('delAllAsk'))) store.deleteAllNotes(); }),
          ]),
        ])),
      );
}


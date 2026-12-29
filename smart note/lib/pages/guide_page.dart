import 'package:flutter/material.dart';
import '../l10n.dart';
import '../theme.dart';
import '../widgets.dart';

class GuidePage extends StatelessWidget {
  const GuidePage({super.key});
  @override
  Widget build(BuildContext context) => Narrow(ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 40), children: [
        PageTitle(t('guide')),
        for (final part in t('guideFull').split('\n\n'))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PaperCard(tape: P.sky, child: SizedBox(width: double.infinity, child: Text(part, style: const TextStyle(height: 1.7)))),
          ),
      ]));
}

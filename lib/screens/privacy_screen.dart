import 'package:flutter/material.dart';

import '../data/privacy_policy.dart' as policy;
import '../l10n/app_localizations.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Polityka prywatności. Treść w `lib/data/privacy_policy.dart`.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: brandAppBar(context, l.privacyPolicy, color: RollColors.sky),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (policy.isDraft)
            Card(
              color: tint(context, RollColors.yellow, light: 0.6),
              shape: outlinedCard(RollColors.yellow),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const Icon(Icons.edit_note),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l.privacyDraft, style: text.titleSmall)),
                  ],
                ),
              ),
            ),
          for (final (title, body) in policy.sections) ...[
            const SizedBox(height: 16),
            Text(title.of(locale), style: text.titleMedium),
            const SizedBox(height: 4),
            Text(body.of(locale), style: text.bodyMedium),
          ],
          const SizedBox(height: 16),
          Text(l.privacyUpdated(policy.updatedOn), style: text.bodySmall),
        ],
      ),
    );
  }
}

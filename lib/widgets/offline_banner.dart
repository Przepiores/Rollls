import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../state.dart';
import '../theme.dart';

/// Pasek „Brak połączenia z serwerem” z przyciskiem ponownej próby.
/// Widoczny tylko, gdy Firebase nie wstał przy starcie aplikacji.
class OfflineBanner extends ConsumerStatefulWidget {
  const OfflineBanner({super.key});

  @override
  ConsumerState<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends ConsumerState<OfflineBanner> {
  var _busy = false;

  Future<void> _retry() async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final ok = await ref.read(backendProvider.notifier).retry();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(l.offlineStillDown)));
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(backendProvider).isOffline) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Material(
      color: tint(context, RollColors.yellow, light: 0.5),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
        child: Row(
          children: [
            const Icon(Icons.cloud_off_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.offlineTitle, style: text.titleSmall),
                  Text(l.offlineBody, style: text.bodySmall),
                ],
              ),
            ),
            TextButton(onPressed: _busy ? null : _retry, child: Text(l.offlineRetry)),
          ],
        ),
      ),
    );
  }
}

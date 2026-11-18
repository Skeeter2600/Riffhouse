import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/offline_provider.dart';

/// Small amber "Offline" pill; renders nothing while the server is reachable.
class OfflineBadge extends ConsumerWidget {
  const OfflineBadge({super.key});

  static const _amber = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(offlineStatusProvider.select((s) => s.offline));
    if (!offline) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _amber.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _amber.withValues(alpha: 0.6)),
      ),
      child: const Text(
        '● Offline',
        style: TextStyle(
            color: _amber, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}

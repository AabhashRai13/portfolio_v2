import 'package:flutter/material.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_colors.dart';
import 'package:my_portfolio/features/marriage/presentation/marriage_rules.dart';

Future<void> showMarriageRules(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => const _RulesDialog(),
);

class _RulesDialog extends StatelessWidget {
  const _RulesDialog();

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: MarriageColors.feltDeep,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'How this table plays',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: MarriageColors.gold,
            ),
          ),
          for (final rule in marriageRules) ...[
            const SizedBox(height: 16),
            Text(
              rule.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: MarriageColors.onFelt,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              rule.body,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: MarriageColors.onFeltMuted,
              ),
            ),
          ],
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: MarriageColors.gold,
                minimumSize: const Size(64, 48),
              ),
              child: const Text('Close'),
            ),
          ),
        ],
      ),
    ),
  );
}

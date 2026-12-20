import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class GamePageHeader extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final Color? eyebrowColor;
  final VoidCallback? onBack;
  final Widget? trailing;

  const GamePageHeader({
    super.key,
    required this.title,
    this.eyebrow,
    this.eyebrowColor,
    this.onBack,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.gutterLg,
        AppSpacing.gutterMd,
        AppSpacing.gutterLg,
        AppSpacing.gutterSm,
      ),
      child: Row(
        children: [
          if (onBack != null) ...[
            OutlinedButton(
              onPressed: onBack,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(44, 44),
                padding: EdgeInsets.zero,
              ),
              child: const Icon(Icons.arrow_back),
            ),
            const SizedBox(width: AppSpacing.gutterMd),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (eyebrow != null)
                  Text(
                    eyebrow!,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: eyebrowColor ?? AppColors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                Text(
                  title,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

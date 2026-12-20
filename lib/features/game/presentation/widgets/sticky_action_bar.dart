import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

class StickyActionBar extends StatelessWidget {
  final Widget primaryButton;
  final Widget? secondaryButton;

  const StickyActionBar({
    super.key,
    required this.primaryButton,
    this.secondaryButton,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.gutterLg),
      decoration: const BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        border: Border(top: BorderSide(color: AppColors.outlineVariant)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          primaryButton,
          if (secondaryButton != null) ...[
            const SizedBox(height: AppSpacing.gutterSm),
            secondaryButton!,
          ],
        ],
      ),
    );
  }
}

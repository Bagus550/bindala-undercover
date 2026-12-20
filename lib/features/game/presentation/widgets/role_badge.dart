import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/role_type.dart';

class RoleBadge extends StatelessWidget {
  final RoleType role;
  final bool solid;

  const RoleBadge({super.key, required this.role, this.solid = true});

  @override
  Widget build(BuildContext context) {
    final (label, accent) = switch (role) {
      RoleType.civilian => ('Civilian', AppColors.primary),
      RoleType.undercover => ('Undercover', AppColors.error),
      RoleType.mrWhite => ('Mr. White', AppColors.tertiary),
    };

    final bg = solid ? accent : accent.withValues(alpha: 0.12);
    final fg = solid ? Colors.white : accent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: fg, fontWeight: FontWeight.w700),
      ),
    );
  }
}

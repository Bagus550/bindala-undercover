import 'package:bindala_undercover/core/services/app_update_service.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/role_type.dart';
import '../widgets/game_page_header.dart';
import '../widgets/role_badge.dart';
import '../widgets/sticky_action_bar.dart';

class HowToPlayPage extends StatelessWidget {
  const HowToPlayPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            GamePageHeader(
              onBack: () => Navigator.of(context).pop(),
              eyebrow: 'Aturan Permainan',
              title: 'Cara Bermain',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.gutterLg),
                children: [
                  Text(
                    'Mengenal 3 Role',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.gutterLg),
                      child: Column(
                        children: const [
                          _RoleGuideItem(
                            role: RoleType.civilian,
                            title: 'Civilian',
                            titleColor: AppColors.primary,
                            description: 'Semua Civilian mendapat kata rahasia yang sama. Temukan dan eliminasi seluruh Undercover serta Mr. White.',
                          ),
                          Divider(height: AppSpacing.gutterXl),
                          _RoleGuideItem(
                            role: RoleType.undercover,
                            title: 'Undercover',
                            titleColor: AppColors.error,
                            description: 'Mendapat kata berbeda tetapi masih mirip. Berpura-puralah menjadi Civilian dan bertahan hingga akhir.',
                          ),
                          Divider(height: AppSpacing.gutterXl),
                          _RoleGuideItem(
                            role: RoleType.mrWhite,
                            title: 'Mr. White',
                            titleColor: AppColors.tertiary,
                            description: 'Tidak mendapat kata apa pun. Simak petunjuk pemain lain dan tebak kata Civilian jika kamu tereliminasi.',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gutterXl),
                  Text(
                    'Alur Satu Ronde',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  const _StepGuideCard(
                    step: '01',
                    title: 'Lihat Kata Secara Pribadi',
                    description: 'Oper satu HP bergantian agar tidak ada pemain lain yang mengintip katamu.',
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  const _StepGuideCard(
                    step: '02',
                    title: 'Beri Satu Petunjuk Verbal',
                    description: 'Tiap pemain menyebut satu kata atau frasa singkat sesuai gilirannya.',
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  const _StepGuideCard(
                    step: '03',
                    title: 'Diskusi & Voting',
                    description: 'Pilih satu pemain yang paling mencurigakan untuk dieliminasi dari ronde.',
                  ),
                  const SizedBox(height: AppSpacing.gutterXl),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.system_update_alt_outlined),
                      title: const Text('Pembaruan Aplikasi'),
                      subtitle: const Text('Cek rilis terbaru di GitHub'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => AppUpdateConfig.checkManual(context),
                    ),
                  ),
                ],
              ),
            ),
            StickyActionBar(
              primaryButton: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Kembali ke Lobby'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleGuideItem extends StatelessWidget {
  final RoleType role;
  final String title;
  final Color titleColor;
  final String description;

  const _RoleGuideItem({
    required this.role,
    required this.title,
    required this.titleColor,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                color: titleColor,
                fontWeight: FontWeight.w800,
              ),
            ),
            RoleBadge(role: role, solid: false),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          description,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _StepGuideCard extends StatelessWidget {
  final String step;
  final String title;
  final String description;

  const _StepGuideCard({
    required this.step,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.baseRadius),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.gutterLg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              step,
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: AppSpacing.gutterMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:bindala_undercover/core/services/app_update_service.dart';
import 'package:bindala_undercover/core/services/sfx_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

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
              onBack: () {
                SfxService.instance.play(SfxCue.subtleTick);
                Navigator.of(context).pop();
              },
              eyebrow: 'Panduan Pemula',
              title: 'Cara Bermain',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.gutterLg),
                children: [
                  // 1. Gambaran Singkat
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.gutterLg),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: AppRadii.mdRadius,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.lightbulb_outline,
                          color: AppColors.primary,
                          size: 24,
                        ),
                        const SizedBox(width: AppSpacing.gutterMd),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Inti Permainan',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Semua pemain diberi satu kata rahasia — tapi ada penyusup yang dapat kata sedikit berbeda, bahkan ada yang tidak dapat kata sama sekali! Tugasmu adalah berdiskusi dan mencari siapa yang berbeda lewat petunjuk lisan.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.onSurface,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.gutterXl),

                  // 2. Mengenal 3 Role
                  Text(
                    'Mengenal 3 Role',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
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
                            description:
                                'Kelompok mayoritas. Semua Civilian dapat kata rahasia yang sama persis. Cari dan keluarkan semua Undercover serta Mr. White.',
                            winCondition:
                                'Menang jika semua Undercover & Mr. White tereliminasi.',
                          ),
                          Divider(height: AppSpacing.gutterXl),
                          _RoleGuideItem(
                            role: RoleType.undercover,
                            title: 'Undercover',
                            titleColor: AppColors.error,
                            description:
                                'Penyusup yang dapat kata berbeda, tapi masih mirip dengan kata Civilian. Berpura-puralah menjadi Civilian agar tidak ketahuan!',
                            winCondition:
                                'Menang jika jumlah Undercover menyamai atau melebihi Civilian.',
                          ),
                          Divider(height: AppSpacing.gutterXl),
                          _RoleGuideItem(
                            role: RoleType.mrWhite,
                            title: 'Mr. White',
                            titleColor: AppColors.tertiary,
                            description:
                                'Tidak mendapat kata apa pun! Dengarkan petunjuk pemain lain dengan saksama supaya bisa ikut menebak dan tidak mencurigakan.',
                            winCondition:
                                'Menang jika berhasil menebak kata Civilian saat tereliminasi.',
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.gutterXl),

                  // 3. Contoh Simulasi Biar Langsung Paham
                  Text(
                    'Contoh Simulasi Singkat',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.gutterLg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Misalnya dalam 1 ronde (4 pemain):',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.gutterSm),
                          const _ExampleWordRow(
                            label: 'Civilian',
                            word: 'Kopi',
                            clue: '"Pahit & diminum pagi"',
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 8),
                          const _ExampleWordRow(
                            label: 'Undercover',
                            word: 'Teh',
                            clue: '"Enak diminum hangat"',
                            color: AppColors.error,
                          ),
                          const SizedBox(height: 8),
                          const _ExampleWordRow(
                            label: 'Mr. White',
                            word: 'Tanpa Kata',
                            clue: '"Biasanya ada di kafe"',
                            color: AppColors.tertiary,
                          ),
                          const Divider(height: AppSpacing.gutterLg),
                          Text(
                            'Dari petunjuk itu, semua pemain berdiskusi siapa yang paling mencurigakan lalu memilih lewat voting.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: AppColors.onSurfaceVariant,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.gutterXl),

                  // 4. Alur Permainan
                  Text(
                    'Langkah Bermain (1 Ronde)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  const _StepGuideCard(
                    step: '01',
                    title: 'Atur Jumlah Pemain & Role',
                    description:
                        'Di Lobby, tentukan jumlah pemain (3–12), jumlah Undercover, Mr. White, timer diskusi, dan paket kata.',
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  const _StepGuideCard(
                    step: '02',
                    title: 'Isi Nama Secara Bergantian',
                    description:
                        'Oper HP agar tiap pemain mengisi namanya sendiri dan mendapatkan avatar unik secara otomatis.',
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  const _StepGuideCard(
                    step: '03',
                    title: 'Lihat Kata Secara Pribadi',
                    description:
                        'Ketuk kartu untuk melihat kata rahasiamu, lalu tutup kembali sebelum mengoper HP ke pemain berikutnya.',
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  const _StepGuideCard(
                    step: '04',
                    title: 'Beri 1 Petunjuk Lisan',
                    description:
                        'Setiap pemain menyebutkan satu kata atau frasa singkat yang berkaitan dengan katamu — jangan sebut kata aslinya!',
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  const _StepGuideCard(
                    step: '05',
                    title: 'Diskusi & Voting Eliminasi',
                    description:
                        'Setelah minimal 1 putaran (atau saat waktu habis), pilih satu pemain paling mencurigakan untuk dieliminasi.',
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  const _StepGuideCard(
                    step: '06',
                    title: 'Cek Hasil & Lanjut Ronde',
                    description:
                        'Jika Mr. White tereliminasi, ia diberi 1 kesempatan menebak kata Civilian. Jika belum ada pemenang, lanjut ke ronde berikutnya.',
                  ),

                  const SizedBox(height: AppSpacing.gutterXl),

                  // 5. Aturan Penting
                  Text(
                    'Aturan Penting',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.gutterLg),
                      child: Column(
                        children: const [
                          _RuleBullet(
                            text: 'Dilarang mengintip layar atau kata rahasia pemain lain.',
                          ),
                          SizedBox(height: 8),
                          _RuleBullet(
                            text: 'Cukup 1 petunjuk per giliran dan harus nyambung dengan katamu.',
                          ),
                          SizedBox(height: 8),
                          _RuleBullet(
                            text: 'Boleh berbohong atau mengecoh sesuai strategi peranmu.',
                          ),
                          SizedBox(height: 8),
                          _RuleBullet(
                            text: 'Jika hasil voting seri, tidak ada yang dieliminasi dan ronde dilanjutkan.',
                          ),
                          SizedBox(height: 8),
                          _RuleBullet(
                            text: 'Jika timer diskusi aktif dan waktu habis (00:00), permainan langsung masuk ke voting.',
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.gutterXl),

                  // Masukan ke Pengembang
                  Text(
                    'Masukan ke Pengembang',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gutterSm),
                  const _FeedbackFormCard(),

                  const SizedBox(height: AppSpacing.gutterXl),

                  // Pembaruan Aplikasi
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.system_update_alt_outlined),
                      title: const Text('Pembaruan Aplikasi'),
                      subtitle: const Text('Cek rilis terbaru di GitHub'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        SfxService.instance.play(SfxCue.subtleTick);
                        AppUpdateConfig.checkManual(context);
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.gutterMd),
                ],
              ),
            ),
            StickyActionBar(
              primaryButton: FilledButton(
                onPressed: () {
                  SfxService.instance.play(SfxCue.subtleTick);
                  Navigator.of(context).pop();
                },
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
  final String winCondition;

  const _RoleGuideItem({
    required this.role,
    required this.title,
    required this.titleColor,
    required this.description,
    required this.winCondition,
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
            height: 1.35,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.emoji_events_outlined, size: 16, color: titleColor),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                winCondition,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: titleColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ExampleWordRow extends StatelessWidget {
  final String label;
  final String word;
  final String clue;
  final Color color;

  const _ExampleWordRow({
    required this.label,
    required this.word,
    required this.clue,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(top: 6),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.onSurface,
              ),
              children: [
                TextSpan(
                  text: '$label ($word): ',
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
                TextSpan(
                  text: clue,
                  style: const TextStyle(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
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
                      height: 1.35,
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

class _RuleBullet extends StatelessWidget {
  final String text;

  const _RuleBullet({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.check_circle_outline,
          size: 18,
          color: AppColors.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _FeedbackFormCard extends StatefulWidget {
  const _FeedbackFormCard();

  @override
  State<_FeedbackFormCard> createState() => _FeedbackFormCardState();
}

class _FeedbackFormCardState extends State<_FeedbackFormCard> {
  static const String _developerEmail = 'baguscomp7@gmail.com';
  static const List<String> _topics = [
    'Saran Fitur',
    'Laporan Bug',
    'Paket Kata',
    'Lainnya',
  ];

  final TextEditingController _messageController = TextEditingController();
  String _selectedTopic = _topics.first;
  String? _errorText;
  bool _sending = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submitFeedback() async {
    SfxService.instance.play(SfxCue.subtleTick);
    final message = _messageController.text.trim();
    if (message.isEmpty) {
      setState(() {
        _errorText = 'Tulis pesan masukan terlebih dahulu.';
      });
      return;
    }

    setState(() {
      _errorText = null;
      _sending = true;
    });

    final subject = Uri.encodeComponent('[Undercover] $_selectedTopic');
    final body = Uri.encodeComponent(message);
    final uri = Uri.parse(
      'mailto:$_developerEmail?subject=$subject&body=$body',
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!launched) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tidak dapat membuka aplikasi email. Kirim ke $_developerEmail',
            ),
          ),
        );
      } else {
        _messageController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Membuka aplikasi email untuk mengirim masukan...'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Gagal membuka email. Kamu bisa kirim langsung ke $_developerEmail',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.gutterLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Punya ide fitur, nemu bug, atau mau usul paket kata baru? Kirim langsung ke $_developerEmail.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.gutterMd),
            Wrap(
              spacing: AppSpacing.gutterSm,
              runSpacing: AppSpacing.gutterXs,
              children: _topics.map((topic) {
                final selected = _selectedTopic == topic;
                return ChoiceChip(
                  label: Text(topic),
                  selected: selected,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceContainerLow,
                  labelStyle: TextStyle(
                    color: selected ? AppColors.onPrimary : AppColors.onSurface,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  side: BorderSide(
                    color: selected
                        ? AppColors.primary
                        : AppColors.outlineVariant,
                  ),
                  onSelected: (_) {
                    SfxService.instance.play(SfxCue.subtleTick);
                    setState(() => _selectedTopic = topic);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.gutterMd),
            TextField(
              controller: _messageController,
              maxLines: 4,
              minLines: 3,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
              decoration: InputDecoration(
                hintText: 'Tulis masukan, saran, atau kendala yang kamu temui...',
                errorText: _errorText,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: AppSpacing.gutterMd),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _sending ? null : _submitFeedback,
                icon: const Icon(Icons.send_outlined, size: 18),
                label: const Text('Kirim via Email'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

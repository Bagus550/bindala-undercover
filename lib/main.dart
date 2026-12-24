import 'package:bindala_undercover/features/game/domain/entities/role_type.dart';
import 'package:bindala_undercover/features/game/presentation/pages/Elimination_Reveal_Page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'core/services/sfx_service.dart';
import 'core/theme/app_theme.dart';
import 'features/game/data/datasources/local_word_datasource.dart';
import 'features/game/data/repositories/word_repository_impl.dart';
import 'features/game/domain/entities/round_phase.dart';
import 'features/game/domain/entities/vote_result.dart';
import 'features/game/domain/rules/classic_mode_rule.dart';
import 'features/game/domain/usecases/start_game_usecase.dart';
import 'features/game/presentation/bloc/game_cubit.dart';
import 'features/game/presentation/bloc/game_state.dart';
import 'features/game/presentation/pages/discussion_page.dart';
import 'features/game/presentation/pages/lobby_page.dart';
import 'features/game/presentation/pages/mr_white_guess_page.dart';
import 'features/game/presentation/pages/player_setup_page.dart';
import 'features/game/presentation/pages/reveal_page.dart';
import 'features/game/presentation/pages/round_report_page.dart';
import 'features/game/presentation/pages/voting_page.dart';
import 'features/game/presentation/widgets/confirm_dialog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SfxService.instance.init();

  final wordRepository = WordRepositoryImpl(AssetWordDataSource());
  final startGameUseCase = StartGameUseCase(wordRepository);

  runApp(
    BlocProvider(
      create: (_) => GameCubit(
        startGameUseCase: startGameUseCase,
        wordRepository: wordRepository,
        rule: ClassicModeRule(),
        assetPath: 'assets/words/classic_id.json',
      ),
      child: const UndercoverApp(),
    ),
  );
}

class UndercoverApp extends StatelessWidget {
  const UndercoverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Undercover',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const GameFlowHost(),
    );
  }
}

class GameFlowHost extends StatefulWidget {
  const GameFlowHost({super.key});

  @override
  State<GameFlowHost> createState() => _GameFlowHostState();
}

class _GameFlowHostState extends State<GameFlowHost>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final cubit = context.read<GameCubit>();
      if (cubit.state.isOnline) {
        cubit.requestOnlineSync();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<GameCubit, GameState>(
          listenWhen: (prev, curr) =>
              prev.lobbyRedirectReason != curr.lobbyRedirectReason &&
              curr.lobbyRedirectReason != null,
          listener: (context, state) {
            final reason = state.lobbyRedirectReason!;
            context.read<GameCubit>().clearLobbyRedirectReason();
            showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (ctx) => AlertDialog(
                title: const Text('Kembali ke Room Tunggu'),
                content: Text(reason),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Mengerti'),
                  ),
                ],
              ),
            );
          },
        ),
        BlocListener<GameCubit, GameState>(
          listenWhen: (prev, curr) =>
              prev.roleReassignmentNotice != curr.roleReassignmentNotice &&
              curr.roleReassignmentNotice != null,
          listener: (context, state) {
            final notice = state.roleReassignmentNotice!;
            context.read<GameCubit>().clearRoleReassignmentNotice();
            final roleLabel = switch (notice.role) {
              RoleType.undercover => 'Undercover',
              RoleType.mrWhite => 'Mr. White',
              RoleType.civilian => 'Civilian',
            };
            final wordText = notice.role == RoleType.mrWhite
                ? 'Tanpa Kata Rahasia'
                : (notice.secretWord ?? '-');
            final detailText = notice.role == RoleType.mrWhite
                ? 'Dengarkan petunjuk pemain lain untuk menebak kata Civilian.'
                : 'Sesuaikan petunjukmu dengan kata barumu agar tidak ketahuan!';
            showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (ctx) => AlertDialog(
                title: const Text('Peran Kamu Berubah!'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Karena ${notice.replacedName} keluar, komposisi pemain disesuaikan dan peranmu sekarang adalah $roleLabel.',
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Theme.of(ctx).colorScheme.outlineVariant,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kata Rahasia Baru:',
                            style: Theme.of(ctx).textTheme.labelSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            wordText,
                            style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(detailText),
                  ],
                ),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Mengerti'),
                  ),
                ],
              ),
            );
          },
        ),
        BlocListener<GameCubit, GameState>(
          listenWhen: (prev, curr) =>
              prev.errorMessage != curr.errorMessage &&
              curr.errorMessage != null,
          listener: (context, state) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
          },
        ),
        BlocListener<GameCubit, GameState>(
          listenWhen: (prev, curr) =>
              prev.phase == RoundPhase.voting &&
              curr.phase == RoundPhase.discussion &&
              curr.lastVoteResult?.outcome == VoteOutcomeType.tieSkip,
          listener: (context, state) {
            final tiedIds = state.lastVoteResult?.tiedPlayerIds ?? const [];
            final tiedNames = tiedIds
                .map(
                  (id) => state.players
                      .where((p) => p.id == id)
                      .map((p) => p.name)
                      .firstOrNull,
                )
                .whereType<String>()
                .toList();
            final message = tiedNames.isNotEmpty
                ? 'Voting seri antara ${tiedNames.join(" & ")}! Lanjut diskusi.'
                : 'Voting seri! Tidak ada pemain yang tereliminasi.';
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(message)));
          },
        ),
        BlocListener<GameCubit, GameState>(
          listenWhen: (prev, curr) =>
              (prev.phase != curr.phase &&
                  curr.phase == RoundPhase.eliminationReveal) ||
              (prev.phase == RoundPhase.reveal &&
                  curr.phase == RoundPhase.reveal &&
                  prev.revealIndex != curr.revealIndex) ||
              prev.lastEliminatedPlayer?.id != curr.lastEliminatedPlayer?.id,
          listener: (context, state) {
            final sfx = SfxService.instance;

            final eliminated = state.lastEliminatedPlayer;
            if (state.phase == RoundPhase.eliminationReveal &&
                eliminated != null &&
                eliminated.role == RoleType.civilian) {
              sfx.play(SfxCue.wrongElimination);
              return;
            }

            if (state.phase == RoundPhase.eliminationReveal &&
                eliminated != null &&
                eliminated.role == RoleType.undercover) {
              sfx.play(SfxCue.undercoverEliminated);
              return;
            }

            if (state.phase == RoundPhase.eliminationReveal &&
                eliminated != null &&
                eliminated.role == RoleType.mrWhite) {
              sfx.play(SfxCue.mrWhiteEliminated);
              return;
            }

            if (state.phase == RoundPhase.reveal && state.revealIndex > 0) {
              sfx.play(SfxCue.cardFlip);
            }
          },
        ),
      ],
      child: BlocBuilder<GameCubit, GameState>(
        builder: (context, state) {
          if (state.isLoading && state.players.isEmpty) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          return PopScope(
            canPop: !state.isOnline && state.phase == RoundPhase.lobby,
            onPopInvokedWithResult: (didPop, _) async {
              if (didPop) return;
              final cubit = context.read<GameCubit>();
              if (state.isOnline) {
                final confirmed = await showLeaveRoomConfirmDialog(
                  context,
                  isInGame: state.phase != RoundPhase.lobby,
                );
                if (confirmed && context.mounted) {
                  cubit.leaveOnlineRoom();
                }
                return;
              }
              if (state.phase != RoundPhase.lobby) {
                final confirmed = await showReturnToLobbyConfirmDialog(context);
                if (confirmed && context.mounted) {
                  cubit.returnToLobby();
                }
              }
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              switchInCurve: Curves.easeOutCubic,
              child: KeyedSubtree(
                key: ValueKey(state.phase),
                child: switch (state.phase) {
                  RoundPhase.lobby => const LobbyPage(),
                  RoundPhase.playerSetup => const PlayerSetupPage(),
                  RoundPhase.reveal => const RevealPage(),
                  RoundPhase.discussion => const DiscussionPage(),
                  RoundPhase.voting => const VotingPage(),
                  RoundPhase.eliminationReveal => const EliminationRevealPage(),
                  RoundPhase.mrWhiteGuess => const MrWhiteGuessPage(),
                  RoundPhase.gameOver => const RoundReportPage(),
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

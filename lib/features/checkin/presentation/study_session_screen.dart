import 'dart:async';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/arena/presentation/arena_providers.dart';
import 'package:final_boss/features/checkin/domain/checkin_models.dart';
import 'package:final_boss/features/checkin/presentation/checkin_providers.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/reward_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Navigation payload for opening [StudySessionScreen].
class StudySessionArgs {
  const StudySessionArgs({
    required this.blockId,
    required this.title,
    required this.durationMin,
    this.subjectName,
    this.accentColor,
  });

  final String blockId;
  final String title;
  final int durationMin;
  final String? subjectName;
  final Color? accentColor;
}

/// Full-screen study timer enforcing the server-synced 80% completion rule.
class StudySessionScreen extends ConsumerStatefulWidget {
  const StudySessionScreen({super.key, required this.args});

  final StudySessionArgs args;

  @override
  ConsumerState<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends ConsumerState<StudySessionScreen>
    with WidgetsBindingObserver {
  CheckInSession? _session;
  final Stopwatch _stopwatch = Stopwatch();
  int _seedElapsedSec = 0;
  Timer? _ticker;
  bool _isStarting = true;
  bool _isCompleting = false;
  bool _isResyncing = false;
  bool _allowPop = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(_startSession);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _session != null && mounted) {
      _resyncWithServer();
    }
  }

  void _applySessionClock(CheckInSession session) {
    final rawElapsed = session.serverNow.difference(session.startedAt).inSeconds;
    _seedElapsedSec = rawElapsed < 0 ? 0 : rawElapsed;
    _stopwatch
      ..reset()
      ..start();
  }

  Future<void> _resyncWithServer() async {
    if (_isResyncing || _isCompleting || _isStarting) return;
    _isResyncing = true;
    final repo = ref.read(checkInRepositoryProvider);
    final result = await repo.startCheckIn(widget.args.blockId);
    _isResyncing = false;
    if (!mounted) return;
    if (result case Success(:final data)) {
      _session = data;
      _applySessionClock(data);
      setState(() {});
    }
  }

  Future<void> _startSession() async {
    setState(() {
      _isStarting = true;
      _errorMessage = null;
    });

    final repo = ref.read(checkInRepositoryProvider);
    final result = await repo.startCheckIn(widget.args.blockId);
    if (!mounted) return;

    switch (result) {
      case Success(:final data):
        _session = data;
        _applySessionClock(data);
        _isStarting = false;
        _ticker?.cancel();
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted) setState(() {});
        });
        setState(() {});
      case Failure(:final message):
        setState(() {
          _isStarting = false;
          _errorMessage = message;
        });
    }
  }

  Future<void> _completeSession() async {
    setState(() {
      _isCompleting = true;
      _errorMessage = null;
    });

    final repo = ref.read(checkInRepositoryProvider);
    final result = await repo.completeCheckIn(widget.args.blockId);
    if (!mounted) return;

    switch (result) {
      case Success(:final data):
        _ticker?.cancel();
        _stopwatch.stop();
        ref.invalidate(questScoreProvider);
        ref.invalidate(studentBadgesProvider);
        ref.invalidate(myXpHistoryProvider);
        ref.invalidate(arenaLeaderboardProvider);
        await RewardPopup.show(context, data);
        if (mounted) {
          _allowPop = true;
          context.pop(true);
        }
      case Failure(:final message):
        setState(() {
          _isCompleting = false;
          _errorMessage = message;
        });
    }
  }

  int _elapsedSeconds(CheckInSession session) {
    final diff = _seedElapsedSec + _stopwatch.elapsed.inSeconds;
    return diff < 0 ? 0 : diff;
  }

  String _formatClock(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = (safe ~/ 60).toString().padLeft(2, '0');
    final secs = (safe % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _confirmLeave() async {
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.leaveSessionTitle),
        content: const Text(AppStrings.leaveSessionBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(AppStrings.stayButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(AppStrings.leaveButton),
          ),
        ],
      ),
    );
    if (shouldLeave == true && mounted) {
      setState(() => _allowPop = true);
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = widget.args.accentColor ?? p.primary;

    return PopScope(
      canPop: _allowPop || _session == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _session != null && !_isCompleting) {
          _confirmLeave();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text(AppStrings.sessionTitle)),
        body: SafeArea(
          child: ResponsiveCenter(
            maxWidth: AppBreakpoints.formMaxWidth,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: _buildBody(p, accent),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(AppPalette p, Color accent) {
    if (_isStarting) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: p.primary),
            const SizedBox(height: AppSpacing.lg),
            const Text(AppStrings.startingSession, style: AppTextStyles.caption),
          ],
        ),
      );
    }

    final session = _session;
    if (session == null) {
      return Center(
        child: GameCard(
          accentColor: p.danger,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.timer_off_rounded,
                size: 44,
                color: p.danger,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                _errorMessage ?? AppStrings.startSessionError,
                style: AppTextStyles.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.lg),
              BigButton(
                label: AppStrings.retryButton,
                onPressed: _startSession,
              ),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                onPressed: () => context.pop(false),
                child: const Text(AppStrings.backButton),
              ),
            ],
          ),
        ),
      );
    }

    final totalSec = session.durationMin * 60;
    final requiredSec = (totalSec * 0.80).ceil();
    final elapsedSec = _elapsedSeconds(session);
    final canComplete = elapsedSec >= requiredSec;
    final remainingToUnlock = requiredSec - elapsedSec;
    final progress = totalSec > 0
        ? (elapsedSec / totalSec).clamp(0.0, 1.0)
        : 0.0;

    final ringAccent = canComplete ? p.success : accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameCard(
          accentColor: ringAccent,
          hero: true,
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              if (widget.args.subjectName != null) ...[
                StatusPill(
                  label: widget.args.subjectName!,
                  color: accent,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Text(
                widget.args.title,
                style: AppTextStyles.display,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              const Text(
                AppStrings.sessionMotivation,
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              Center(
                child: SizedBox(
                  width: 210,
                  height: 210,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 14,
                          strokeCap: StrokeCap.round,
                          backgroundColor: p.surfaceHigh,
                          valueColor: AlwaysStoppedAnimation<Color>(ringAccent),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _formatClock(elapsedSec),
                            style: AppTextStyles.display.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            '/ ${session.durationMin} min',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        if (_errorMessage != null) ...[
          Text(
            _errorMessage!,
            style: AppTextStyles.caption.copyWith(color: p.danger),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (!canComplete) ...[
          Center(
            child: StatusPill(
              label:
                  'Done unlocks in ${_formatClock(remainingToUnlock)} (80% rule)',
              icon: Icons.lock_clock_rounded,
              color: accent,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        BigButton(
          label: _isCompleting
              ? AppStrings.sessionCompleting
              : AppStrings.sessionDoneButton,
          icon: Icons.check_circle_rounded,
          onPressed: (!canComplete || _isCompleting) ? null : _completeSession,
        ),
      ],
    );
  }
}

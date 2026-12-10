import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wallet/demo/demo_portfolio.dart';
import 'package:wallet/model/app_config.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/remote_config/remote_config_cubit.dart';
import 'package:wallet/review/review_service.dart';

/// Waits for the wallet to load without errors and passes that to [ReviewService]:
/// it decides whether to ask for a rating. Lives in `MaterialApp.builder`.
class ReviewPrompt extends StatefulWidget {
  const ReviewPrompt({super.key, required this.service, required this.child});

  final ReviewService service;
  final Widget child;

  /// Delay after loading: let the person see their numbers first.
  static const delay = Duration(seconds: 2);

  @override
  State<ReviewPrompt> createState() => _ReviewPromptState();
}

class _ReviewPromptState extends State<ReviewPrompt> {
  Timer? _timer;

  /// Loading finished successfully: data from the server, not demo and not the
  /// disk cache (that one has `refreshing`). Failed pools don't get in the way
  /// only if the wallet definitely has no coins there: otherwise a failure of one
  /// "foreign" pool (like `btc`) would block the prompt for almost everyone.
  static bool _isClean(PortfolioState state) =>
      state.status == PortfolioStatus.loaded &&
      !state.refreshing &&
      !isDemoWallet(state.walletId) &&
      !(state.portfolio?.failuresAffectWallet ?? true);

  static bool _isCleanLoad(PortfolioState previous, PortfolioState current) =>
      _isClean(current) &&
      (previous.status != PortfolioStatus.loaded || previous.refreshing);

  @override
  void initState() {
    super.initState();
    // The wallet may have loaded before we subscribed.
    if (_isClean(context.read<PortfolioBloc>().state)) _onLoaded();
  }

  void _onLoaded() {
    _timer?.cancel();
    _timer = Timer(ReviewPrompt.delay, () {
      if (!mounted) return;
      final remote = context.read<RemoteConfigCubit>().state;
      // Don't ask on top of «Обновите приложение» or «Технических работ».
      if (remote.status != UpdateStatus.ok &&
          remote.status != UpdateStatus.softUpdate) {
        return;
      }
      if (context.read<PortfolioBloc>().state.status !=
          PortfolioStatus.loaded) {
        return;
      }
      widget.service.onSuccessfulLoad(remote.config.review);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocListener<PortfolioBloc,
          PortfolioState>(
        listenWhen: _isCleanLoad,
        listener: (context, _) => _onLoaded(),
        child: widget.child,
      );
}

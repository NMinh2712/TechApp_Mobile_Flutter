import 'package:flutter/material.dart';

import 'package:project_prm/core/models/app_enums.dart';

/// Renders loading, error and success content for a view model state.
class AsyncStateBuilder extends StatelessWidget {
  const AsyncStateBuilder({
    super.key,
    required this.state,
    required this.builder,
    this.errorMessage,
    this.onRetry,
  });

  final ViewState state;
  final String? errorMessage;
  final WidgetBuilder builder;
  final VoidCallback? onRetry;

  @override
  /// Builds the appropriate UI for loading, error or content states.
  Widget build(BuildContext context) {
    switch (state) {
      case ViewState.loading:
        return const Center(child: CircularProgressIndicator());
      case ViewState.error:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(errorMessage ?? 'Something went wrong.'),
              const SizedBox(height: 12),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        );
      case ViewState.idle:
      case ViewState.success:
        return builder(context);
    }
  }
}

import 'package:flutter/material.dart';

/// Provides a reusable search and action bar for list screens.
class SearchFilterBar extends StatelessWidget {
  const SearchFilterBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onSubmitted,
    this.trailing,
    this.onRefresh,
  });

  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onSubmitted;
  final Widget? trailing;
  final VoidCallback? onRefresh;

  @override
  /// Builds the search bar with optional trailing controls.
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        SizedBox(
          width: 360,
          child: TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hintText,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                onPressed: () => onSubmitted(controller.text),
                icon: const Icon(Icons.arrow_forward),
              ),
            ),
            onSubmitted: onSubmitted,
          ),
        ),
        if (onRefresh != null)
          OutlinedButton.icon(
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh'),
          ),
        if (trailing case final Widget trailingWidget) trailingWidget,
      ],
    );
  }
}

import 'package:flutter/material.dart';

/// Displays a single dashboard metric with supporting context.
class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.caption,
    this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final String? caption;
  final Color? color;

  @override
  /// Builds the metric card UI.
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            CircleAvatar(
              backgroundColor: (color ?? colorScheme.primary).withValues(
                alpha: 0.16,
              ),
              child: Icon(icon, color: color ?? colorScheme.primary),
            ),
            const SizedBox(height: 18),
            Text(value, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.titleMedium),
            if (caption != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(caption!),
            ],
          ],
        ),
      ),
    );
  }
}

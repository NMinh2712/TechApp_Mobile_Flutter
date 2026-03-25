import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:project_prm/core/view_models/analytics_view_model.dart';
import 'package:project_prm/ui/widgets/async_state_builder.dart';
import 'package:project_prm/ui/widgets/empty_state.dart';

/// Displays analytics charts and top-product summaries.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  @override
  /// Loads analytics when the screen is first displayed.
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AnalyticsViewModel>().loadAnalytics();
    });
  }

  @override
  /// Builds the analytics charts and list summaries.
  Widget build(BuildContext context) {
    return Consumer<AnalyticsViewModel>(
      builder: (BuildContext context, AnalyticsViewModel viewModel, _) {
        return AsyncStateBuilder(
          state: viewModel.state,
          errorMessage: viewModel.errorMessage,
          onRetry: viewModel.loadAnalytics,
          builder: (BuildContext context) {
            final snapshot = viewModel.snapshot;
            if (snapshot == null) {
              return const EmptyState(
                title: 'No analytics yet',
                message: 'Create products and orders to populate analytics.',
              );
            }

            final List<MapEntry<String, double>> salesEntries = snapshot
                .salesByMonth
                .entries
                .toList();
            return ListView(
              children: <Widget>[
                Text(
                  'Analytics',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Sales Overview',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 260,
                          child: BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceAround,
                              borderData: FlBorderData(show: false),
                              titlesData: FlTitlesData(
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget:
                                        (double value, TitleMeta meta) {
                                          final int index = value.toInt();
                                          if (index < 0 ||
                                              index >= salesEntries.length) {
                                            return const SizedBox.shrink();
                                          }
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            child: Text(
                                              salesEntries[index].key,
                                            ),
                                          );
                                        },
                                  ),
                                ),
                              ),
                              barGroups: List<BarChartGroupData>.generate(
                                salesEntries.length,
                                (int index) {
                                  return BarChartGroupData(
                                    x: index,
                                    barRods: <BarChartRodData>[
                                      BarChartRodData(
                                        toY: salesEntries[index].value,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: <Widget>[
                    SizedBox(
                      width: 520,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Top Products',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 12),
                              ...snapshot.topProducts.entries.take(8).map((
                                entry,
                              ) {
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(entry.key),
                                  trailing: Text('${entry.value} sold'),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 520,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Stock Alerts',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 12),
                              if (snapshot.lowStockLabels.isEmpty)
                                const Text(
                                  'No products currently require a stock alert.',
                                )
                              else
                                ...snapshot.lowStockLabels.entries.map((entry) {
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(entry.key),
                                    trailing: Text('${entry.value} left'),
                                  );
                                }),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}

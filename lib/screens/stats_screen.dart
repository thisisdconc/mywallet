import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/finance_models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

enum StatsPeriod { weekly, monthly }

class StatsScreen extends StatefulWidget {
  final List<FinanceTransaction> transactions;

  const StatsScreen({super.key, required this.transactions});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  StatsPeriod _period = StatsPeriod.monthly;

  List<_ChartBucket> _buildBuckets() {
    final now = DateTime.now();
    final buckets = <_ChartBucket>[];

    if (_period == StatsPeriod.weekly) {
      // Last 7 days
      for (int i = 6; i >= 0; i--) {
        final day = DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: i));
        final next = day.add(const Duration(days: 1));
        double inc = 0;
        double exp = 0;
        for (final tx in widget.transactions) {
          if (!tx.date.isBefore(day) && tx.date.isBefore(next)) {
            if (tx.isIncome) {
              inc += tx.amount;
            } else {
              exp += tx.amount;
            }
          }
        }
        final label = DateFormat('E', 'it_IT').format(day);
        buckets.add(
          _ChartBucket(
            label: label.length >= 2
                ? label.substring(0, 2).toUpperCase()
                : label.toUpperCase(),
            income: inc,
            expense: exp,
          ),
        );
      }
    } else {
      // Last 6 months
      for (int i = 5; i >= 0; i--) {
        final m = DateTime(now.year, now.month - i, 1);
        final next = DateTime(m.year, m.month + 1, 1);
        double inc = 0;
        double exp = 0;
        for (final tx in widget.transactions) {
          if (!tx.date.isBefore(m) && tx.date.isBefore(next)) {
            if (tx.isIncome) {
              inc += tx.amount;
            } else {
              exp += tx.amount;
            }
          }
        }
        final label = DateFormat('MMM', 'it_IT').format(m);
        buckets.add(
          _ChartBucket(
            label: label[0].toUpperCase() + label.substring(1, 3),
            income: inc,
            expense: exp,
          ),
        );
      }
    }
    return buckets;
  }

  List<FinanceTransaction> _transactionsInPeriod() {
    final now = DateTime.now();
    final cutoff = _period == StatsPeriod.weekly
        ? DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6))
        : DateTime(now.year, now.month - 5, 1);
    return widget.transactions.where((t) => !t.date.isBefore(cutoff)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final buckets = _buildBuckets();
    final periodTx = _transactionsInPeriod();

    double totalIncome = 0;
    double totalExpense = 0;
    final Map<String, double> expenseByCat = {};

    for (final tx in periodTx) {
      if (tx.isIncome) {
        totalIncome += tx.amount;
      } else {
        totalExpense += tx.amount;
        expenseByCat[tx.category] =
            (expenseByCat[tx.category] ?? 0) + tx.amount;
      }
    }
    final net = totalIncome - totalExpense;

    final maxVal = buckets.fold<double>(
      10,
      (prev, b) => [prev, b.income, b.expense].reduce((a, c) => a > c ? a : c),
    );

    final sortedCats = expenseByCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
        children: [
          const Text(
            'Statistiche',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),

          // Period toggle
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _PeriodBtn(
                    label: 'Settimanale (7g)',
                    active: _period == StatsPeriod.weekly,
                    onTap: () => setState(() => _period = StatsPeriod.weekly),
                  ),
                ),
                Expanded(
                  child: _PeriodBtn(
                    label: 'Mensile (6m)',
                    active: _period == StatsPeriod.monthly,
                    onTap: () => setState(() => _period = StatsPeriod.monthly),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Summary Row: Entrate, Uscite, Utile Netto
          Row(
            children: [
              Expanded(
                child: _SummaryMiniCard(
                  label: 'Entrate',
                  value: AppFormatters.currency(totalIncome),
                  color: AppColors.income,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _SummaryMiniCard(
                  label: 'Uscite',
                  value: AppFormatters.currency(totalExpense),
                  color: AppColors.expense,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Utile Netto',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '${net >= 0 ? '+' : ''}${AppFormatters.currency(net)}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: net >= 0 ? AppColors.skyBlue : AppColors.expense,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Bar chart card
          Container(
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Entrate vs Uscite',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    _LegendDot(color: AppColors.income, label: 'Entrate'),
                    const SizedBox(width: 12),
                    _LegendDot(color: AppColors.expense, label: 'Uscite'),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 210,
                  child: BarChart(
                    BarChartData(
                      maxY: maxVal * 1.2,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => const FlLine(
                          color: AppColors.border,
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, _) {
                              final idx = val.toInt();
                              if (idx < 0 || idx >= buckets.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  buckets[idx].label,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: List.generate(buckets.length, (i) {
                        final b = buckets[i];
                        return BarChartGroupData(
                          x: i,
                          barsSpace: 4,
                          barRods: [
                            BarChartRodData(
                              toY: b.income,
                              color: AppColors.income,
                              width: 10,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(5),
                              ),
                            ),
                            BarChartRodData(
                              toY: b.expense,
                              color: AppColors.expense,
                              width: 10,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(5),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Expense breakdown by category
          const Text(
            'Uscite per categoria',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (sortedCats.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'Nessuna uscita in questo periodo.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            ...sortedCats.map((entry) {
              final meta = FinanceCategories.find(
                entry.key,
                TransactionType.expense,
              );
              final pct =
                  totalExpense > 0 ? (entry.value / totalExpense) : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Icon(meta.icon, color: meta.color, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entry.key,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Text(
                            '${AppFormatters.currency(entry.value)} (${(pct * 100).toStringAsFixed(0)}%)',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 6,
                          backgroundColor: AppColors.surfaceElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(meta.color),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _ChartBucket {
  final String label;
  final double income;
  final double expense;

  _ChartBucket({
    required this.label,
    required this.income,
    required this.expense,
  });
}

class _PeriodBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _PeriodBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.primaryBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryMiniCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

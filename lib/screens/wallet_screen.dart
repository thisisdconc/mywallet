import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../models/finance_models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'add_transaction_screen.dart';

enum WalletRange { week, month, threeMonths, year, all }

class WalletScreen extends StatefulWidget {
  final double balance;
  final List<FinanceTransaction> transactions;
  final VoidCallback onRefresh;
  final VoidCallback onExport;
  final VoidCallback onOpenSettings;

  const WalletScreen({
    super.key,
    required this.balance,
    required this.transactions,
    required this.onRefresh,
    required this.onExport,
    required this.onOpenSettings,
  });

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  WalletRange _range = WalletRange.month;
  bool _searching = false;
  String _searchQuery = '';

  List<FlSpot> _buildBalanceSpots() {
    if (widget.transactions.isEmpty) {
      return const [FlSpot(0, 0), FlSpot(1, 0)];
    }

    final sorted = List<FinanceTransaction>.from(widget.transactions)
      ..sort((a, b) => a.date.compareTo(b.date));

    final now = DateTime.now();
    DateTime? cutoff;
    switch (_range) {
      case WalletRange.week:
        cutoff = now.subtract(const Duration(days: 7));
        break;
      case WalletRange.month:
        cutoff = now.subtract(const Duration(days: 30));
        break;
      case WalletRange.threeMonths:
        cutoff = now.subtract(const Duration(days: 90));
        break;
      case WalletRange.year:
        cutoff = now.subtract(const Duration(days: 365));
        break;
      case WalletRange.all:
        cutoff = null;
        break;
    }

    double running = 0;
    final points = <double>[];

    for (final tx in sorted) {
      final delta = tx.isIncome ? tx.amount : -tx.amount;
      if (cutoff != null && tx.date.isBefore(cutoff)) {
        running += delta;
      } else {
        if (points.isEmpty) {
          points.add(running);
        }
        running += delta;
        points.add(running);
      }
    }

    if (points.isEmpty) {
      return [FlSpot(0, running), FlSpot(1, running)];
    }
    if (points.length == 1) {
      return [FlSpot(0, points.first), FlSpot(1, points.first)];
    }

    return List.generate(
      points.length,
      (i) => FlSpot(i.toDouble(), points[i]),
    );
  }

  Future<void> _openAdd(TransactionType type, {FinanceTransaction? existing}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(
          initialType: type,
          existing: existing,
        ),
      ),
    );
    if (changed == true) {
      widget.onRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final spots = _buildBalanceSpots();
    final filteredTx = _searchQuery.trim().isEmpty
        ? widget.transactions
        : widget.transactions.where((t) {
            final q = _searchQuery.toLowerCase();
            return t.entityName.toLowerCase().contains(q) ||
                t.category.toLowerCase().contains(q) ||
                t.notes.toLowerCase().contains(q);
          }).toList();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () async => widget.onRefresh(),
        color: AppColors.skyBlue,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
          children: [
            // Top bar
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Image.asset('img/icon.png', fit: BoxFit.contain),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Ciao, bentornato',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    _searching ? Icons.close_rounded : Icons.search_rounded,
                    color: AppColors.textPrimary,
                  ),
                  onPressed: () {
                    setState(() {
                      _searching = !_searching;
                      if (!_searching) _searchQuery = '';
                    });
                  },
                ),
              ],
            ),

            if (_searching) ...[
              const SizedBox(height: 10),
              TextField(
                autofocus: true,
                onChanged: (v) => setState(() => _searchQuery = v),
                decoration: const InputDecoration(
                  hintText: 'Cerca entità, categoria o note...',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
              ),
            ],

            const SizedBox(height: 22),

            // Balance Header
            const Text(
              'My Wallet',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              AppFormatters.currency(widget.balance),
              style: const TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 18),

            // Glowing Balance Trend Chart
            SizedBox(
              height: 175,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.2, 0.1),
                          radius: 0.9,
                          colors: [
                            AppColors.primaryBlue.withValues(alpha: 0.22),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  LineChart(
                    LineChartData(
                      gridData: const FlGridData(show: false),
                      titlesData: const FlTitlesData(show: false),
                      borderData: FlBorderData(show: false),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => AppColors.surfaceElevated,
                          getTooltipItems: (items) => items
                              .map(
                                (item) => LineTooltipItem(
                                  AppFormatters.currency(item.y),
                                  const TextStyle(
                                    color: AppColors.iceBlue,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          curveSmoothness: 0.25,
                          color: AppColors.iceBlue,
                          barWidth: 2.4,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                AppColors.skyBlue.withValues(alpha: 0.28),
                                AppColors.primaryBlue.withValues(alpha: 0.0),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Timeframe pills
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _RangePill(
                  label: '1S',
                  active: _range == WalletRange.week,
                  onTap: () => setState(() => _range = WalletRange.week),
                ),
                _RangePill(
                  label: '1M',
                  active: _range == WalletRange.month,
                  onTap: () => setState(() => _range = WalletRange.month),
                ),
                _RangePill(
                  label: '3M',
                  active: _range == WalletRange.threeMonths,
                  onTap: () => setState(() => _range = WalletRange.threeMonths),
                ),
                _RangePill(
                  label: '1A',
                  active: _range == WalletRange.year,
                  onTap: () => setState(() => _range = WalletRange.year),
                ),
                _RangePill(
                  label: 'TUTTO',
                  active: _range == WalletRange.all,
                  onTap: () => setState(() => _range = WalletRange.all),
                ),
              ],
            ),
            const SizedBox(height: 26),

            // 4 Circular Action Buttons (inspired by reference UI)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _CircleAction(
                  icon: Icons.arrow_downward_rounded,
                  label: 'Entrata',
                  accent: AppColors.income,
                  onTap: () => _openAdd(TransactionType.income),
                ),
                _CircleAction(
                  icon: Icons.arrow_upward_rounded,
                  label: 'Uscita',
                  accent: AppColors.expense,
                  onTap: () => _openAdd(TransactionType.expense),
                ),
                _CircleAction(
                  icon: Icons.ios_share_rounded,
                  label: 'Esporta',
                  accent: AppColors.skyBlue,
                  onTap: widget.onExport,
                ),
                _CircleAction(
                  icon: Icons.tune_rounded,
                  label: 'Altro',
                  accent: AppColors.iceBlue,
                  onTap: widget.onOpenSettings,
                ),
              ],
            ),
            const SizedBox(height: 28),

            // Recent Movements Section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Movimenti recenti',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '${filteredTx.length} totali',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (filteredTx.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      size: 42,
                      color: AppColors.skyBlue.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Nessun movimento registrato',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tocca Entrata o Uscita per iniziare a tracciare le tue finanze.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...filteredTx.take(40).map(
                    (tx) => _TransactionCard(
                      tx: tx,
                      onTap: () => _openAdd(tx.type, existing: tx),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _RangePill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _RangePill({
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: active ? Border.all(color: AppColors.border) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? AppColors.textPrimary : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  const _CircleAction({
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surface,
              border: Border.all(color: AppColors.border, width: 1.2),
            ),
            child: Icon(icon, color: accent, size: 24),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _TransactionCard extends StatelessWidget {
  final FinanceTransaction tx;
  final VoidCallback onTap;

  const _TransactionCard({required this.tx, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final meta = FinanceCategories.find(tx.category, tx.type);
    final amountColor = tx.isIncome ? AppColors.income : AppColors.expense;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: meta.color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(meta.icon, color: meta.color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx.entityName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${tx.category} • ${AppFormatters.dateShort(tx.date)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                AppFormatters.signedCurrency(tx.amount, isIncome: tx.isIncome),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: amountColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

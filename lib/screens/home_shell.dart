import 'package:flutter/material.dart';
import '../models/finance_models.dart';
import '../services/backup_service.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import 'entities_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'wallet_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  double _balance = 0;
  List<FinanceTransaction> _transactions = [];
  List<EntitySummary> _entities = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData() async {
    final results = await Future.wait([
      DatabaseService.instance.getTotalBalance(),
      DatabaseService.instance.getAllTransactions(),
      DatabaseService.instance.getEntitySummaries(),
    ]);

    if (mounted) {
      setState(() {
        _balance = results[0] as double;
        _transactions = results[1] as List<FinanceTransaction>;
        _entities = results[2] as List<EntitySummary>;
        _loading = false;
      });
    }
  }

  Future<void> _quickExport() async {
    try {
      await BackupService.instance.exportAndShare();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Errore esportazione: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      WalletScreen(
        balance: _balance,
        transactions: _transactions,
        onRefresh: _refreshData,
        onExport: _quickExport,
        onOpenSettings: () => setState(() => _tabIndex = 3),
      ),
      StatsScreen(transactions: _transactions),
      EntitiesScreen(entities: _entities, onRefresh: _refreshData),
      SettingsScreen(onDataChanged: _refreshData),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          _loading
              ? const Center(child: CircularProgressIndicator())
              : IndexedStack(index: _tabIndex, children: pages),

          // Floating Pill Bottom Navigation Bar (inspired by reference UI)
          Positioned(
            left: 18,
            right: 18,
            bottom: 18,
            child: SafeArea(
              top: false,
              child: Container(
                height: 66,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.navPill.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(34),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    _NavItem(
                      icon: Icons.show_chart_rounded,
                      label: 'Wallet',
                      active: _tabIndex == 0,
                      onTap: () => setState(() => _tabIndex = 0),
                    ),
                    _NavItem(
                      icon: Icons.bar_chart_rounded,
                      label: 'Grafici',
                      active: _tabIndex == 1,
                      onTap: () => setState(() => _tabIndex = 1),
                    ),
                    _NavItem(
                      icon: Icons.people_outline_rounded,
                      label: 'Entità',
                      active: _tabIndex == 2,
                      onTap: () => setState(() => _tabIndex = 2),
                    ),
                    _NavItem(
                      icon: Icons.settings_outlined,
                      label: 'Opzioni',
                      active: _tabIndex == 3,
                      onTap: () => setState(() => _tabIndex = 3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: active ? AppColors.navActive : Colors.transparent,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 22,
                color: active ? AppColors.iceBlue : AppColors.textMuted,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppColors.textPrimary : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../models/finance_models.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'entity_detail_screen.dart';

enum EntityFilter { all, income, expense, recent }

class EntitiesScreen extends StatefulWidget {
  final List<EntitySummary> entities;
  final VoidCallback onRefresh;

  const EntitiesScreen({
    super.key,
    required this.entities,
    required this.onRefresh,
  });

  @override
  State<EntitiesScreen> createState() => _EntitiesScreenState();
}

class _EntitiesScreenState extends State<EntitiesScreen> {
  EntityFilter _filter = EntityFilter.all;
  String _query = '';

  List<EntitySummary> _filtered() {
    var list = widget.entities.where((e) {
      if (_query.trim().isNotEmpty &&
          !e.name.toLowerCase().contains(_query.trim().toLowerCase())) {
        return false;
      }
      switch (_filter) {
        case EntityFilter.income:
          return e.totalIncome > 0;
        case EntityFilter.expense:
          return e.totalExpense > 0;
        case EntityFilter.all:
        case EntityFilter.recent:
          return true;
      }
    }).toList();

    switch (_filter) {
      case EntityFilter.income:
        list.sort((a, b) => b.totalIncome.compareTo(a.totalIncome));
        break;
      case EntityFilter.expense:
        list.sort((a, b) => b.totalExpense.compareTo(a.totalExpense));
        break;
      case EntityFilter.recent:
        list.sort((a, b) => b.lastDate.compareTo(a.lastDate));
        break;
      case EntityFilter.all:
        list.sort(
          (a, b) => (b.totalIncome + b.totalExpense)
              .compareTo(a.totalIncome + a.totalExpense),
        );
        break;
    }
    return list;
  }

  Future<void> _openDetail(EntitySummary entity) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EntityDetailScreen(entityName: entity.name),
      ),
    );
    if (changed == true) {
      widget.onRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered();
    final top = widget.entities.take(5).toList();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
        children: [
          const Text(
            'Entità',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'Cerca persona, azienda o negozio...',
              prefixIcon: Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
          const SizedBox(height: 20),

          if (top.isNotEmpty) ...[
            const Text(
              'Più attive',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: top.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, idx) {
                  final e = top[idx];
                  final isPos = e.net >= 0;
                  return InkWell(
                    onTap: () => _openDetail(e),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: 148,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _EntityAvatar(name: e.name, size: 30),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  e.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            '${isPos ? '+' : ''}${AppFormatters.currency(e.net)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: isPos ? AppColors.income : AppColors.expense,
                            ),
                          ),
                          Text(
                            '${e.transactionCount} movimenti',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 22),
          ],

          const Text(
            'Elenco completo',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),

          // Filter pills (styled like reference UI)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'Tutte',
                  active: _filter == EntityFilter.all,
                  onTap: () => setState(() => _filter = EntityFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Entrate',
                  active: _filter == EntityFilter.income,
                  onTap: () => setState(() => _filter = EntityFilter.income),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Uscite',
                  active: _filter == EntityFilter.expense,
                  onTap: () => setState(() => _filter = EntityFilter.expense),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Recenti',
                  active: _filter == EntityFilter.recent,
                  onTap: () => setState(() => _filter = EntityFilter.recent),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          if (list.isEmpty)
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'Nessuna entità trovata. Aggiungi un movimento dal Wallet per registrarne una.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            ...List.generate(list.length, (index) {
              final e = list[index];
              final isPos = e.net >= 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => _openDetail(e),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _EntityAvatar(name: e.name, size: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${e.transactionCount} record • ${AppFormatters.dateShort(e.lastDate)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${isPos ? '+' : ''}${AppFormatters.currency(e.net)}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: isPos
                                    ? AppColors.income
                                    : AppColors.expense,
                              ),
                            ),
                            Text(
                              'Netto',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _EntityAvatar extends StatelessWidget {
  final String name;
  final double size;

  const _EntityAvatar({required this.name, required this.size});

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppColors.primaryBlue, AppColors.skyBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.44,
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.iceBlue : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

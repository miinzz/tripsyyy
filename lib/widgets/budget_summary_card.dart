import 'package:flutter/material.dart';

import '../models/itinerary.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import 'itinerary_common.dart';

/// Ringkasan anggaran: estimasi total, budget, dan empat kategori biaya
/// dengan progress bar (porsi terhadap budget).
class BudgetSummaryCard extends StatelessWidget {
  const BudgetSummaryCard({super.key, required this.trip});

  final Itinerary trip;

  @override
  Widget build(BuildContext context) {
    final total = trip.totalCost;
    final budget = trip.budget;
    final byCategory = trip.costByCategory;
    final denominator = budget > 0 ? budget : (total > 0 ? total : 1);
    final over = budget > 0 && total > budget;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'ESTIMASI TOTAL',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: AppColors.mutedForeground,
            ),
          ),
          const SizedBox(height: 4),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 12,
            children: [
              Text(
                formatRupiah(total),
                style: serif(size: 30, weight: FontWeight.w800, height: 1.2),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  budget > 0
                      ? 'Budget ${formatRupiah(budget)}'
                      : 'Budget belum diatur',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ),
            ],
          ),
          if (budget > 0) ...[
            const SizedBox(height: 4),
            Text(
              over
                  ? 'Melebihi budget ${formatRupiah(total - budget)}'
                  : total == budget
                      ? 'Pas sesuai budget'
                      : 'Sisa budget ${formatRupiah(budget - total)}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: over ? AppColors.destructive : const Color(0xFF059669),
              ),
            ),
          ],
          const SizedBox(height: 20),
          for (final c in StopCategory.values) ...[
            _CategoryRow(
              category: c,
              amount: byCategory[c] ?? 0,
              fraction: ((byCategory[c] ?? 0) / denominator).clamp(0.0, 1.0).toDouble(),
            ),
            if (c != StopCategory.values.last) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.category,
    required this.amount,
    required this.fraction,
  });

  final StopCategory category;
  final int amount;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Icon(category.icon, size: 18, color: category.color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                category.label,
                style: const TextStyle(fontSize: 14, height: 1.43),
              ),
            ),
            Text(
              formatRupiah(amount),
              style: const TextStyle(
                fontSize: 14,
                height: 1.43,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 8,
            backgroundColor: AppColors.muted,
            valueColor: AlwaysStoppedAnimation<Color>(category.color),
          ),
        ),
      ],
    );
  }
}

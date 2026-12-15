import 'package:flutter/material.dart';

import '../models/itinerary.dart';
import '../theme.dart';
import '../utils/formatters.dart';

/// Kartu estimasi biaya perjalanan: latar navy seperti kartu biaya di
/// halaman jadwal harian, dengan bar per kategori berwarna berbeda.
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
    final share = budget > 0 ? (total / budget).clamp(0.0, 1.0) : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.navy,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.payments_outlined, size: 18, color: AppColors.sky),
              SizedBox(width: 8),
              Text(
                'Estimasi total',
                style: TextStyle(fontSize: 13, color: AppColors.white70),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            formatRupiah(total),
            style: const TextStyle(
              fontSize: 28,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          if (budget > 0) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: share,
                minHeight: 6,
                backgroundColor: AppColors.white10,
                valueColor: AlwaysStoppedAnimation(
                  over ? const Color(0xFFFCA5A5) : AppColors.sky,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Budget ${formatRupiah(budget)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.white70,
                    ),
                  ),
                ),
                Text(
                  over
                      ? 'Lebih ${formatRupiah(total - budget)}'
                      : total == budget
                          ? 'Pas sesuai budget'
                          : 'Sisa ${formatRupiah(budget - total)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: over
                        ? const Color(0xFFFCA5A5)
                        : AppColors.skyLight,
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 4),
            const Text(
              'Budget belum diatur',
              style: TextStyle(fontSize: 12, color: AppColors.white70),
            ),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.white10),
          const SizedBox(height: 14),
          for (final c in StopCategory.values) ...[
            _CategoryRow(
              category: c,
              amount: byCategory[c] ?? 0,
              fraction: ((byCategory[c] ?? 0) / denominator)
                  .clamp(0.0, 1.0)
                  .toDouble(),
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
            Icon(category.icon, size: 18, color: category.onDark),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                category.label,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.43,
                  color: AppColors.white80,
                ),
              ),
            ),
            Text(
              formatRupiah(amount),
              style: const TextStyle(
                fontSize: 14,
                height: 1.43,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: fraction,
            minHeight: 6,
            backgroundColor: AppColors.white10,
            valueColor: AlwaysStoppedAnimation<Color>(category.onDark),
          ),
        ),
      ],
    );
  }
}

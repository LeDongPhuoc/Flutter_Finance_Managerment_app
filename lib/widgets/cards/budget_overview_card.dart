import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/formatters.dart';
import '../../providers/budget_provider.dart';
import '../../widgets/common/section_header.dart';

class BudgetOverviewCard extends StatelessWidget {
  const BudgetOverviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<BudgetProvider>(
      builder: (context, provider, _) {
        final budgets = provider.activeBudgets.take(3).toList();
        return Column(
          children: [
            SectionHeader(title: AppStrings.budgetOverview),
            const SizedBox(height: 12),
            if (budgets.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppColors.cardShadow,
                ),
                child: const Text('Chưa có ngân sách nào.\nThêm ngân sách để theo dõi chi tiêu.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textHint, height: 1.5)),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Column(
                  children: budgets.map((budget) {
                    final cat = provider.getCategoryById(budget.categoryId);
                    final pct = budget.percentage;
                    final progressColor = budget.isExceeded ? AppColors.expense
                        : budget.isWarning ? AppColors.warning : AppColors.income;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Icon(cat?.iconData ?? Icons.category,
                                size: 16, color: cat?.colorValue ?? AppColors.primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(cat?.name ?? 'Danh mục',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                            ),
                            Text(
                              '${CurrencyFormatter.compact(budget.spent)} / ${CurrencyFormatter.compact(budget.limit)}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textHint),
                            ),
                          ]),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: pct,
                              minHeight: 7,
                              backgroundColor: progressColor.withOpacity(0.1),
                              valueColor: AlwaysStoppedAnimation(progressColor),
                            ),
                          ),
                          if (budget.isExceeded)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(AppStrings.budgetExceeded,
                                  style: const TextStyle(fontSize: 11, color: AppColors.expense)),
                            ),
                          if (budget.isWarning)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(AppStrings.budgetWarning,
                                  style: const TextStyle(fontSize: 11, color: AppColors.warning)),
                            ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        );
      },
    );
  }
}

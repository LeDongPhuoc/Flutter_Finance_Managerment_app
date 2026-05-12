import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/formatters.dart';
import '../../providers/transaction_provider.dart';
import '../../data/models/transaction_model.dart';
import '../../widgets/charts/pie_chart_widget.dart';
import '../../widgets/charts/bar_chart_widget.dart';
import '../../widgets/common/section_header.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    await context.read<TransactionProvider>()
        .loadTransactionsForMonth(_selectedYear, _selectedMonth);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppStrings.reports),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(text: 'Tổng quan'),
            Tab(text: 'Danh mục'),
            Tab(text: 'Xu hướng'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildOverviewTab(),
          _buildCategoryTab(),
          _buildTrendTab(),
        ],
      ),
    );
  }

  Widget _buildOverviewTab() {
    return Consumer<TransactionProvider>(
      builder: (context, provider, _) {
        final income = provider.totalIncome;
        final expense = provider.totalExpense;
        final savings = income - expense;
        final savingsRate = income > 0 ? (savings / income * 100) : 0.0;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildMonthSelector(),
            const SizedBox(height: 16),
            // Summary Cards
            Row(children: [
              Expanded(child: _buildStatCard('Thu nhập', income, AppColors.income, Icons.arrow_upward)),
              const SizedBox(width: 12),
              Expanded(child: _buildStatCard('Chi tiêu', expense, AppColors.expense, Icons.arrow_downward)),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _buildStatCard('Tiết kiệm', savings, savings >= 0 ? AppColors.info : AppColors.expense, Icons.savings)),
              const SizedBox(width: 12),
              Expanded(child: _buildRateCard(savingsRate)),
            ]),
            const SizedBox(height: 20),
            // Income vs Expense Bar Chart
            _buildIncomeExpenseChart(income, expense),
            const SizedBox(height: 80),
          ],
        );
      },
    );
  }

  Widget _buildCategoryTab() {
    return Consumer<TransactionProvider>(
      builder: (context, provider, _) {
        final expByCategory = provider.expenseByCategory;
        if (expByCategory.isEmpty) {
          return const Center(child: Text('Chưa có dữ liệu chi tiêu'));
        }

        // Top categories
        final sorted = expByCategory.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        final top = sorted.take(5).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildMonthSelector(),
            const SizedBox(height: 16),
            Container(
              height: 260,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppColors.cardShadow,
              ),
              child: PieChartWidget(
                dataMap: {
                  for (final e in top)
                    (provider.getCategoryById(e.key)?.name ?? 'Khác'): e.value
                },
                colorList: AppColors.chartPalette,
              ),
            ),
            const SizedBox(height: 20),
            SectionHeader(title: AppStrings.topExpenses),
            const SizedBox(height: 12),
            ...sorted.take(8).map((entry) {
              final cat = provider.getCategoryById(entry.key);
              final total = expByCategory.values.fold(0.0, (a, b) => a + b);
              final pct = total > 0 ? (entry.value / total * 100) : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: AppColors.cardShadow,
                  ),
                  child: Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: (cat?.colorValue ?? AppColors.primary).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(cat?.iconData ?? Icons.category,
                          color: cat?.colorValue ?? AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(cat?.name ?? 'Khác',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: pct / 100,
                            minHeight: 6,
                            backgroundColor: AppColors.surfaceVariant,
                            valueColor: AlwaysStoppedAnimation(cat?.colorValue ?? AppColors.primary),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(width: 12),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(CurrencyFormatter.compact(entry.value),
                          style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.expense)),
                      Text('${pct.toStringAsFixed(1)}%',
                          style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
                    ]),
                  ]),
                ),
              );
            }),
            const SizedBox(height: 80),
          ],
        );
      },
    );
  }

  Widget _buildTrendTab() {
    return Consumer<TransactionProvider>(
      builder: (context, provider, _) {
        final expenses = provider.monthlyExpenses(_selectedYear);
        final incomes = provider.monthlyIncome(_selectedYear);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildYearSelector(),
            const SizedBox(height: 16),
            Container(
              height: 300,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppColors.cardShadow,
              ),
              child: BarChartWidget(expenses: expenses, incomes: incomes),
            ),
            const SizedBox(height: 16),
            // Monthly summary table
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(children: [
                Row(children: const [
                  Expanded(child: Text('Tháng', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textSecondary))),
                  Expanded(child: Text('Thu nhập', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.income))),
                  Expanded(child: Text('Chi tiêu', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.expense))),
                ]),
                const Divider(height: 16),
                ...List.generate(12, (i) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [
                    Expanded(child: Text(DateFormatter.monthName(i + 1),
                        style: const TextStyle(fontSize: 13))),
                    Expanded(child: Text(CurrencyFormatter.compact(incomes[i]),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: AppColors.income, fontWeight: FontWeight.w500))),
                    Expanded(child: Text(CurrencyFormatter.compact(expenses[i]),
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 13, color: AppColors.expense, fontWeight: FontWeight.w500))),
                  ]),
                )),
              ]),
            ),
            const SizedBox(height: 80),
          ],
        );
      },
    );
  }

  Widget _buildMonthSelector() {
    return Row(children: [
      IconButton(
        onPressed: () {
          setState(() {
            if (_selectedMonth == 1) { _selectedMonth = 12; _selectedYear--; }
            else _selectedMonth--;
          });
          _loadData();
        },
        icon: const Icon(Icons.chevron_left, color: AppColors.primary),
      ),
      Expanded(
        child: Text(
          '${DateFormatter.monthName(_selectedMonth)} $_selectedYear',
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary),
        ),
      ),
      IconButton(
        onPressed: () {
          setState(() {
            if (_selectedMonth == 12) { _selectedMonth = 1; _selectedYear++; }
            else _selectedMonth++;
          });
          _loadData();
        },
        icon: const Icon(Icons.chevron_right, color: AppColors.primary),
      ),
    ]);
  }

  Widget _buildYearSelector() {
    return Row(children: [
      IconButton(
        onPressed: () { setState(() => _selectedYear--); _loadData(); },
        icon: const Icon(Icons.chevron_left, color: AppColors.primary),
      ),
      Expanded(
        child: Text('Năm $_selectedYear',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
      ),
      IconButton(
        onPressed: () { setState(() => _selectedYear++); _loadData(); },
        icon: const Icon(Icons.chevron_right, color: AppColors.primary),
      ),
    ]);
  }

  Widget _buildStatCard(String label, double amount, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface, borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ]),
        const SizedBox(height: 8),
        Text(CurrencyFormatter.compact(amount),
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color)),
      ]),
    );
  }

  Widget _buildRateCard(double rate) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface, borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.percent, color: AppColors.info, size: 18),
          SizedBox(width: 6),
          Text('Tỷ lệ tiết kiệm', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ]),
        const SizedBox(height: 8),
        Text('${rate.toStringAsFixed(1)}%',
            style: TextStyle(
              fontSize: 18, fontWeight: FontWeight.w700,
              color: rate >= 20 ? AppColors.income : rate >= 0 ? AppColors.warning : AppColors.expense,
            )),
      ]),
    );
  }

  Widget _buildIncomeExpenseChart(double income, double expense) {
    final maxVal = [income, expense].reduce((a, b) => a > b ? a : b);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Thu nhập vs Chi tiêu',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 20),
        if (maxVal == 0)
          const Center(child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Chưa có dữ liệu', style: TextStyle(color: AppColors.textHint)),
          ))
        else
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                barGroups: [
                  BarChartGroupData(x: 0, barRods: [
                    BarChartRodData(toY: income, color: AppColors.income,
                        width: 40, borderRadius: BorderRadius.circular(8)),
                  ]),
                  BarChartGroupData(x: 1, barRods: [
                    BarChartRodData(toY: expense, color: AppColors.expense,
                        width: 40, borderRadius: BorderRadius.circular(8)),
                  ]),
                ],
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) => Text(
                        v == 0 ? 'Thu nhập' : 'Chi tiêu',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary),
                      ),
                    ),
                  ),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
              ),
            ),
          ),
      ]),
    );
  }
}

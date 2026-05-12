import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/transaction_model.dart';
import '../../data/models/category_model.dart';
import '../../data/models/account_model.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/category_provider.dart';
import '../../providers/account_provider.dart';

class AddTransactionScreen extends StatefulWidget {
  final TransactionType? initialType;
  final Transaction? existingTransaction;

  const AddTransactionScreen({super.key, this.initialType, this.existingTransaction});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  TransactionType _selectedType = TransactionType.expense;
  Category? _selectedCategory;
  Account? _selectedAccount;
  Account? _selectedToAccount;
  DateTime _selectedDate = DateTime.now();
  bool _isRecurring = false;
  String? _recurringInterval;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType ?? widget.existingTransaction?.type ?? TransactionType.expense;
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: _selectedType.index,
    );
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _selectedType = TransactionType.values[_tabController.index];
          _selectedCategory = null;
        });
      }
    });

    if (widget.existingTransaction != null) {
      final t = widget.existingTransaction!;
      _amountController.text = CurrencyFormatter.plainNumber(t.amount);
      _noteController.text = t.note;
      _selectedDate = t.date;
      _isRecurring = t.isRecurring;
      _recurringInterval = t.recurringInterval;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    await Future.wait([
      context.read<CategoryProvider>().loadCategories(),
      context.read<AccountProvider>().loadAccounts(),
    ]);
    final accounts = context.read<AccountProvider>().accounts;
    final cats = context.read<CategoryProvider>().categories;

    if (widget.existingTransaction != null && mounted) {
      final t = widget.existingTransaction!;
      setState(() {
        _selectedCategory = cats.where((c) => c.id == t.categoryId).firstOrNull;
        _selectedAccount = accounts.where((a) => a.id == t.accountId).firstOrNull;
        if (t.toAccountId != null) {
          _selectedToAccount = accounts.where((a) => a.id == t.toAccountId).firstOrNull;
        }
      });
    } else if (mounted) {
      setState(() {
        _selectedAccount = accounts.where((a) => a.isDefault).firstOrNull ?? (accounts.isNotEmpty ? accounts.first : null);
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingTransaction != null;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(isEditing ? AppStrings.editTransaction : AppStrings.addTransaction),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            _buildTypeTabBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildAmountField(),
                    const SizedBox(height: 16),
                    _buildCategorySelector(),
                    const SizedBox(height: 16),
                    _buildAccountSelector(),
                    if (_selectedType == TransactionType.transfer) ...[
                      const SizedBox(height: 16),
                      _buildToAccountSelector(),
                    ],
                    const SizedBox(height: 16),
                    _buildDatePicker(),
                    const SizedBox(height: 16),
                    _buildNoteField(),
                    const SizedBox(height: 16),
                    _buildRecurringSection(),
                    const SizedBox(height: 24),
                    _buildSaveButton(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeTabBar() {
    final colors = [AppColors.income, AppColors.expense, AppColors.info];
    final labels = ['Thu nhập', 'Chi tiêu', 'Chuyển khoản'];
    final icons = [Icons.arrow_upward, Icons.arrow_downward, Icons.swap_horiz];

    return Container(
      color: AppColors.primary,
      child: TabBar(
        controller: _tabController,
        indicatorColor: Colors.white,
        indicatorWeight: 3,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white54,
        tabs: List.generate(3, (i) => Tab(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icons[i], size: 16, color: _tabController.index == i ? colors[i] : Colors.white54),
              const SizedBox(width: 6),
              Text(labels[i], style: const TextStyle(fontSize: 13)),
            ],
          ),
        )),
      ),
    );
  }

  Widget _buildAmountField() {
    final color = _selectedType == TransactionType.income ? AppColors.income
        : _selectedType == TransactionType.expense ? AppColors.expense : AppColors.info;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.amount, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text('₫', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: color)),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: color),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '0',
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) return 'Vui lòng nhập số tiền';
                    if (double.tryParse(value) == null || double.parse(value) <= 0) {
                      return 'Số tiền không hợp lệ';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector() {
    if (_selectedType == TransactionType.transfer) return const SizedBox.shrink();
    return Consumer<CategoryProvider>(
      builder: (context, provider, _) {
        final cats = _selectedType == TransactionType.income
            ? provider.incomeCategories
            : provider.expenseCategories;
        return _buildCard(
          label: AppStrings.category,
          child: cats.isEmpty
              ? const Text('Đang tải...', style: TextStyle(color: AppColors.textHint))
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: cats.map((cat) {
                      final isSelected = _selectedCategory?.id == cat.id;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedCategory = cat),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? cat.colorValue.withOpacity(0.15) : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected ? cat.colorValue : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(cat.iconData, size: 18, color: cat.colorValue),
                              const SizedBox(width: 6),
                              Text(cat.name,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                    color: isSelected ? cat.colorValue : AppColors.textSecondary,
                                  )),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildAccountSelector() {
    return Consumer<AccountProvider>(
      builder: (context, provider, _) {
        return _buildCard(
          label: AppStrings.account,
          child: _buildDropdown<Account>(
            value: _selectedAccount,
            items: provider.accounts,
            itemLabel: (a) => a.name,
            onChanged: (a) => setState(() => _selectedAccount = a),
            hint: 'Chọn tài khoản',
          ),
        );
      },
    );
  }

  Widget _buildToAccountSelector() {
    return Consumer<AccountProvider>(
      builder: (context, provider, _) {
        return _buildCard(
          label: 'Tài khoản đích',
          child: _buildDropdown<Account>(
            value: _selectedToAccount,
            items: provider.accounts.where((a) => a.id != _selectedAccount?.id).toList(),
            itemLabel: (a) => a.name,
            onChanged: (a) => setState(() => _selectedToAccount = a),
            hint: 'Chọn tài khoản đích',
          ),
        );
      },
    );
  }

  Widget _buildDatePicker() {
    return _buildCard(
      label: AppStrings.date,
      child: InkWell(
        onTap: _selectDate,
        borderRadius: BorderRadius.circular(8),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, color: AppColors.primary, size: 20),
            const SizedBox(width: 10),
            Text(
              DateFormatter.formatDate(_selectedDate),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textPrimary),
            ),
            const Spacer(),
            const Icon(Icons.chevron_right, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteField() {
    return _buildCard(
      label: AppStrings.note,
      child: TextFormField(
        controller: _noteController,
        maxLines: 2,
        decoration: const InputDecoration(
          hintText: 'Thêm ghi chú...',
          border: InputBorder.none,
          filled: false,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }

  Widget _buildRecurringSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.repeat, color: AppColors.primary, size: 20),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(AppStrings.recurringTransaction,
                    style: TextStyle(fontWeight: FontWeight.w500)),
              ),
              Switch(
                value: _isRecurring,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() => _isRecurring = v),
              ),
            ],
          ),
          if (_isRecurring) ...[
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: ['daily', 'weekly', 'monthly'].map((interval) {
                final labels = {'daily': 'Hàng ngày', 'weekly': 'Hàng tuần', 'monthly': 'Hàng tháng'};
                final isSelected = _recurringInterval == interval;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _recurringInterval = interval),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primarySurface : AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : Colors.transparent,
                        ),
                      ),
                      child: Text(
                        labels[interval]!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          color: isSelected ? AppColors.primary : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _isSaving ? null : _save,
        icon: _isSaving
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : const Icon(Icons.check),
        label: Text(widget.existingTransaction != null ? 'Cập nhật' : AppStrings.save),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Widget _buildCard({required String label, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textHint, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _buildDropdown<T>({
    required T? value,
    required List<T> items,
    required String Function(T) itemLabel,
    required void Function(T?) onChanged,
    required String hint,
  }) {
    return DropdownButton<T>(
      value: value,
      isExpanded: true,
      underline: const SizedBox.shrink(),
      hint: Text(hint, style: const TextStyle(color: AppColors.textHint)),
      items: items.map((item) => DropdownMenuItem<T>(value: item, child: Text(itemLabel(item)))).toList(),
      onChanged: onChanged,
    );
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null && _selectedType != TransactionType.transfer) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn danh mục')),
      );
      return;
    }
    if (_selectedAccount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn tài khoản')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final amount = double.parse(_amountController.text);
      final transaction = Transaction(
        id: widget.existingTransaction?.id,
        type: _selectedType,
        amount: amount,
        categoryId: _selectedCategory?.id ?? 'cat_other_expense',
        accountId: _selectedAccount!.id,
        toAccountId: _selectedToAccount?.id,
        note: _noteController.text,
        date: _selectedDate,
        isRecurring: _isRecurring,
        recurringInterval: _isRecurring ? _recurringInterval : null,
      );

      final provider = context.read<TransactionProvider>();
      if (widget.existingTransaction != null) {
        await provider.updateTransaction(widget.existingTransaction!, transaction);
      } else {
        await provider.addTransaction(transaction);
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa giao dịch'),
        content: const Text(AppStrings.confirmDelete),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.expense),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await context.read<TransactionProvider>().deleteTransaction(widget.existingTransaction!);
      if (mounted) Navigator.pop(context);
    }
  }
}

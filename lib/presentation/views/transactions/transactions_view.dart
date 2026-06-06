import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../../viewmodels/providers.dart';
import '../../../core/theme.dart';
import '../../../data/models/transaction_model.dart';

class TransactionsView extends ConsumerStatefulWidget {
  const TransactionsView({super.key});
  @override
  ConsumerState<TransactionsView> createState() => _TransactionsViewState();
}

class _TransactionsViewState extends ConsumerState<TransactionsView> {
  void _showAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const _AddTransactionSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(transactionsProvider);
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Scaffold(
      appBar: AppBar(title: const Text('Transações')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddSheet,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nova'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                _FilterChip(label: 'Todas', filter: FilterType.all),
                const SizedBox(width: 8),
                _FilterChip(label: 'Receitas', filter: FilterType.income),
                const SizedBox(width: 8),
                _FilterChip(label: 'Despesas', filter: FilterType.expense),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: state.isLoading
                ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
                : state.filtered.isEmpty
                    ? Center(child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.receipt_long_rounded, size: 64, color: AppTheme.onSurfaceMuted.withOpacity(0.4)),
                          const SizedBox(height: 16),
                          const Text('Nenhuma transação encontrada', style: TextStyle(color: AppTheme.onSurfaceMuted)),
                        ],
                      ))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                        itemCount: state.filtered.length,
                        itemBuilder: (_, i) {
                          final t = state.filtered[i];
                          return _TransactionCard(transaction: t, fmt: fmt)
                              .animate().fadeIn(delay: (i * 40).ms).slideX(begin: 0.05);
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends ConsumerWidget {
  final String label;
  final FilterType filter;
  const _FilterChip({required this.label, required this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(transactionsProvider).filter;
    final selected = current == filter;
    return GestureDetector(
      onTap: () => ref.read(transactionsProvider.notifier).setFilter(filter),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primary : AppTheme.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: TextStyle(color: selected ? Colors.white : AppTheme.onSurfaceMuted, fontSize: 13, fontWeight: selected ? FontWeight.w600 : FontWeight.normal)),
      ),
    );
  }
}

class _TransactionCard extends ConsumerWidget {
  final TransactionModel transaction;
  final NumberFormat fmt;
  const _TransactionCard({required this.transaction, required this.fmt});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: Key(transaction.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: AppTheme.expense.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
        child: const Icon(Icons.delete_rounded, color: AppTheme.expense),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.surface,
            title: const Text('Excluir transação'),
            content: Text('Deseja excluir "${transaction.title}"?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Excluir', style: TextStyle(color: AppTheme.expense))),
            ],
          ),
        ) ?? false;
      },
      onDismissed: (_) {
        ref.read(transactionsProvider.notifier).deleteTransaction(transaction.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('"${transaction.title}" removida'), action: SnackBarAction(label: 'OK', onPressed: () {})),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.05))),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(color: transaction.category.color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
              child: Icon(transaction.category.icon, color: transaction.category.color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(transaction.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: transaction.category.color.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                    child: Text(transaction.category.label, style: TextStyle(color: transaction.category.color, fontSize: 10, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 6),
                  Text(DateFormat('dd/MM/yyyy').format(transaction.date), style: const TextStyle(color: AppTheme.onSurfaceMuted, fontSize: 11)),
                ]),
              ],
            )),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${transaction.isIncome ? '+' : '-'} ${fmt.format(transaction.amount)}',
                  style: TextStyle(color: transaction.isIncome ? AppTheme.income : AppTheme.expense, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                if (!transaction.isSynced)
                  const Icon(Icons.cloud_off_rounded, size: 12, color: AppTheme.onSurfaceMuted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AddTransactionSheet extends ConsumerStatefulWidget {
  const _AddTransactionSheet();
  @override
  ConsumerState<_AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<_AddTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  TransactionType _type = TransactionType.expense;
  TransactionCategory _category = TransactionCategory.other;
  DateTime _date = DateTime.now();

  @override
  void dispose() {
    _titleCtrl.dispose(); _amountCtrl.dispose(); _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (ctx, child) => Theme(data: Theme.of(ctx).copyWith(colorScheme: Theme.of(ctx).colorScheme.copyWith(primary: AppTheme.primary)), child: child!),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Valor inválido')));
      return;
    }
    await ref.read(transactionsProvider.notifier).addTransaction(
      title: _titleCtrl.text.trim(),
      amount: amount,
      date: _date,
      type: _type,
      category: _category,
      note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Nova Transação', style: Theme.of(context).textTheme.titleLarge),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _type = TransactionType.income),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _type == TransactionType.income ? AppTheme.income.withOpacity(0.2) : AppTheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _type == TransactionType.income ? AppTheme.income : Colors.transparent),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.arrow_upward_rounded, color: _type == TransactionType.income ? AppTheme.income : AppTheme.onSurfaceMuted, size: 18),
                          const SizedBox(width: 6),
                          Text('Receita', style: TextStyle(color: _type == TransactionType.income ? AppTheme.income : AppTheme.onSurfaceMuted, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _type = TransactionType.expense),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _type == TransactionType.expense ? AppTheme.expense.withOpacity(0.2) : AppTheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _type == TransactionType.expense ? AppTheme.expense : Colors.transparent),
                        ),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.arrow_downward_rounded, color: _type == TransactionType.expense ? AppTheme.expense : AppTheme.onSurfaceMuted, size: 18),
                          const SizedBox(width: 6),
                          Text('Despesa', style: TextStyle(color: _type == TransactionType.expense ? AppTheme.expense : AppTheme.onSurfaceMuted, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Título', prefixIcon: Icon(Icons.title_rounded)),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Informe o título' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Valor (R\$)', prefixIcon: Icon(Icons.attach_money_rounded)),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Informe o valor';
                  final n = double.tryParse(v.replaceAll(',', '.'));
                  if (n == null || n <= 0) return 'Valor inválido';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TransactionCategory>(
                value: _category,
                dropdownColor: AppTheme.surfaceVariant,
                decoration: const InputDecoration(labelText: 'Categoria', prefixIcon: Icon(Icons.category_rounded)),
                items: TransactionCategory.values.map((c) => DropdownMenuItem(value: c, child: Row(children: [
                  Icon(c.icon, color: c.color, size: 18),
                  const SizedBox(width: 8),
                  Text(c.label),
                ]))).toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Data', prefixIcon: Icon(Icons.calendar_today_rounded)),
                  child: Text(DateFormat('dd/MM/yyyy').format(_date), style: const TextStyle(color: AppTheme.onSurface)),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _noteCtrl,
                decoration: const InputDecoration(labelText: 'Observação (opcional)', prefixIcon: Icon(Icons.note_rounded)),
              ),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: _submit, child: const Text('Salvar Transação')),
            ],
          ),
        ),
      ),
    );
  }
}

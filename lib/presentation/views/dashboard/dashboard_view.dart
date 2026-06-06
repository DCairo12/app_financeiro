import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shimmer/shimmer.dart';
import '../../viewmodels/providers.dart';
import '../../../core/theme.dart';
import '../transactions/transactions_view.dart';
import '../../../data/models/transaction_model.dart';
import '../news/news_view.dart';

class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key});
  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(transactionsProvider.notifier).loadTransactions();
      ref.read(newsProvider.notifier).loadNews();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const DashboardPage(),
      const TransactionsView(),
      const NewsView(),
    ];
    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: 'Dashboard'),
          BottomNavigationBarItem(icon: Icon(Icons.swap_horiz_rounded), label: 'Transações'),
          BottomNavigationBarItem(icon: Icon(Icons.newspaper_rounded), label: 'Notícias'),
        ],
      ),
    );
  }
}

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txState = ref.watch(transactionsProvider);
    final auth = ref.watch(authProvider);
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Olá, ${auth.user?.name.split(' ').first ?? 'Usuário'} 👋',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text(DateFormat('EEEE, d MMM', 'pt_BR').format(DateTime.now()),
                style: const TextStyle(fontSize: 12, color: AppTheme.onSurfaceMuted)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await ref.read(authProvider.notifier).signOut();
              if (context.mounted) Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      body: txState.isLoading
          ? _buildSkeleton()
          : RefreshIndicator(
              onRefresh: () => ref.read(transactionsProvider.notifier).loadTransactions(),
              color: AppTheme.primary,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _BalanceCard(
                    balance: txState.totalBalance,
                    income: txState.totalIncome,
                    expense: txState.totalExpense,
                    fmt: fmt,
                  ).animate().fadeIn().slideY(begin: 0.2),
                  const SizedBox(height: 24),
                  if (txState.transactions.length >= 2) ...[
                    Text('Evolução financeira', style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 12),
                    _ChartCard(transactions: txState.transactions).animate().fadeIn(delay: 200.ms),
                    const SizedBox(height: 24),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Últimas transações', style: Theme.of(context).textTheme.titleLarge),
                      TextButton(
                        onPressed: () {},
                        child: const Text('Ver todas'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (txState.transactions.isEmpty)
                    _EmptyState()
                  else
                    ...txState.transactions.take(5).map((t) => _TransactionTile(transaction: t))
                        .toList()
                        .animate(interval: 60.ms)
                        .fadeIn()
                        .slideX(begin: 0.1),
                ],
              ),
            ),
    );
  }

  Widget _buildSkeleton() {
    return Shimmer.fromColors(
      baseColor: AppTheme.surface,
      highlightColor: AppTheme.surfaceVariant,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(height: 180, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20))),
          const SizedBox(height: 24),
          Container(height: 200, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
          const SizedBox(height: 24),
          ...List.generate(4, (_) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(height: 70, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12))),
          )),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final double balance, income, expense;
  final NumberFormat fmt;
  const _BalanceCard({required this.balance, required this.income, required this.expense, required this.fmt});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E1E3F), Color(0xFF2D2D5E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Saldo Total', style: TextStyle(color: AppTheme.onSurfaceMuted, fontSize: 14)),
          const SizedBox(height: 8),
          Text(fmt.format(balance),
              style: TextStyle(
                fontSize: 32, fontWeight: FontWeight.bold,
                color: balance >= 0 ? AppTheme.onSurface : AppTheme.expense,
              )),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: _SummaryItem(label: 'Receitas', value: fmt.format(income), color: AppTheme.income, icon: Icons.arrow_upward_rounded)),
              const SizedBox(width: 16),
              Expanded(child: _SummaryItem(label: 'Despesas', value: fmt.format(expense), color: AppTheme.expense, icon: Icons.arrow_downward_rounded)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label, value;
  final Color color;
  final IconData icon;
  const _SummaryItem({required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: AppTheme.onSurfaceMuted, fontSize: 11)),
              Text(value, style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
            ],
          )),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final List<TransactionModel> transactions;
  const _ChartCard({required this.transactions});

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    double running = 0;
    final sorted = List.from(transactions)..sort((a, b) => a.date.compareTo(b.date));
    for (int i = 0; i < sorted.length && i < 10; i++) {
      final t = sorted[i];
      running += t.isIncome ? t.amount : -t.amount;
      spots.add(FlSpot(i.toDouble(), running));
    }
    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.05))),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (_) => FlLine(color: Colors.white.withOpacity(0.05), strokeWidth: 1)),
          titlesData: FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: AppTheme.primary,
              barWidth: 2.5,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(show: true, color: AppTheme.primary.withOpacity(0.1)),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  const _TransactionTile({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white.withOpacity(0.05))),
      child: Row(
        children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(color: transaction.category.color.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
            child: Icon(transaction.category.icon, color: transaction.category.color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(transaction.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), overflow: TextOverflow.ellipsis),
              Text(transaction.category.label, style: const TextStyle(color: AppTheme.onSurfaceMuted, fontSize: 12)),
            ],
          )),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${transaction.isIncome ? '+' : '-'} ${fmt.format(transaction.amount)}',
                style: TextStyle(color: transaction.isIncome ? AppTheme.income : AppTheme.expense, fontWeight: FontWeight.bold, fontSize: 13),
              ),
              Text(DateFormat('dd/MM', 'pt_BR').format(transaction.date), style: const TextStyle(color: AppTheme.onSurfaceMuted, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(Icons.receipt_long_rounded, size: 64, color: AppTheme.onSurfaceMuted.withOpacity(0.4)),
          const SizedBox(height: 16),
          const Text('Nenhuma transação ainda', style: TextStyle(color: AppTheme.onSurfaceMuted)),
          const SizedBox(height: 8),
          const Text('Adicione sua primeira receita ou despesa', style: TextStyle(color: AppTheme.onSurfaceMuted, fontSize: 12), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

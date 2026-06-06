import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../viewmodels/providers.dart';
import '../../../core/theme.dart';

class NewsView extends ConsumerWidget {
  const NewsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(newsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notícias Financeiras'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(newsProvider.notifier).loadNews(),
          ),
        ],
      ),
      body: Builder(builder: (_) {
        if (state.isLoading) return _buildSkeleton();
        if (state.error != null) return _buildError(context, ref, state.error!);
        if (state.articles.isEmpty) return const Center(child: Text('Nenhuma notícia encontrada.', style: TextStyle(color: AppTheme.onSurfaceMuted)));
        return RefreshIndicator(
          onRefresh: () => ref.read(newsProvider.notifier).loadNews(),
          color: AppTheme.primary,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: state.articles.length,
            itemBuilder: (_, i) => _NewsCard(article: state.articles[i])
                .animate().fadeIn(delay: (i * 60).ms).slideY(begin: 0.1),
          ),
        );
      }),
    );
  }

  Widget _buildSkeleton() {
    return Shimmer.fromColors(
      baseColor: AppTheme.surface,
      highlightColor: AppTheme.surfaceVariant,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 5,
        itemBuilder: (_, __) => Container(
          height: 120,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 64, color: AppTheme.onSurfaceMuted.withOpacity(0.4)),
            const SizedBox(height: 16),
            Text(error, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.onSurfaceMuted)),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => ref.read(newsProvider.notifier).loadNews(),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewsCard extends StatelessWidget {
  final dynamic article;
  const _NewsCard({required this.article});

  @override
  Widget build(BuildContext context) {
    final timeAgo = _formatTime(article.publishedAt);
    return GestureDetector(
      onTap: () async {
        final uri = Uri.tryParse(article.url);
        if (uri != null && await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: AppTheme.primary.withOpacity(0.15), borderRadius: BorderRadius.circular(6)),
                    child: Text(article.source, style: const TextStyle(color: AppTheme.primary, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                  const Spacer(),
                  Text(timeAgo, style: const TextStyle(color: AppTheme.onSurfaceMuted, fontSize: 11)),
                ],
              ),
              const SizedBox(height: 10),
              Text(article.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, height: 1.4)),
              if (article.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(article.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.onSurfaceMuted, fontSize: 13, height: 1.4)),
              ],
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('Ler mais', style: TextStyle(color: AppTheme.primary.withOpacity(0.8), fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward_rounded, size: 12, color: AppTheme.primary.withOpacity(0.8)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) return 'há ${diff.inMinutes}min';
    if (diff.inHours < 24) return 'há ${diff.inHours}h';
    return 'há ${diff.inDays}d';
  }
}

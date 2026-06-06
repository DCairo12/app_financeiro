import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/news_model.dart';
import '../../core/constants.dart';

class NewsApiService {
  final http.Client _client;
  NewsApiService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<NewsArticle>> fetchFinanceNews() async {
    if (AppConstants.newsApiKey == 'SUA_GNEWS_API_KEY_AQUI') return _mockNews();
    final uri = Uri.parse(
      '\${AppConstants.newsBaseUrl}/search'
      '?q=\${Uri.encodeComponent(AppConstants.newsQuery)}'
      '&lang=pt&country=br&max=\${AppConstants.newsMaxResults}'
      '&apikey=\${AppConstants.newsApiKey}',
    );
    try {
      final response = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final articles = data['articles'] as List<dynamic>? ?? [];
        return articles.map((a) => NewsArticle.fromJson(a as Map<String, dynamic>)).toList();
      }
      throw Exception('Erro ao buscar noticias: \${response.statusCode}');
    } catch (_) {
      return _mockNews();
    }
  }

  List<NewsArticle> _mockNews() => [
    NewsArticle(title: 'Selic mantida: o que muda para seus investimentos?', description: 'O Banco Central decidiu manter a taxa básica de juros. Entenda o impacto nos seus investimentos e no crédito.', url: 'https://economia.uol.com.br', source: 'UOL Economia', publishedAt: DateTime.now().subtract(const Duration(hours: 2))),
    NewsArticle(title: 'Como montar uma carteira diversificada em 2025', description: 'Especialistas recomendam diversificação entre renda fixa, variável e fundos imobiliários.', url: 'https://infomoney.com.br', source: 'InfoMoney', publishedAt: DateTime.now().subtract(const Duration(hours: 5))),
    NewsArticle(title: 'Dólar recua frente ao real com dados positivos', description: 'A moeda americana fechou em queda após divulgação de indicadores econômicos favoráveis.', url: 'https://valor.globo.com', source: 'Valor Econômico', publishedAt: DateTime.now().subtract(const Duration(hours: 8))),
    NewsArticle(title: '5 erros que impedem você de juntar dinheiro', description: 'Especialistas listam os principais hábitos que sabotam o acúmulo de patrimônio.', url: 'https://g1.globo.com', source: 'G1 Economia', publishedAt: DateTime.now().subtract(const Duration(hours: 12))),
    NewsArticle(title: 'Tesouro Direto: títulos mais rentáveis desta semana', description: 'Confira quais títulos oferecem as melhores taxas para investidores de longo prazo.', url: 'https://infomoney.com.br', source: 'InfoMoney', publishedAt: DateTime.now().subtract(const Duration(days: 1))),
  ];
}

final newsServiceProvider = Provider<NewsApiService>((ref) => NewsApiService());

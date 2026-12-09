import 'dart:convert';

import 'package:http/http.dart' as http;

class FoodSearchResult {
  final String name;
  final String? brand;
  final double? calories;
  final String? servingDescription;

  const FoodSearchResult({
    required this.name,
    this.brand,
    this.calories,
    this.servingDescription,
  });

  factory FoodSearchResult.fromJson(Map<String, dynamic> json) {
    final name = json['description'];
    final nutrients = json['foodNutrients'];
    if (name is! String || name.isEmpty || nutrients is! List) {
      throw const FormatException('Invalid USDA food search result.');
    }

    double? calories;
    for (final id in [1008, 2047, 2048]) {
      for (final nutrient in nutrients) {
        if (nutrient is Map<String, dynamic> &&
            nutrient['nutrientId'] == id &&
            nutrient['unitName'] is String &&
            (nutrient['unitName'] as String).toLowerCase() == 'kcal' &&
            nutrient['value'] is num &&
            (nutrient['value'] as num) >= 0) {
          calories = (nutrient['value'] as num).toDouble();
          break;
        }
      }
      if (calories != null) break;
    }

    String? servingDescription;
    if (json['dataType'] == 'Branded') {
      final unit = json['servingSizeUnit'];
      if (unit is String && ['g', 'ml'].contains(unit.toLowerCase())) {
        servingDescription = '100 ${unit.toLowerCase() == 'ml' ? 'mL' : 'g'}';
      }
    } else if ([
      'Foundation',
      'SR Legacy',
      'Survey (FNDDS)',
    ].contains(json['dataType'])) {
      servingDescription = '100 g';
    }

    return FoodSearchResult(
      name: name,
      brand: json['brandOwner'] is String ? json['brandOwner'] as String : null,
      calories: servingDescription == null ? null : calories,
      servingDescription: calories == null ? null : servingDescription,
    );
  }
}

class UsdaFoodException implements Exception {
  final String message;

  const UsdaFoodException(this.message);

  @override
  String toString() => message;
}

class UsdaFoodApi {
  static const _configuredApiKey = String.fromEnvironment(
    'USDA_API_KEY',
    defaultValue: 'DEMO_KEY',
  );

  final http.Client _client;
  final String _apiKey;

  UsdaFoodApi({http.Client? client, String? apiKey})
    : _client = client ?? http.Client(),
      _apiKey = apiKey ?? _configuredApiKey;

  Future<List<FoodSearchResult>> searchFood(String query) async {
    if (_apiKey.isEmpty) {
      throw const UsdaFoodException(
        'USDA food search is not configured. Enter calories manually.',
      );
    }
    final uri = Uri.https('api.nal.usda.gov', '/fdc/v1/foods/search', {
      'query': query,
      'pageSize': '20',
    });
    final response = await _client
        .get(uri, headers: {'X-Api-Key': _apiKey})
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      if (response.statusCode == 429) {
        throw const UsdaFoodException(
          'USDA search limit reached. Try later or use your own free API key.',
        );
      }
      throw UsdaFoodException(
        'USDA food search failed (HTTP ${response.statusCode}). '
        'Enter calories manually or check your API key.',
      );
    }
    final data = jsonDecode(response.body);
    if (data is! Map<String, dynamic> || data['foods'] is! List) {
      throw const FormatException('Invalid USDA food search response.');
    }
    return (data['foods'] as List).map((food) {
      if (food is! Map<String, dynamic>) {
        throw const FormatException('Invalid USDA food search result.');
      }
      return FoodSearchResult.fromJson(food);
    }).toList();
  }

  void dispose() => _client.close();
}

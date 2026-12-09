import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project_pothos/services/usda_food_api.dart';

void main() {
  test('searches USDA and reads calories using the food basis', () async {
    final api = UsdaFoodApi(
      apiKey: 'test-key',
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.host, 'api.nal.usda.gov');
        expect(request.url.path, '/fdc/v1/foods/search');
        expect(request.url.queryParameters['query'], 'green apple');
        expect(request.url.queryParameters.containsKey('api_key'), isFalse);
        expect(request.headers['X-Api-Key'], 'test-key');
        return http.Response('''
          {"foods":[
            {"description":"APPLE","dataType":"Branded",
             "brandOwner":"Example","servingSizeUnit":"g",
             "foodNutrients":[{"nutrientId":1008,"unitName":"KCAL","value":52}]},
            {"description":"APPLE JUICE","dataType":"Branded",
             "servingSizeUnit":"ml",
             "foodNutrients":[{"nutrientId":1008,"unitName":"KCAL","value":46}]},
            {"description":"Apple, raw","dataType":"Foundation",
             "foodNutrients":[
               {"nutrientId":2048,"unitName":"KCAL","value":58.2},
               {"nutrientId":2047,"unitName":"KCAL","value":64.7}
             ]}
          ]}
        ''', 200);
      }),
    );
    addTearDown(api.dispose);

    final foods = await api.searchFood('green apple');
    expect(foods[0].name, 'APPLE');
    expect(foods[0].brand, 'Example');
    expect(foods[0].calories, 52);
    expect(foods[0].servingDescription, '100 g');
    expect(foods[1].calories, 46);
    expect(foods[1].servingDescription, '100 mL');
    expect(foods[2].calories, 64.7);
    expect(foods[2].servingDescription, '100 g');
  });

  test('does not invent calories or a basis for incomplete results', () {
    final missingCalories = FoodSearchResult.fromJson({
      'description': 'Unknown',
      'dataType': 'Foundation',
      'foodNutrients': [
        {'nutrientId': 1008, 'unitName': 'kJ', 'value': 250},
      ],
    });
    final missingBasis = FoodSearchResult.fromJson({
      'description': 'Unknown serving',
      'dataType': 'Branded',
      'foodNutrients': [
        {'nutrientId': 1008, 'unitName': 'kcal', 'value': 50},
      ],
    });
    expect(missingCalories.calories, isNull);
    expect(missingCalories.servingDescription, isNull);
    expect(missingBasis.calories, isNull);
    expect(missingBasis.servingDescription, isNull);
  });

  test('reports rate limits instead of returning empty results', () async {
    final api = UsdaFoodApi(
      apiKey: 'test-key',
      client: MockClient((_) async => http.Response('', 429)),
    );
    addTearDown(api.dispose);

    await expectLater(
      api.searchFood('apple'),
      throwsA(
        isA<UsdaFoodException>().having(
          (error) => error.message,
          'message',
          contains('limit'),
        ),
      ),
    );
  });
}

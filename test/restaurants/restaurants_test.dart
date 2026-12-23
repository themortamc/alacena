import 'dart:convert';

import 'package:alacena/screens/restaurants/restaurant.dart';
import 'package:alacena/screens/restaurants/restaurant_service.dart';
import 'package:alacena/screens/restaurants/restaurants_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';

final _json = jsonEncode({
  'elements': [
    {
      'type': 'node', 'id': 1, 'lat': 20.674, 'lon': -103.344,
      'tags': {'name': 'Verde Vivo', 'amenity': 'restaurant', 'diet:vegan': 'yes', 'cuisine': 'vegan;salad', 'addr:street': 'Juárez', 'addr:housenumber': '12'},
    },
    {
      'type': 'way', 'id': 2, 'center': {'lat': 20.7, 'lon': -103.3},
      'tags': {'name': 'Taquería', 'amenity': 'fast_food'},
    },
    {'type': 'node', 'id': 3, 'lat': 20.6, 'lon': -103.3, 'tags': {'amenity': 'cafe'}}, // sin nombre
  ],
});

class _FakeService extends RestaurantService {
  _FakeService(this.result) : super(client: MockClient((_) async => http.Response('', 500)));
  final List<Restaurant> result;
  @override
  Future<List<Restaurant>> nearby(LatLng center, {int radiusM = 1500}) async => result;
}

void main() {
  const center = LatLng(20.6736, -103.344);

  test('parsea Overpass: descarta sin nombre y usa center de ways', () async {
    final service = RestaurantService(client: MockClient((_) async => http.Response.bytes(utf8.encode(_json), 200)));
    final list = await service.nearby(center);
    expect(list.map((r) => r.name), ['Verde Vivo', 'Taquería']); // ordenados por distancia
    expect(list.first.address, 'Juárez 12');
    expect(list.first.cuisine, 'vegan');
    expect(list.last.position.latitude, 20.7);
  });

  test('filtro por dieta usa los tags diet:*', () async {
    final service = RestaurantService(client: MockClient((_) async => http.Response.bytes(utf8.encode(_json), 200)));
    final list = await service.nearby(center);
    expect(list.where((r) => r.matches(RestaurantFilter.vegan)).map((r) => r.name), ['Verde Vivo']);
    expect(list.where((r) => r.matches(RestaurantFilter.all)).length, 2);
  });

  test('errores de red y de servidor dan un mensaje claro', () async {
    final down = RestaurantService(client: MockClient((_) async => throw Exception('sin red')));
    expect(down.nearby(center), throwsA(isA<RestaurantException>()));
    final busy = RestaurantService(client: MockClient((_) async => http.Response('', 429)));
    expect(busy.nearby(center), throwsA(isA<RestaurantException>()));
    final junk = RestaurantService(client: MockClient((_) async => http.Response('<html>', 200)));
    expect(junk.nearby(center), throwsA(isA<RestaurantException>()));
  });

  test('gana el primer servidor que responde bien aunque otros estén bloqueados', () async {
    final service = RestaurantService(client: MockClient((req) async {
      if (req.url.host == 'overpass-api.de') return http.Response('{"error": "banned"}', 200);
      if (req.url.host == 'z.overpass-api.de') return http.Response('<html>Error</html>', 200);
      if (req.url.host == 'overpass.private.coffee') return http.Response.bytes(utf8.encode(_json), 200);
      return http.Response('', 502);
    }));
    final list = await service.nearby(center);
    expect(list.length, 2);
  });

  test('si todo Overpass falla usa Nominatim (con tags de dieta)', () async {
    final nominatim = jsonEncode([
      {
        'osm_type': 'node', 'osm_id': 9, 'lat': '20.6740', 'lon': '-103.3440', 'name': 'Raíz Vegana',
        'address': {'road': 'Hidalgo', 'house_number': '5'},
        'extratags': {'diet:vegan': 'yes', 'cuisine': 'vegan'},
      },
      {'osm_type': 'node', 'osm_id': 10, 'lat': '20.67', 'lon': '-103.34'}, // sin nombre
    ]);
    final service = RestaurantService(client: MockClient((req) async {
      if (req.url.host == 'nominatim.openstreetmap.org') return http.Response.bytes(utf8.encode(nominatim), 200);
      return http.Response('', 504);
    }));
    final list = await service.nearby(center);
    expect(list.map((r) => r.name), ['Raíz Vegana']); // mismo id en los 3 tipos: sin duplicados
    expect(list.single.matches(RestaurantFilter.vegan), isTrue);
    expect(list.single.address, 'Hidalgo 5');
  });

  testWidgets('la pantalla lista los lugares y avisa si no hay ubicación', (tester) async {
    final places = [
      Restaurant.fromOverpass({'type': 'node', 'id': 1, 'lat': 20.674, 'lon': -103.344, 'tags': {'name': 'Verde Vivo', 'amenity': 'restaurant'}})!,
    ];
    await tester.pumpWidget(MaterialApp(home: RestaurantsScreen(service: _FakeService(places), locate: () async => null)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Verde Vivo'), findsOneWidget);
    expect(find.textContaining('centro de Guadalajara'), findsOneWidget);
  });
}

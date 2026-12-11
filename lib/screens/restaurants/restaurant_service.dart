import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'restaurant.dart';

class RestaurantException implements Exception {
  const RestaurantException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Busca restaurantes cerca de un punto con la API pública Overpass (OpenStreetMap).
/// No necesita clave.
class RestaurantService {
  RestaurantService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  // Servidores públicos de Overpass: se consultan a la vez y gana el primero
  // que responde bien (a menudo hay uno caído, bloqueado o saturado).
  static final _endpoints = [
    Uri.parse('https://overpass-api.de/api/interpreter'),
    Uri.parse('https://z.overpass-api.de/api/interpreter'),
    Uri.parse('https://overpass.private.coffee/api/interpreter'),
    Uri.parse('https://overpass.kumi.systems/api/interpreter'),
    Uri.parse('https://maps.mail.ru/osm/tools/overpass/api/interpreter'),
  ];

  static String buildQuery(LatLng c, int radiusM) =>
      '[out:json][timeout:15];'
      'nwr["amenity"~"^(restaurant|cafe|fast_food)\$"]["name"](around:$radiusM,${c.latitude},${c.longitude});'
      'out center 120;';

  /// Pide los lugares a un servidor; null si respondió mal (caído, bloqueado o sin JSON válido).
  Future<List<dynamic>?> _fetch(Uri endpoint, String query) async {
    try {
      final res = await _client
          .post(endpoint, body: {'data': query})
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      // Algunos servidores bloqueados contestan 200 con {"error": ...} sin "elements".
      return decoded is Map<String, dynamic> ? decoded['elements'] as List<dynamic>? : null;
    } catch (_) {
      return null;
    }
  }

  /// Primer servidor de Overpass que responde bien; null si todos fallan.
  Future<List<dynamic>?> _overpass(String query) {
    final done = Completer<List<dynamic>?>();
    var pending = _endpoints.length;
    for (final endpoint in _endpoints) {
      _fetch(endpoint, query).then((elements) {
        if (elements != null && !done.isCompleted) done.complete(elements);
        if (--pending == 0 && !done.isCompleted) done.complete(null);
      });
    }
    return done.future;
  }

  /// Respaldo: Nominatim (OpenStreetMap) es más estable que Overpass pero
  /// busca por tipo de lugar y por zona. Cada tipo es una consulta.
  Future<List<Restaurant>> _nominatim(LatLng c, int radiusM) async {
    final dLat = radiusM / 111000;
    final dLon = radiusM / (111000 * math.cos(c.latitudeInRad).abs().clamp(0.2, 1.0));
    final viewbox = '${c.longitude - dLon},${c.latitude + dLat},${c.longitude + dLon},${c.latitude - dLat}';
    final found = <String, Restaurant>{};
    for (final kind in const ['restaurant', 'cafe', 'fast_food']) {
      try {
        final res = await _client
            .get(Uri.https('nominatim.openstreetmap.org', '/search', {
              'amenity': kind,
              'format': 'jsonv2',
              'limit': '40',
              'bounded': '1',
              'viewbox': viewbox,
              'extratags': '1',
              'addressdetails': '1',
              'accept-language': 'es',
            }))
            .timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) continue;
        for (final e in jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>) {
          final r = e is Map<String, dynamic> ? Restaurant.fromNominatim(e, kind) : null;
          if (r != null) found[r.id] = r;
        }
      } catch (_) {
        continue; // un tipo que falla no tira los demás
      }
    }
    return found.values.toList();
  }

  Future<List<Restaurant>> nearby(LatLng center, {int radiusM = 1500}) async {
    var list = <Restaurant>[];
    final elements = await _overpass(buildQuery(center, radiusM));
    if (elements != null) {
      list = [
        for (final e in elements)
          if (e is Map<String, dynamic>) ?Restaurant.fromOverpass(e),
      ];
    } else {
      list = await _nominatim(center, radiusM);
      if (list.isEmpty) {
        throw const RestaurantException(
          'No pudimos cargar los restaurantes. Revisa tu internet o intenta de nuevo en unos segundos.',
        );
      }
    }
    final distance = const Distance();
    return list..sort((a, b) => distance(center, a.position).compareTo(distance(center, b.position)));
  }
}

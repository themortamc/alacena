import 'dart:convert';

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
  RestaurantService({http.Client? client, this.retryDelay = const Duration(seconds: 2)})
      : _client = client ?? http.Client();

  final http.Client _client;
  final Duration retryDelay;

  // Servidores públicos de Overpass: se prueban en orden porque a veces
  // uno está caído o limita las consultas.
  static final _endpoints = [
    Uri.parse('https://overpass-api.de/api/interpreter'),
    Uri.parse('https://maps.mail.ru/osm/tools/overpass/api/interpreter'),
    Uri.parse('https://overpass.private.coffee/api/interpreter'),
    Uri.parse('https://overpass.kumi.systems/api/interpreter'),
  ];

  static String buildQuery(LatLng c, int radiusM) =>
      '[out:json][timeout:20];'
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

  Future<List<Restaurant>> nearby(LatLng center, {int radiusM = 1500}) async {
    final query = buildQuery(center, radiusM);
    List<dynamic>? elements;
    // Dos vueltas: los servidores públicos se saturan y suelen responder al reintento.
    for (var pass = 0; pass < 2 && elements == null; pass++) {
      if (pass > 0) await Future<void>.delayed(retryDelay);
      for (final endpoint in _endpoints) {
        elements = await _fetch(endpoint, query);
        if (elements != null) break;
      }
    }
    if (elements == null) {
      throw const RestaurantException(
        'No pudimos cargar los restaurantes. Revisa tu internet o intenta de nuevo en unos segundos.',
      );
    }
    final distance = const Distance();
    return [
      for (final e in elements)
        if (e is Map<String, dynamic>) ?Restaurant.fromOverpass(e),
    ]..sort((a, b) => distance(center, a.position).compareTo(distance(center, b.position)));
  }
}

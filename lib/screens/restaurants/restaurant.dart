import 'package:latlong2/latlong.dart';

/// Filtros por dieta que OpenStreetMap sabe responder (`diet:*=yes`).
enum RestaurantFilter {
  all('Todos', null),
  vegan('Vegano', 'diet:vegan'),
  vegetarian('Vegetariano', 'diet:vegetarian'),
  glutenFree('Sin gluten', 'diet:gluten_free');

  const RestaurantFilter(this.label, this.tag);
  final String label;
  final String? tag;
}

class Restaurant {
  const Restaurant({
    required this.id,
    required this.name,
    required this.position,
    required this.kind,
    this.cuisine,
    this.address,
    this.phone,
    this.website,
    this.openingHours,
    this.tags = const {},
  });

  final String id;
  final String name;
  final LatLng position;

  /// restaurant, cafe o fast_food.
  final String kind;
  final String? cuisine;
  final String? address;
  final String? phone;
  final String? website;
  final String? openingHours;
  final Map<String, String> tags;

  String get kindLabel => switch (kind) {
        'cafe' => 'Café',
        'fast_food' => 'Comida rápida',
        _ => 'Restaurante',
      };

  bool matches(RestaurantFilter f) {
    final tag = f.tag;
    if (tag == null) return true;
    final v = tags[tag];
    return v == 'yes' || v == 'only';
  }

  /// Convierte un resultado de Nominatim (con `extratags` y `address`); null si no sirve.
  static Restaurant? fromNominatim(Map<String, dynamic> e, String kind) {
    final lat = double.tryParse('${e['lat']}');
    final lon = double.tryParse('${e['lon']}');
    final name = (e['name'] as String?)?.trim();
    if (name == null || name.isEmpty || lat == null || lon == null) return null;
    final extra = <String, String>{
      for (final entry in ((e['extratags'] as Map<String, dynamic>?) ?? {}).entries)
        entry.key: '${entry.value}',
    };
    final addr = (e['address'] as Map<String, dynamic>?) ?? {};
    final road = addr['road'] as String?;
    final number = addr['house_number'] as String?;
    return Restaurant(
      id: '${e['osm_type']}/${e['osm_id']}',
      name: name,
      position: LatLng(lat, lon),
      kind: kind,
      cuisine: extra['cuisine']?.split(';').first.replaceAll('_', ' '),
      address: road == null ? null : (number == null ? road : '$road $number'),
      phone: extra['phone'] ?? extra['contact:phone'],
      website: extra['website'] ?? extra['contact:website'],
      openingHours: extra['opening_hours'],
      tags: extra,
    );
  }

  /// Convierte un elemento de la respuesta de Overpass; null si no sirve.
  static Restaurant? fromOverpass(Map<String, dynamic> e) {
    final tags = <String, String>{
      for (final entry in ((e['tags'] as Map<String, dynamic>?) ?? {}).entries)
        entry.key: '${entry.value}',
    };
    final name = tags['name'];
    final center = e['center'] as Map<String, dynamic>?;
    final lat = ((e['lat'] ?? center?['lat']) as num?)?.toDouble();
    final lon = ((e['lon'] ?? center?['lon']) as num?)?.toDouble();
    if (name == null || name.trim().isEmpty || lat == null || lon == null) return null;

    final street = tags['addr:street'];
    final number = tags['addr:housenumber'];
    return Restaurant(
      id: '${e['type']}/${e['id']}',
      name: name.trim(),
      position: LatLng(lat, lon),
      kind: tags['amenity'] ?? 'restaurant',
      cuisine: tags['cuisine']?.split(';').first.replaceAll('_', ' '),
      address: street == null ? null : (number == null ? street : '$street $number'),
      phone: tags['phone'] ?? tags['contact:phone'],
      website: tags['website'] ?? tags['contact:website'],
      openingHours: tags['opening_hours'],
      tags: tags,
    );
  }
}

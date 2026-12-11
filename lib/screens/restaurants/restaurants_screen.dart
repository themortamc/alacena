import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';
import '../home/cubit/profile_cubit.dart';
import 'restaurant.dart';
import 'restaurant_service.dart';

/// Centro de Guadalajara: se usa si no hay permiso de ubicación.
const _fallbackCenter = LatLng(20.6736, -103.344);

/// Mapa de restaurantes cercanos, con filtro según la dieta del usuario.
class RestaurantsScreen extends StatefulWidget {
  const RestaurantsScreen({super.key, this.service, this.locate});

  final RestaurantService? service;

  /// Para tests: reemplaza la lectura del GPS.
  final Future<LatLng?> Function()? locate;

  @override
  State<RestaurantsScreen> createState() => _RestaurantsScreenState();
}

class _RestaurantsScreenState extends State<RestaurantsScreen> {
  late final RestaurantService _service = widget.service ?? RestaurantService();
  final _map = MapController();

  LatLng _center = _fallbackCenter;

  /// Punto donde está mirando el mapa ahora (para "Buscar en esta zona").
  LatLng _viewCenter = _fallbackCenter;
  bool _moved = false;
  bool _usingFallback = false;
  bool _loading = true;
  String? _error;
  List<Restaurant> _all = const [];
  RestaurantFilter _filter = RestaurantFilter.all;
  Restaurant? _selected;

  @override
  void initState() {
    super.initState();
    final diet = _readDiet();
    _filter = switch (diet) {
      DietType.vegan => RestaurantFilter.vegan,
      DietType.vegetarian => RestaurantFilter.vegetarian,
      DietType.glutenFree => RestaurantFilter.glutenFree,
      _ => RestaurantFilter.all,
    };
    _load();
  }

  DietType? _readDiet() {
    try {
      return context.read<ProfileCubit>().state.settings.diet;
    } catch (_) {
      return null; // sin ProfileCubit (tests o uso aislado)
    }
  }

  Future<LatLng?> _locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return null;
      }
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium),
      ).timeout(const Duration(seconds: 10));
      return LatLng(p.latitude, p.longitude);
    } catch (_) {
      return null;
    }
  }

  Future<void> _load({LatLng? at}) async {
    setState(() {
      _loading = true;
      _error = null;
      _moved = false;
    });
    var pos = at;
    if (at == null) {
      // El permiso puede quedar sin responder (ventana cerrada): no bloquear el mapa.
      pos = await (widget.locate ?? _locate)()
          .timeout(const Duration(seconds: 8), onTimeout: () => null);
      if (!mounted) return;
      _usingFallback = pos == null;
    }
    _center = pos ?? _fallbackCenter;
    _viewCenter = _center;
    try {
      final found = await _service.nearby(_center);
      if (!mounted) return;
      setState(() {
        _all = found;
        _selected = null;
        _loading = false;
      });
      _map.move(_center, 15);
    } on RestaurantException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  List<Restaurant> get _visible => _all.where((r) => r.matches(_filter)).toList();

  void _select(Restaurant r) {
    setState(() => _selected = r);
    _map.move(r.position, 16);
  }

  Future<void> _open(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      showToast(context, 'No se pudo abrir el enlace', icon: CupertinoIcons.exclamationmark_circle);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Restaurantes cerca', style: AppText.headline),
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            tooltip: 'Buscar de nuevo',
            onPressed: _loading ? null : _load,
            icon: const Icon(CupertinoIcons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final f in RestaurantFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.label),
                      selected: f == _filter,
                      selectedColor: AppColors.primary.withValues(alpha: 0.15),
                      onSelected: (_) => setState(() {
                        _filter = f;
                        _selected = null;
                      }),
                    ),
                  ),
              ],
            ),
          ),
          if (_usingFallback && !_loading)
            Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 6),
              child: Text(
                'No pudimos usar tu ubicación: mostramos el centro de Guadalajara.',
                style: AppText.footnote,
              ),
            ),
          Expanded(
            flex: 5,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadii.card),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _map,
                    options: MapOptions(
                      initialCenter: _center,
                      initialZoom: 15,
                      onPositionChanged: (camera, _) {
                        _viewCenter = camera.center;
                        final far = const Distance()(_center, camera.center) > 400;
                        if (far != _moved && !_loading) setState(() => _moved = far);
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'dev.deskathon.alacena',
                      ),
                      MarkerLayer(markers: [
                        for (final r in visible)
                          Marker(
                            point: r.position,
                            width: 40,
                            height: 40,
                            child: GestureDetector(
                              onTap: () => _select(r),
                              child: Icon(
                                CupertinoIcons.location_solid,
                                size: r == _selected ? 40 : 30,
                                color: r == _selected ? AppColors.missing : AppColors.primary,
                                semanticLabel: r.name,
                              ),
                            ),
                          ),
                        if (!_usingFallback)
                          Marker(
                            point: _center,
                            width: 20,
                            height: 20,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.cameraAccent,
                                shape: BoxShape.circle,
                                border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 3)),
                              ),
                            ),
                          ),
                      ]),
                      SimpleAttributionLayer(builder: (_) => const Text('© OpenStreetMap')),
                    ],
                  ),
                  if (_moved && !_loading)
                    Positioned(
                      top: 10,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: PillButton(
                          label: 'Buscar en esta zona',
                          icon: CupertinoIcons.search,
                          onPressed: () => _load(at: _viewCenter),
                        ),
                      ),
                    ),
                  if (_loading) const Positioned.fill(child: Center(child: CupertinoActivityIndicator())),
                ],
              ),
            ),
          ),
          Expanded(flex: 4, child: _list(visible)),
        ],
      ),
    );
  }

  Widget _list(List<Restaurant> visible) {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center, style: AppText.body),
              const SizedBox(height: 12),
              PillButton(label: 'Reintentar', onPressed: _load),
            ],
          ),
        ),
      );
    }
    if (!_loading && visible.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _filter == RestaurantFilter.all
                ? 'No encontramos restaurantes en esta zona.'
                : 'Ningún lugar cercano marca opciones "${_filter.label.toLowerCase()}". Prueba con "Todos".',
            textAlign: TextAlign.center,
            style: AppText.body,
          ),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      itemCount: visible.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) => _RestaurantTile(
        restaurant: visible[i],
        distanceM: const Distance()(_center, visible[i].position),
        selected: visible[i] == _selected,
        onTap: () => _select(visible[i]),
        onDirections: () => _open(Uri.https('www.google.com', '/maps/dir/', {
          'api': '1',
          'destination': '${visible[i].position.latitude},${visible[i].position.longitude}',
        })),
        onCall: visible[i].phone == null ? null : () => _open(Uri(scheme: 'tel', path: visible[i].phone)),
      ),
    );
  }
}

class _RestaurantTile extends StatelessWidget {
  const _RestaurantTile({
    required this.restaurant,
    required this.distanceM,
    required this.selected,
    required this.onTap,
    required this.onDirections,
    this.onCall,
  });

  final Restaurant restaurant;
  final double distanceM;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDirections;
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    final dist = distanceM < 1000 ? '${distanceM.round()} m' : '${(distanceM / 1000).toStringAsFixed(1)} km';
    final details = [r.kindLabel, if (r.cuisine != null) r.cuisine!, dist].join(' · ');
    return GlassCard(
      onTap: onTap,
      tint: selected ? AppColors.primary.withValues(alpha: 0.08) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(r.name, style: AppText.body.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(details, style: AppText.footnote),
          if (r.address != null) Text(r.address!, style: AppText.footnote),
          if (selected) ...[
            if (r.openingHours != null) Text('Horario: ${r.openingHours}', style: AppText.footnote),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                PillButton(label: 'Cómo llegar', icon: CupertinoIcons.arrow_turn_up_right, onPressed: onDirections),
                if (onCall != null)
                  PillButton(label: 'Llamar', icon: CupertinoIcons.phone, primary: false, onPressed: onCall),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

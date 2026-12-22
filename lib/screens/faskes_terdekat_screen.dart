import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../theme/helavio_theme.dart';

typedef FaskesLocation = ({
  double lat,
  double lng,
  String label,
  bool usingFallback,
  String? statusMessage,
});

class HealthFacility {
  const HealthFacility({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.distanceKm,
    required this.etaMinutes,
    required this.openLabel,
    required this.hasIgd,
    required this.statusLabel,
    required this.phone,
    required this.services,
    required this.hoursText,
    required this.lat,
    required this.lng,
    required this.mapX,
    required this.mapY,
    this.website = '',
  });

  final String id;
  final String name;
  final String category;
  final String address;
  final double distanceKm;
  final int etaMinutes;
  final String openLabel;
  final bool hasIgd;
  final String statusLabel;
  final String phone;
  final List<String> services;
  final String hoursText;
  final double lat;
  final double lng;
  final double mapX;
  final double mapY;
  final String website;
}

/// Figma 2145:1583 (Faskes Terdekat - Peta) & 2145:1584 (Faskes Detail).
/// Sinkron dengan sumber peta website (OpenStreetMap + Overpass API radius 9 km).
class FaskesTerdekatScreen extends StatefulWidget {
  const FaskesTerdekatScreen({
    super.key,
    this.client,
    this.resolveLocation,
    this.openExternalUrl,
  });

  final http.Client? client;
  final Future<FaskesLocation> Function()? resolveLocation;
  final Future<bool> Function(Uri uri)? openExternalUrl;

  @override
  State<FaskesTerdekatScreen> createState() => _FaskesTerdekatScreenState();
}

class _FaskesTerdekatScreenState extends State<FaskesTerdekatScreen> {
  static const _filters = ['Semua', 'Rumah Sakit', 'Klinik', 'Apotek'];
  static const _defaultLat = -6.2088;
  static const _defaultLng = 106.8456;
  static const _overpassEndpoints = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
    'https://overpass.openstreetmap.fr/api/interpreter',
  ];

  final TextEditingController _search = TextEditingController();
  late final http.Client _httpClient;
  late final bool _ownsClient;

  WebViewController? _mapController;
  bool _mapReady = false;

  String _selectedFilter = 'Semua';
  String? _selectedFacilityId;
  bool _loading = true;
  String? _errorMessage;
  String? _locationNotice;
  String _areaLabel = 'Mendeteksi lokasi...';
  double _userLat = _defaultLat;
  double _userLng = _defaultLng;
  List<HealthFacility> _facilities = [];

  @override
  void initState() {
    super.initState();
    _ownsClient = widget.client == null;
    _httpClient = widget.client ?? http.Client();
    _initMapWebView();
    _loadNearbyFacilities();
  }

  void _initMapWebView() {
    if (WebViewPlatform.instance == null) return;
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFE7F2EE))
      ..addJavaScriptChannel(
        'FaskesMapChannel',
        onMessageReceived: (message) {
          if (!mounted) return;
          final id = message.message.trim();
          if (id.isNotEmpty) {
            setState(() => _selectedFacilityId = id);
            _syncMapMarkers();
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            _mapReady = true;
            _syncMapMarkers();
          },
        ),
      )
      ..loadHtmlString(_buildLeafletHtml(), baseUrl: 'https://helavio.local/');
    _mapController = controller;
  }

  @override
  void dispose() {
    _search.dispose();
    if (_ownsClient) {
      _httpClient.close();
    }
    super.dispose();
  }

  Future<FaskesLocation> _resolveDeviceLocation() async {
    if (widget.resolveLocation != null) {
      return widget.resolveLocation!();
    }
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return (
          lat: _defaultLat,
          lng: _defaultLng,
          label: 'Jakarta (lokasi default)',
          usingFallback: true,
          statusMessage:
              'GPS perangkat belum aktif. Menampilkan faskes sekitar Jakarta.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return (
          lat: _defaultLat,
          lng: _defaultLng,
          label: 'Jakarta (lokasi default)',
          usingFallback: true,
          statusMessage:
              'Izin lokasi ditolak. Menampilkan faskes sekitar Jakarta.',
        );
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 10),
          ),
        );
      } catch (_) {
        position = await Geolocator.getLastKnownPosition();
      }

      if (position == null) {
        return (
          lat: _defaultLat,
          lng: _defaultLng,
          label: 'Jakarta (lokasi default)',
          usingFallback: true,
          statusMessage:
              'Sinyal GPS belum terbaca. Menampilkan faskes sekitar Jakarta.',
        );
      }

      return (
        lat: position.latitude,
        lng: position.longitude,
        label: 'Lokasi Anda',
        usingFallback: false,
        statusMessage: null,
      );
    } catch (_) {
      return (
        lat: _defaultLat,
        lng: _defaultLng,
        label: 'Jakarta (lokasi default)',
        usingFallback: true,
        statusMessage:
            'Lokasi perangkat tidak tersedia. Menampilkan faskes sekitar Jakarta.',
      );
    }
  }

  Future<void> _loadNearbyFacilities() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _errorMessage = null;
      });
    }

    final location = await _resolveDeviceLocation();
    if (!mounted) return;

    setState(() {
      _userLat = location.lat;
      _userLng = location.lng;
      _areaLabel = location.label;
      _locationNotice = location.statusMessage;
    });
    _syncMapMarkers();

    try {
      final results = await _fetchOverpassFacilities(
        location.lat,
        location.lng,
      );
      if (!mounted) return;
      setState(() {
        _facilities = results;
        _selectedFacilityId = results.isNotEmpty ? results.first.id : null;
        _loading = false;
        _errorMessage = null;
      });
      _syncMapMarkers();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorMessage =
            'Gagal memuat data OpenStreetMap. Periksa koneksi internet lalu coba lagi.';
      });
    }
  }

  Future<List<HealthFacility>> _fetchOverpassFacilities(
    double lat,
    double lng,
  ) async {
    // Run fast Photon (Komoot OSM) and a bounded Overpass attempt in parallel
    // so slow/rate-limited Overpass nodes never stall or error out the map.
    final results = await Future.wait([
      _fetchPhotonFacilities(lat, lng),
      _fetchOverpassDirect(lat, lng),
    ]);

    final photonItems = results[0];
    final overpassItems = results[1];

    final merged = <_ParsedFacility>[...overpassItems, ...photonItems];
    if (merged.isEmpty) {
      merged.addAll(await _fetchNominatimFacilities(lat, lng));
    }

    if (merged.isEmpty) {
      throw Exception('Tidak ada data fasilitas kesehatan dari OpenStreetMap.');
    }

    final seen = <String>{};
    final deduped = <_ParsedFacility>[];
    for (final item in merged) {
      final key =
          '${item.name.toLowerCase()}_${item.lat.toStringAsFixed(3)}_${item.lng.toStringAsFixed(3)}';
      if (seen.add(key)) {
        deduped.add(item);
      }
    }

    deduped.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return _normalizeFacilityList(deduped.take(35).toList());
  }

  Future<List<_ParsedFacility>> _fetchOverpassDirect(
    double lat,
    double lng,
  ) async {
    final query = '''
[out:json][timeout:6];
(
  node["amenity"~"hospital|clinic|pharmacy"](around:15000,$lat,$lng);
  way["amenity"~"hospital|clinic|pharmacy"](around:15000,$lat,$lng);
);
out center 40;
''';

    http.Response? successResponse;
    for (final endpoint in _overpassEndpoints.take(1)) {
      try {
        final response = await _httpClient
            .post(
              Uri.parse(endpoint),
              headers: const {
                'Accept': 'application/json',
                'User-Agent': 'HelavioKuloSehatMobile/1.0 (https://helavio.my.id)',
              },
              body: {'data': query},
            )
            .timeout(const Duration(seconds: 5));
        if (response.statusCode == 200) {
          successResponse = response;
          break;
        }
      } catch (_) {}
    }

    if (successResponse == null) return const [];

    final decoded = jsonDecode(successResponse.body);
    if (decoded is! Map<String, dynamic>) return const [];
    final elements = decoded['elements'];
    if (elements is! List) return const [];

    final rawList = <_ParsedFacility>[];
    final seen = <String>{};

    for (final item in elements) {
      if (item is! Map) continue;
      final tags = item['tags'] is Map
          ? Map<String, dynamic>.from(item['tags'] as Map)
          : <String, dynamic>{};

      final double? fLat =
          _toDouble(item['lat']) ??
          (item['center'] is Map
              ? _toDouble((item['center'] as Map)['lat'])
              : null);
      final double? fLng =
          _toDouble(item['lon']) ??
          (item['center'] is Map
              ? _toDouble((item['center'] as Map)['lon'])
              : null);
      if (fLat == null || fLng == null) continue;

      final amenity = (tags['amenity'] ?? '').toString().toLowerCase();
      final category = switch (amenity) {
        'hospital' => 'Rumah Sakit',
        'clinic' => 'Klinik',
        'pharmacy' => 'Apotek',
        _ => '',
      };
      if (category.isEmpty) continue;

      final rawName =
          (tags['name'] ?? tags['official_name'] ?? tags['brand'] ?? '')
              .toString()
              .trim();
      if (rawName.isEmpty) continue;

      final dedupeKey =
          '${rawName.toLowerCase()}_${fLat.toStringAsFixed(3)}_${fLng.toStringAsFixed(3)}';
      if (!seen.add(dedupeKey)) continue;

      final distanceKm = _haversineKm(lat, lng, fLat, fLng);
      final roundedKm = double.parse(distanceKm.toStringAsFixed(1));
      final etaMinutes = math.max(2, (distanceKm / 0.42).round());

      final addressParts = <String>[
        if ((tags['addr:full'] ?? '').toString().trim().isNotEmpty)
          tags['addr:full'].toString().trim()
        else ...[
          if ((tags['addr:street'] ?? '').toString().trim().isNotEmpty)
            '${tags['addr:street']} ${tags['addr:housenumber'] ?? ''}'.trim(),
          if ((tags['addr:suburb'] ?? '').toString().trim().isNotEmpty)
            tags['addr:suburb'].toString().trim(),
          if ((tags['addr:district'] ?? '').toString().trim().isNotEmpty)
            tags['addr:district'].toString().trim(),
          if ((tags['addr:city'] ?? '').toString().trim().isNotEmpty)
            tags['addr:city'].toString().trim(),
        ],
      ].where((e) => e.isNotEmpty).toList();

      final address = addressParts.isNotEmpty
          ? addressParts.join(', ')
          : 'Koordinat ${fLat.toStringAsFixed(4)}, ${fLng.toStringAsFixed(4)}';

      final phone =
          (tags['phone'] ??
                  tags['contact:phone'] ??
                  tags['emergency:phone'] ??
                  '')
              .toString()
              .trim();
      final openingHours = (tags['opening_hours'] ?? '').toString().trim();
      final is24h =
          openingHours.toLowerCase().contains('24/7') ||
          openingHours.toLowerCase().contains('24 jam');
      final hasIgd =
          (tags['emergency'] ?? '').toString().toLowerCase() == 'yes' ||
          amenity == 'hospital';

      final openLabel = is24h
          ? 'Buka 24 Jam'
          : (openingHours.isNotEmpty ? openingHours : category);
      final hoursText = is24h
          ? 'Buka 24 jam (OpenStreetMap)'
          : (openingHours.isNotEmpty
                ? openingHours
                : 'Jam operasional belum tercatat di OpenStreetMap');

      final services = <String>[
        if (hasIgd) 'IGD / Darurat',
        if (amenity == 'hospital') ...['Rawat Jalan', 'Farmasi RS'],
        if (amenity == 'clinic') ...['Poli Umum', 'Pemeriksaan Dasar'],
        if (amenity == 'pharmacy') ...['Obat & Resep', 'Konsultasi Apoteker'],
        if ((tags['healthcare:speciality'] ?? '').toString().trim().isNotEmpty)
          ...tags['healthcare:speciality']
              .toString()
              .split(';')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .take(3),
      ];

      final id = '${item['type'] ?? 'osm'}-${item['id'] ?? rawList.length}';
      rawList.add(
        _ParsedFacility(
          id: id,
          name: rawName,
          category: category,
          address: address,
          distanceKm: roundedKm,
          etaMinutes: etaMinutes,
          openLabel: openLabel,
          hasIgd: hasIgd,
          statusLabel: hasIgd ? 'Ada IGD' : category,
          phone: phone,
          services: services.isEmpty ? [category] : services.toSet().toList(),
          hoursText: hoursText,
          lat: fLat,
          lng: fLng,
          website: (tags['website'] ?? tags['contact:website'] ?? '')
              .toString()
              .trim(),
        ),
      );
    }

    return rawList;
  }

  Future<List<_ParsedFacility>> _fetchPhotonFacilities(
    double lat,
    double lng,
  ) async {
    const searches = [
      ('rumah sakit', 'Rumah Sakit'),
      ('puskesmas', 'Klinik'),
      ('klinik', 'Klinik'),
      ('apotek', 'Apotek'),
    ];
    final rawList = <_ParsedFacility>[];

    await Future.wait(
      searches.map((entry) async {
        final (keyword, defaultCategory) = entry;
        try {
          final uri = Uri.https('photon.komoot.io', '/api/', {
            'q': keyword,
            'lat': lat.toStringAsFixed(5),
            'lon': lng.toStringAsFixed(5),
            'limit': '10',
          });
          final response = await _httpClient
              .get(
                uri,
                headers: const {
                  'Accept': 'application/json',
                  'User-Agent':
                      'HelavioKuloSehatMobile/1.0 (https://helavio.my.id)',
                },
              )
              .timeout(const Duration(seconds: 7));
          if (response.statusCode != 200) return;

          final decoded = jsonDecode(response.body);
          final features = decoded is Map ? decoded['features'] : null;
          if (features is! List) return;

          for (final feat in features) {
            if (feat is! Map) continue;
            final props = feat['properties'] is Map
                ? Map<String, dynamic>.from(feat['properties'] as Map)
                : <String, dynamic>{};
            final geom = feat['geometry'] is Map
                ? Map<String, dynamic>.from(feat['geometry'] as Map)
                : <String, dynamic>{};
            final coords = geom['coordinates'] is List
                ? geom['coordinates'] as List
                : const [];
            if (coords.length < 2) continue;

            final fLng = _toDouble(coords[0]);
            final fLat = _toDouble(coords[1]);
            if (fLat == null || fLng == null) continue;

            final distanceKm = _haversineKm(lat, lng, fLat, fLng);
            if (distanceKm > 80) continue;

            final name = (props['name'] ?? '').toString().trim();
            if (name.isEmpty) continue;

            final osmValue = (props['osm_value'] ?? '').toString().toLowerCase();
            final category = switch (osmValue) {
              'hospital' => 'Rumah Sakit',
              'clinic' => 'Klinik',
              'pharmacy' => 'Apotek',
              _ => defaultCategory,
            };

            final roundedKm = double.parse(distanceKm.toStringAsFixed(1));
            final etaMinutes = math.max(2, (distanceKm / 0.42).round());
            final hasIgd = category == 'Rumah Sakit';
            final addrParts = [
              (props['street'] ?? '').toString().trim(),
              (props['district'] ?? '').toString().trim(),
              (props['city'] ?? props['county'] ?? '').toString().trim(),
            ].where((e) => e.isNotEmpty).toList();

            rawList.add(
              _ParsedFacility(
                id: 'photon-${props['osm_id'] ?? rawList.length}-${fLat.toStringAsFixed(4)}',
                name: name,
                category: category,
                address: addrParts.isNotEmpty
                    ? addrParts.join(', ')
                    : 'Koordinat ${fLat.toStringAsFixed(4)}, ${fLng.toStringAsFixed(4)}',
                distanceKm: roundedKm,
                etaMinutes: etaMinutes,
                openLabel: category,
                hasIgd: hasIgd,
                statusLabel: hasIgd ? 'Ada IGD' : category,
                phone: '',
                services: hasIgd
                    ? const ['IGD / Darurat', 'Rawat Jalan']
                    : [category],
                hoursText: 'Jam operasional belum tercatat di OpenStreetMap',
                lat: fLat,
                lng: fLng,
                website: '',
              ),
            );
          }
        } catch (_) {}
      }),
    );

    return rawList;
  }

  Future<List<_ParsedFacility>> _fetchNominatimFacilities(
    double lat,
    double lng,
  ) async {
    const delta = 0.55;
    final viewbox =
        '${(lng - delta).toStringAsFixed(4)},${(lat + delta).toStringAsFixed(4)},${(lng + delta).toStringAsFixed(4)},${(lat - delta).toStringAsFixed(4)}';
    final rawList = <_ParsedFacility>[];
    const queries = [
      ('rumah sakit', 'Rumah Sakit'),
      ('klinik', 'Klinik'),
      ('apotek', 'Apotek'),
    ];

    for (final (term, category) in queries) {
      try {
        final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
          'q': term,
          'format': 'json',
          'limit': '8',
          'viewbox': viewbox,
          'bounded': '1',
        });
        final response = await _httpClient
            .get(
              uri,
              headers: const {
                'Accept': 'application/json',
                'User-Agent':
                    'HelavioKuloSehatMobile/1.0 (support@helavio.my.id)',
              },
            )
            .timeout(const Duration(seconds: 7));
        if (response.statusCode != 200) continue;
        final decoded = jsonDecode(response.body);
        if (decoded is! List) continue;

        for (final row in decoded) {
          if (row is! Map) continue;
          final fLat = _toDouble(row['lat']);
          final fLng = _toDouble(row['lon']);
          if (fLat == null || fLng == null) continue;
          final distanceKm = _haversineKm(lat, lng, fLat, fLng);
          if (distanceKm > 80) continue;
          final display = (row['display_name'] ?? '').toString().trim();
          final name = (row['name'] ?? '').toString().trim().isNotEmpty
              ? row['name'].toString().trim()
              : display.split(',').first.trim();
          if (name.isEmpty) continue;

          final hasIgd = category == 'Rumah Sakit';
          rawList.add(
            _ParsedFacility(
              id: 'nom-${row['place_id'] ?? rawList.length}',
              name: name,
              category: category,
              address: display.isNotEmpty
                  ? display
                  : 'Koordinat ${fLat.toStringAsFixed(4)}, ${fLng.toStringAsFixed(4)}',
              distanceKm: double.parse(distanceKm.toStringAsFixed(1)),
              etaMinutes: math.max(2, (distanceKm / 0.42).round()),
              openLabel: category,
              hasIgd: hasIgd,
              statusLabel: hasIgd ? 'Ada IGD' : category,
              phone: '',
              services: hasIgd
                  ? const ['IGD / Darurat', 'Rawat Jalan']
                  : [category],
              hoursText: 'Jam operasional belum tercatat di OpenStreetMap',
              lat: fLat,
              lng: fLng,
              website: '',
            ),
          );
        }
      } catch (_) {}
    }

    return rawList;
  }

  List<HealthFacility> _normalizeFacilityList(List<_ParsedFacility> limited) {
    if (limited.isEmpty) return [];

    // Compute normalized preview coordinates for fallback canvas (tests / non-WebView)
    double minLat = limited.first.lat;
    double maxLat = limited.first.lat;
    double minLng = limited.first.lng;
    double maxLng = limited.first.lng;
    for (final f in limited) {
      if (f.lat < minLat) minLat = f.lat;
      if (f.lat > maxLat) maxLat = f.lat;
      if (f.lng < minLng) minLng = f.lng;
      if (f.lng > maxLng) maxLng = f.lng;
    }
    final latSpan = math.max(0.004, maxLat - minLat);
    final lngSpan = math.max(0.004, maxLng - minLng);

    return limited.map((f) {
      final normX = 0.16 + ((f.lng - minLng) / lngSpan) * 0.68;
      final normY = 0.24 + (1.0 - (f.lat - minLat) / latSpan) * 0.56;
      return HealthFacility(
        id: f.id,
        name: f.name,
        category: f.category,
        address: f.address,
        distanceKm: f.distanceKm,
        etaMinutes: f.etaMinutes,
        openLabel: f.openLabel,
        hasIgd: f.hasIgd,
        statusLabel: f.statusLabel,
        phone: f.phone,
        services: f.services,
        hoursText: f.hoursText,
        lat: f.lat,
        lng: f.lng,
        mapX: normX.clamp(0.12, 0.88),
        mapY: normY.clamp(0.20, 0.84),
        website: f.website,
      );
    }).toList();
  }

  static double? _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  static double _haversineKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLng = _degToRad(lng2 - lng1);
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degToRad(lat1)) *
            math.cos(_degToRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * (math.pi / 180.0);

  List<HealthFacility> get _filtered {
    final query = _search.text.trim().toLowerCase();
    return _facilities.where((f) {
      final matchesFilter =
          _selectedFilter == 'Semua' || f.category == _selectedFilter;
      final matchesQuery =
          query.isEmpty ||
          f.name.toLowerCase().contains(query) ||
          f.address.toLowerCase().contains(query) ||
          f.category.toLowerCase().contains(query);
      return matchesFilter && matchesQuery;
    }).toList();
  }

  HealthFacility? get _selectedFacility {
    final list = _filtered;
    if (list.isEmpty) return null;
    for (final f in list) {
      if (f.id == _selectedFacilityId) return f;
    }
    return list.first;
  }

  void _syncMapMarkers() {
    if (!_mapReady || _mapController == null) return;
    final list = _filtered;
    final activeId = _selectedFacility?.id ?? '';
    final payload = list
        .map(
          (f) => {
            'id': f.id,
            'name': f.name,
            'category': f.category,
            'distance': '${f.distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km',
            'lat': f.lat,
            'lng': f.lng,
          },
        )
        .toList();
    final encoded = jsonEncode(payload);
    final selectedJs = jsonEncode(activeId);
    _mapController!.runJavaScript(
      'window.updateHelavioMap && window.updateHelavioMap($_userLat, $_userLng, $encoded, $selectedJs);',
    );
  }

  String _buildLeafletHtml() {
    return '''
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <style>
    html, body, #map { margin: 0; padding: 0; width: 100%; height: 100%; background: #E7F2EE; }
    .leaflet-control-attribution { font-size: 9px; opacity: 0.75; }
    .helavio-pin {
      width: 28px; height: 28px; border-radius: 999px;
      background: #FFFFFF; border: 2.5px solid #0B6357;
      color: #0B6357; display: flex; align-items: center; justify-content: center;
      font-weight: 800; font-size: 16px; box-shadow: 0 3px 8px rgba(15,38,35,0.22);
    }
    .helavio-pin.selected {
      width: 36px; height: 36px; background: #0B6357; border-color: #FFFFFF;
      color: #FFFFFF; font-size: 19px;
    }
    .user-dot {
      width: 16px; height: 16px; border-radius: 999px;
      background: #1D4ED8; border: 3px solid #FFFFFF;
      box-shadow: 0 0 0 6px rgba(29,78,216,0.22);
    }
  </style>
</head>
<body>
  <div id="map"></div>
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <script>
    const map = L.map('map', { zoomControl: false }).setView([$_defaultLat, $_defaultLng], 13);
    L.tileLayer('https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}', {
      maxZoom: 19,
      attribution: 'Tiles &copy; Esri'
    }).addTo(map);
    const layerGroup = L.layerGroup().addTo(map);
    let userMarker = null;

    window.updateHelavioMap = function(uLat, uLng, facilities, selectedId) {
      layerGroup.clearLayers();
      if (userMarker) { map.removeLayer(userMarker); }
      userMarker = L.marker([uLat, uLng], {
        icon: L.divIcon({ className: '', html: '<div class="user-dot"></div>', iconSize: [16, 16], iconAnchor: [8, 8] })
      }).addTo(map);

      let selectedCoords = null;
      (facilities || []).forEach(function(item) {
        const isSel = item.id === selectedId;
        if (isSel) { selectedCoords = [item.lat, item.lng]; }
        const size = isSel ? 36 : 28;
        const icon = L.divIcon({
          className: '',
          html: '<div class="helavio-pin' + (isSel ? ' selected' : '') + '">+</div>',
          iconSize: [size, size],
          iconAnchor: [size / 2, size / 2]
        });
        const marker = L.marker([item.lat, item.lng], { icon: icon }).addTo(layerGroup);
        marker.bindTooltip(item.name + ' (' + item.distance + ')', { direction: 'top', offset: [0, -14] });
        marker.on('click', function() {
          if (window.FaskesMapChannel) {
            window.FaskesMapChannel.postMessage(item.id);
          }
        });
      });

      if (selectedCoords) {
        map.setView(selectedCoords, 14, { animate: true });
      } else {
        map.setView([uLat, uLng], 13, { animate: true });
      }
    };
  </script>
</body>
</html>
''';
  }

  Future<void> _launchUri(Uri uri) async {
    if (widget.openExternalUrl != null) {
      await widget.openExternalUrl!(uri);
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openMapsRoute(HealthFacility f) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${f.lat},${f.lng}',
    );
    await _launchUri(uri);
  }

  Future<void> _callFacility(HealthFacility f) async {
    final digits = f.phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nomor telepon belum tercatat di OpenStreetMap.'),
        ),
      );
      return;
    }
    await _launchUri(Uri(scheme: 'tel', path: digits));
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final active = _selectedFacility;

    return Scaffold(
      backgroundColor: HelavioColors.canvas,
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: Stack(
              children: [
                Positioned.fill(
                  child: _mapController != null
                      ? WebViewWidget(controller: _mapController!)
                      : CustomPaint(
                          painter: _StreetMapPainter(),
                          child: LayoutBuilder(
                            builder: (context, constraints) => Stack(
                              children: [
                                for (final f in list)
                                  Positioned(
                                    left: constraints.maxWidth * f.mapX - 22,
                                    top: constraints.maxHeight * f.mapY - 22,
                                    child: GestureDetector(
                                      onTap: () => setState(
                                        () => _selectedFacilityId = f.id,
                                      ),
                                      child: _MapPin(
                                        selected: f.id == active?.id,
                                        label: f.id == active?.id
                                            ? '${f.name} · ${f.distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km'
                                            : null,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: HelavioColors.cardShadow,
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 18,
                                  color: HelavioColors.ink,
                                ),
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _search,
                                  onChanged: (_) {
                                    setState(() {});
                                    _syncMapMarkers();
                                  },
                                  decoration: const InputDecoration(
                                    filled: false,
                                    hintText: 'Cari RS, klinik, atau apotek...',
                                    hintStyle: TextStyle(
                                      fontSize: 13.5,
                                      color: HelavioColors.subtle,
                                    ),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ),
                              if (_search.text.isNotEmpty)
                                IconButton(
                                  onPressed: () {
                                    _search.clear();
                                    setState(() {});
                                    _syncMapMarkers();
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: HelavioColors.muted,
                                  ),
                                )
                              else
                                IconButton(
                                  tooltip: 'Muat ulang faskes',
                                  onPressed: _loading
                                      ? null
                                      : _loadNearbyFacilities,
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 19,
                                    color: HelavioColors.tealDark,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final filter in _filters) ...[
                                ChoiceChip(
                                  label: Text(filter),
                                  selected: _selectedFilter == filter,
                                  onSelected: (_) {
                                    setState(() => _selectedFilter = filter);
                                    _syncMapMarkers();
                                  },
                                  selectedColor: HelavioColors.tealDark,
                                  backgroundColor: Colors.white,
                                  labelStyle: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _selectedFilter == filter
                                        ? Colors.white
                                        : HelavioColors.ink,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(999),
                                    side: BorderSide.none,
                                  ),
                                  showCheckmark: false,
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: HelavioColors.cardShadow,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 4,
                          backgroundColor: HelavioColors.tealDark,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Helavio Maps · Terdekat',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: HelavioColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 12,
                  child: FloatingActionButton.small(
                    heroTag: 'faskes-locate',
                    backgroundColor: Colors.white,
                    foregroundColor: HelavioColors.tealDark,
                    onPressed: _loading ? null : _loadNearbyFacilities,
                    child: _loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: HelavioColors.tealDark,
                            ),
                          )
                        : const Icon(Icons.my_location_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 5,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD0DDD9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Fasilitas Terdekat',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: HelavioColors.ink,
                                ),
                              ),
                              Text(
                                '$_areaLabel · ${list.length} ditemukan',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: HelavioColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: HelavioColors.softTint,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Urut: Terdekat',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: HelavioColors.tealDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_locationNotice != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: HelavioColors.softTint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _locationNotice!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: HelavioColors.tealDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: _buildListBody(list, active),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListBody(List<HealthFacility> list, HealthFacility? active) {
    if (_loading && _facilities.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: HelavioColors.tealDark),
            SizedBox(height: 12),
            Text(
              'Mencari fasilitas kesehatan terdekat...',
              style: TextStyle(fontSize: 13, color: HelavioColors.muted),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null && _facilities.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                size: 36,
                color: HelavioColors.muted,
              ),
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: HelavioColors.muted,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _loadNearbyFacilities,
                style: FilledButton.styleFrom(
                  backgroundColor: HelavioColors.tealDark,
                ),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.local_hospital_outlined,
                size: 36,
                color: HelavioColors.muted,
              ),
              const SizedBox(height: 8),
              const Text(
                'Belum ada faskes yang cocok pada radius 9 km.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: HelavioColors.muted),
              ),
              if (_selectedFilter != 'Semua' || _search.text.isNotEmpty) ...[
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () {
                    _search.clear();
                    setState(() => _selectedFilter = 'Semua');
                    _syncMapMarkers();
                  },
                  child: const Text('Reset filter'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final f = list[index];
        final isSelected = f.id == active?.id;
        return _FacilityListCard(
          facility: f,
          selected: isSelected,
          onTap: () {
            if (!isSelected) {
              setState(() => _selectedFacilityId = f.id);
              _syncMapMarkers();
              return;
            }
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => FaskesDetailScreen(
                  facility: f,
                  userLat: _userLat,
                  userLng: _userLng,
                  openExternalUrl: widget.openExternalUrl,
                ),
              ),
            );
          },
          onDetail: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => FaskesDetailScreen(
                facility: f,
                userLat: _userLat,
                userLng: _userLng,
                openExternalUrl: widget.openExternalUrl,
              ),
            ),
          ),
          onRoute: () => _openMapsRoute(f),
          onCall: () => _callFacility(f),
        );
      },
    );
  }
}

class _ParsedFacility {
  const _ParsedFacility({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.distanceKm,
    required this.etaMinutes,
    required this.openLabel,
    required this.hasIgd,
    required this.statusLabel,
    required this.phone,
    required this.services,
    required this.hoursText,
    required this.lat,
    required this.lng,
    required this.website,
  });

  final String id;
  final String name;
  final String category;
  final String address;
  final double distanceKm;
  final int etaMinutes;
  final String openLabel;
  final bool hasIgd;
  final String statusLabel;
  final String phone;
  final List<String> services;
  final String hoursText;
  final double lat;
  final double lng;
  final String website;
}

class FaskesDetailScreen extends StatefulWidget {
  const FaskesDetailScreen({
    super.key,
    required this.facility,
    this.userLat,
    this.userLng,
    this.openExternalUrl,
  });

  final HealthFacility facility;
  final double? userLat;
  final double? userLng;
  final Future<bool> Function(Uri uri)? openExternalUrl;

  @override
  State<FaskesDetailScreen> createState() => _FaskesDetailScreenState();
}

class _FaskesDetailScreenState extends State<FaskesDetailScreen> {
  bool _bookmarked = false;
  WebViewController? _previewController;

  @override
  void initState() {
    super.initState();
    if (WebViewPlatform.instance != null) {
      final f = widget.facility;
      final uLat = widget.userLat ?? f.lat;
      final uLng = widget.userLng ?? f.lng;
      _previewController = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0xFFE7F2EE))
        ..loadHtmlString('''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <style>
    html, body, #map { margin: 0; padding: 0; width: 100%; height: 100%; }
    .leaflet-control-attribution { font-size: 9px; opacity: 0.7; }
  </style>
</head>
<body>
  <div id="map"></div>
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <script>
    const map = L.map('map', { zoomControl: false, dragging: true }).setView([${f.lat}, ${f.lng}], 15);
    L.tileLayer('https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}', { maxZoom: 19, attribution: 'Tiles &copy; Esri' }).addTo(map);
    L.circleMarker([${f.lat}, ${f.lng}], { radius: 9, color: '#FFFFFF', weight: 3, fillColor: '#0B6357', fillOpacity: 1 }).addTo(map);
    if (${uLat != f.lat || uLng != f.lng}) {
      L.polyline([[$uLat, $uLng], [${f.lat}, ${f.lng}]], { color: '#0B6357', weight: 3, dashArray: '6, 6' }).addTo(map);
    }
  </script>
</body>
</html>
''', baseUrl: 'https://helavio.local/');
    }
  }

  Future<void> _launchUri(Uri uri) async {
    if (widget.openExternalUrl != null) {
      await widget.openExternalUrl!(uri);
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openMaps() async {
    final f = widget.facility;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${f.lat},${f.lng}',
    );
    await _launchUri(uri);
  }

  Future<void> _callPhone() async {
    final digits = widget.facility.phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nomor telepon belum tercatat di OpenStreetMap.'),
        ),
      );
      return;
    }
    await _launchUri(Uri(scheme: 'tel', path: digits));
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.facility;
    final hasPhone = f.phone.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: HelavioColors.canvas,
      body: Column(
        children: [
          SizedBox(
            height: 220,
            child: Stack(
              children: [
                Positioned.fill(
                  child: _previewController != null
                      ? WebViewWidget(controller: _previewController!)
                      : CustomPaint(
                          painter: _StreetMapPainter(showRoute: true),
                        ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.white,
                          child: IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 17,
                              color: HelavioColors.ink,
                            ),
                          ),
                        ),
                        CircleAvatar(
                          backgroundColor: Colors.white,
                          child: IconButton(
                            onPressed: () =>
                                setState(() => _bookmarked = !_bookmarked),
                            icon: Icon(
                              _bookmarked
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                              color: HelavioColors.tealDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: HelavioColors.tealDark,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.near_me_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${f.etaMinutes} mnt · ${f.distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _TagPill(
                            f.openLabel,
                            HelavioColors.successSoft,
                            HelavioColors.successInk,
                          ),
                          if (f.hasIgd)
                            const _TagPill(
                              'IGD Tersedia',
                              HelavioColors.dangerSoft,
                              HelavioColors.dangerInk,
                            ),
                          const _TagPill(
                            'OpenStreetMap',
                            Color(0xFFEBF4FF),
                            Color(0xFF1D4ED8),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        f.name,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: HelavioColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        f.address,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: HelavioColors.muted,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            color: HelavioColors.tealDark,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${f.category} · ${f.lat.toStringAsFixed(4)}, ${f.lng.toStringAsFixed(4)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: HelavioColors.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _MetricTile(
                            label: 'Jarak',
                            value:
                                '${f.distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km',
                          ),
                          const SizedBox(width: 8),
                          _MetricTile(
                            label: 'Estimasi',
                            value: '${f.etaMinutes} menit',
                          ),
                          const SizedBox(width: 8),
                          _MetricTile(
                            label: 'Status',
                            value: f.statusLabel,
                            highlighted: true,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Layanan Tercatat',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: HelavioColors.ink,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final s in f.services)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: HelavioColors.softTint,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                s,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: HelavioColors.tealDark,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: HelavioColors.cardShadow,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 19,
                            color: HelavioColors.tealDark,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Jam Operasional',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: HelavioColors.muted,
                                  ),
                                ),
                                Text(
                                  f.hoursText,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: HelavioColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 22, color: HelavioColors.divider),
                      Row(
                        children: [
                          const Icon(
                            Icons.phone_outlined,
                            size: 19,
                            color: HelavioColors.tealDark,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Nomor Kontak',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: HelavioColors.muted,
                                  ),
                                ),
                                Text(
                                  hasPhone
                                      ? f.phone
                                      : 'Belum tercatat di OpenStreetMap',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: hasPhone
                                        ? HelavioColors.ink
                                        : HelavioColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (hasPhone)
                            OutlinedButton(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: f.phone));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Nomor telepon disalin.'),
                                  ),
                                );
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: HelavioColors.tealDark,
                                side: const BorderSide(
                                  color: HelavioColors.border,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                              ),
                              child: const Text(
                                'Salin',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: HelavioColors.dockShadow,
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: OutlinedButton.icon(
                      onPressed: hasPhone ? _callPhone : null,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HelavioColors.tealDark,
                        side: BorderSide(
                          color: hasPhone
                              ? HelavioColors.tealDark
                              : HelavioColors.border,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.call_outlined, size: 18),
                      label: const Text(
                        'Telepon',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 6,
                    child: FilledButton.icon(
                      onPressed: _openMaps,
                      style: FilledButton.styleFrom(
                        backgroundColor: HelavioColors.tealDark,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.near_me_rounded, size: 18),
                      label: const Text(
                        'Buka Rute Maps',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FacilityListCard extends StatelessWidget {
  const _FacilityListCard({
    required this.facility,
    required this.selected,
    required this.onTap,
    required this.onDetail,
    required this.onRoute,
    required this.onCall,
  });

  final HealthFacility facility;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDetail;
  final VoidCallback onRoute;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final hasPhone = facility.phone.trim().isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF4FAF8) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? HelavioColors.teal : HelavioColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected
                        ? HelavioColors.tealDark
                        : HelavioColors.softTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    facility.category == 'Apotek'
                        ? Icons.medication_outlined
                        : Icons.local_hospital_rounded,
                    color: selected ? Colors.white : HelavioColors.tealDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        facility.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: HelavioColors.ink,
                        ),
                      ),
                      Text(
                        '${facility.category} · ${facility.distanceKm.toStringAsFixed(1).replaceAll('.', ',')} km · ${facility.etaMinutes} mnt',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: HelavioColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: HelavioColors.softTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${facility.etaMinutes} mnt',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: HelavioColors.tealDark,
                    ),
                  ),
                ),
              ],
            ),
            if (selected) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      facility.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: HelavioColors.muted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (facility.hasIgd)
                    const _TagPill(
                      'IGD',
                      HelavioColors.dangerSoft,
                      HelavioColors.dangerInk,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onRoute,
                      style: FilledButton.styleFrom(
                        backgroundColor: HelavioColors.tealDark,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.near_me_rounded, size: 15),
                      label: const Text(
                        'Mulai Rute',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: hasPhone ? onCall : onDetail,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HelavioColors.tealDark,
                        side: const BorderSide(color: HelavioColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: Icon(
                        hasPhone
                            ? Icons.call_outlined
                            : Icons.info_outline_rounded,
                        size: 15,
                      ),
                      label: Text(
                        hasPhone ? 'Hubungi' : 'Detail',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({required this.selected, this.label});

  final bool selected;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: selected ? 42 : 30,
          height: selected ? 42 : 30,
          decoration: BoxDecoration(
            color: selected ? HelavioColors.tealDark : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? Colors.white : HelavioColors.tealDark,
              width: 2.5,
            ),
            boxShadow: HelavioColors.cardShadow,
          ),
          child: Icon(
            Icons.add_rounded,
            size: selected ? 22 : 16,
            color: selected ? Colors.white : HelavioColors.tealDark,
          ),
        ),
        if (label != null) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              boxShadow: HelavioColors.cardShadow,
            ),
            child: Text(
              label!,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: HelavioColors.ink,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill(this.text, this.bg, this.fg);

  final String text;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.label,
    required this.value,
    this.highlighted = false,
  });

  final String label;
  final String value;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: highlighted ? HelavioColors.softTint : HelavioColors.canvas,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 10.5, color: HelavioColors.muted),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: highlighted ? HelavioColors.tealDark : HelavioColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreetMapPainter extends CustomPainter {
  _StreetMapPainter({this.showRoute = false});

  final bool showRoute;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFFE7F2EE);
    canvas.drawRect(Offset.zero & size, bg);

    final park = Paint()..color = const Color(0xFFD2EBE1);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.06,
          size.height * 0.14,
          size.width * 0.28,
          size.height * 0.22,
        ),
        const Radius.circular(14),
      ),
      park,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.68,
          size.height * 0.56,
          size.width * 0.26,
          size.height * 0.25,
        ),
        const Radius.circular(14),
      ),
      park,
    );

    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, size.height * 0.36),
      Offset(size.width, size.height * 0.54),
      road,
    );
    canvas.drawLine(
      Offset(size.width * 0.42, 0),
      Offset(size.width * 0.60, size.height),
      road,
    );

    final minorRoad = Paint()
      ..color = Colors.white.withValues(alpha: 0.78)
      ..strokeWidth = 5;
    canvas.drawLine(
      Offset(0, size.height * 0.70),
      Offset(size.width, size.height * 0.64),
      minorRoad,
    );
    canvas.drawLine(
      Offset(size.width * 0.18, 0),
      Offset(size.width * 0.24, size.height),
      minorRoad,
    );

    if (showRoute) {
      final route = Paint()
        ..color = HelavioColors.tealDark
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final path = Path()
        ..moveTo(size.width * 0.18, size.height * 0.74)
        ..quadraticBezierTo(
          size.width * 0.44,
          size.height * 0.62,
          size.width * 0.66,
          size.height * 0.34,
        );
      canvas.drawPath(path, route);

      canvas.drawCircle(
        Offset(size.width * 0.66, size.height * 0.34),
        16,
        Paint()..color = HelavioColors.tealDark,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StreetMapPainter oldDelegate) =>
      oldDelegate.showRoute != showRoute;
}

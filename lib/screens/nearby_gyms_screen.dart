import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

// Shows the user's GPS position and the gyms around it.
class NearbyGymsScreen extends StatefulWidget {
  const NearbyGymsScreen({super.key});

  @override
  State<NearbyGymsScreen> createState() => _NearbyGymsScreenState();
}

class _NearbyGymsScreenState extends State<NearbyGymsScreen> {
  LatLng? _me;
  List<_Gym> _gyms = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
        throw 'Run this feature on an Android phone.';
      }
      final position = await _getPosition();
      final me = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() => _me = me);

      final gyms = await _findGyms(me);
      if (!mounted) return;
      setState(() {
        _gyms = gyms;
        if (gyms.isEmpty) _error = 'No gyms found within 5 km.';
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<Position> _getPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw 'Turn on Location (GPS) and try again.';
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw 'Location permission was denied.';
    }
    if (permission == LocationPermission.deniedForever) {
      throw 'Allow location for this app in phone Settings.';
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
  }

  // OpenStreetMap's public Overpass endpoint for nearby gym data.
  Future<List<_Gym>> _findGyms(LatLng me) async {
    final query =
        '''
[out:json][timeout:25];
(
  nwr["amenity"="gym"](around:5000,${me.latitude},${me.longitude});
  nwr["amenity"="fitness_centre"](around:5000,${me.latitude},${me.longitude});
  nwr["leisure"="fitness_centre"](around:5000,${me.latitude},${me.longitude});
  nwr["sport"="fitness"](around:5000,${me.latitude},${me.longitude});
  nwr["sport"="gymnastics"](around:5000,${me.latitude},${me.longitude});
  nwr["shop"="sports"]["sport"](around:5000,${me.latitude},${me.longitude});
);
out center tags;
''';
    final response = await http
        .post(
          Uri.parse('https://overpass-api.de/api/interpreter'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
            'User-Agent': 'LiftIQ/0.1.0 (Android)',
          },
          body: {'data': query},
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      throw 'OpenStreetMap search failed (HTTP ${response.statusCode}).';
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map;
    final elements = data['elements'] as List? ?? const [];
    final gymsById = <String, _Gym>{};

    for (final element in elements) {
      if (element is! Map<String, dynamic>) continue;
      final tags = element['tags'];
      if (tags is! Map<String, dynamic>) continue;
      final coordinates = element['type'] == 'node'
          ? element
          : element['center'];
      if (coordinates is! Map<String, dynamic>) continue;

      final latitude = coordinates['lat'];
      final longitude = coordinates['lon'];
      if (latitude is! num || longitude is! num) continue;

      final point = LatLng(latitude.toDouble(), longitude.toDouble());
      final name = [tags['name'], tags['brand'], tags['operator']]
          .whereType<String>()
          .firstWhere((value) => value.trim().isNotEmpty, orElse: () => 'Gym')
          .trim();
      final address = [
        tags['addr:housenumber'],
        tags['addr:street'],
        tags['addr:city'],
        tags['addr:postcode'],
      ].whereType<String>().where((part) => part.isNotEmpty).join(', ');
      final id = '${element['type']}/${element['id']}';
      gymsById.putIfAbsent(
        id,
        () => _Gym(
          name: name,
          address: address,
          point: point,
          meters: Geolocator.distanceBetween(
            me.latitude,
            me.longitude,
            point.latitude,
            point.longitude,
          ),
        ),
      );
    }

    final gyms = gymsById.values.toList()
      ..sort((first, second) => first.meters.compareTo(second.meters));
    return gyms;
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nearby Gyms'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: Column(
        children: [
          if (_error != null)
            Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
          if (me == null && _error == null)
            const Expanded(child: Center(child: CircularProgressIndicator())),
          if (me != null) ...[
            Expanded(
              child: FlutterMap(
                options: MapOptions(initialCenter: me, initialZoom: 13),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.gym_project',
                    maxNativeZoom: 19,
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: me,
                        width: 42,
                        height: 42,
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.blue,
                          size: 30,
                        ),
                      ),
                      for (final gym in _gyms)
                        Marker(
                          point: gym.point,
                          width: 42,
                          height: 42,
                          child: const Icon(
                            Icons.fitness_center,
                            color: Colors.deepPurple,
                            size: 28,
                          ),
                        ),
                    ],
                  ),
                  SafeArea(
                    child: SimpleAttributionLayer.singleLink(
                      text: '© OpenStreetMap contributors',
                      alignment: Alignment.bottomRight,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  for (final gym in _gyms)
                    ListTile(
                      leading: const Icon(Icons.fitness_center),
                      title: Text(gym.name),
                      subtitle: Text(gym.address),
                      trailing: Text(
                        '${(gym.meters / 1000).toStringAsFixed(1)} km',
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Gym {
  final String name;
  final String address;
  final LatLng point;
  final double meters;

  const _Gym({
    required this.name,
    required this.address,
    required this.point,
    required this.meters,
  });
}

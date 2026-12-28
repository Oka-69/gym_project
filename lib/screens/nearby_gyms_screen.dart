import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

// Shows the user's GPS position and the gyms around it.
class NearbyGymsScreen extends StatefulWidget {
  const NearbyGymsScreen({super.key});

  @override
  State<NearbyGymsScreen> createState() => _NearbyGymsScreenState();
}

class _NearbyGymsScreenState extends State<NearbyGymsScreen> {
  static const _placesKey = String.fromEnvironment('PLACES_API_KEY');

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

  // Google Places API (New), Nearby Search.
  Future<List<_Gym>> _findGyms(LatLng me) async {
    if (_placesKey.isEmpty) throw 'PLACES_API_KEY is missing.';

    final response = await http
        .post(
          Uri.parse('https://places.googleapis.com/v1/places:searchNearby'),
          headers: {
            'Content-Type': 'application/json',
            'X-Goog-Api-Key': _placesKey,
            'X-Goog-FieldMask':
                'places.displayName,places.formattedAddress,places.location',
          },
          body: jsonEncode({
            'includedTypes': ['gym'],
            'maxResultCount': 15,
            'rankPreference': 'DISTANCE',
            'locationRestriction': {
              'circle': {
                'center': {'latitude': me.latitude, 'longitude': me.longitude},
                'radius': 5000.0,
              },
            },
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw 'Places error ${response.statusCode}: ${response.body}';
    }

    final data = jsonDecode(utf8.decode(response.bodyBytes));
    final places = (data['places'] as List?) ?? [];

    return places.map((place) {
      final point = LatLng(
        (place['location']['latitude'] as num).toDouble(),
        (place['location']['longitude'] as num).toDouble(),
      );
      return _Gym(
        name: place['displayName']?['text'] ?? 'Gym',
        address: place['formattedAddress'] ?? '',
        point: point,
        meters: Geolocator.distanceBetween(
          me.latitude,
          me.longitude,
          point.latitude,
          point.longitude,
        ),
      );
    }).toList();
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
              child: GoogleMap(
                initialCameraPosition: CameraPosition(target: me, zoom: 13),
                myLocationEnabled: true,
                markers: {
                  for (var i = 0; i < _gyms.length; i++)
                    Marker(
                      markerId: MarkerId('$i'),
                      position: _gyms[i].point,
                      infoWindow: InfoWindow(title: _gyms[i].name),
                    ),
                },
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

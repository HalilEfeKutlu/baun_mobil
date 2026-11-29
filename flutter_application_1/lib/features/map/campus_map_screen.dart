import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'campus_facility.dart';
import 'campus_location.dart';

class CampusMapScreen extends StatefulWidget {
  const CampusMapScreen({super.key});

  @override
  State<CampusMapScreen> createState() => _CampusMapScreenState();
}

class _CampusMapScreenState extends State<CampusMapScreen> {
  final MapController _mapController = MapController();
  CampusLocation _selected = campusLocations.first;
  String _facilityCategory = 'Fakülteler';

  static const _balikesirCenter = LatLng(39.55, 27.62);

  void _selectLocation(CampusLocation location) {
    setState(() => _selected = location);
    final coordinates = location.coordinates;
    if (coordinates != null) _mapController.move(coordinates, 13);
  }

  Future<void> _call(String phoneNumber) async {
    final phone = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _openDirections(String name, String address) async {
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$name, $address, Balıkesir Üniversitesi',
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  List<CampusLocation> _campusesFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final latitude = data['latitude'];
      final longitude = data['longitude'];
      final coordinates = latitude is num && longitude is num
          ? LatLng(latitude.toDouble(), longitude.toDouble())
          : null;
      return CampusLocation(
        name: data['name'] as String? ?? doc.id,
        address: data['address'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        coordinates: coordinates,
        units: (data['units'] as List<dynamic>? ?? const []).cast<String>(),
      );
    }).toList();
  }

  List<CampusFacility> _facilitiesFromSnapshot(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    return snapshot.docs.map((doc) {
      final data = doc.data();
      final latitude = data['latitude'];
      final longitude = data['longitude'];
      final coordinates = latitude is num && longitude is num
          ? LatLng(latitude.toDouble(), longitude.toDouble())
          : null;
      return CampusFacility(
        name: data['name'] as String? ?? doc.id,
        category: switch (data['category'] as String?) {
          'FakÃ¼lteler' => 'Fakülteler',
          final category? => category,
          _ => 'Hizmetler',
        },
        address: data['address'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        hours: data['hours'] as String?,
        coordinates: coordinates,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      final selectedLocation = campusLocations.firstWhere(
        (location) => location.name == _selected.name,
        orElse: () => campusLocations.first,
      );
      return _buildMap(
        context,
        campusLocations,
        cagisFacilities,
        selectedLocation,
        false,
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('campusLocations')
          .snapshots(),
      builder: (context, campusSnapshot) {
        final remoteCampuses = campusSnapshot.data == null
            ? <CampusLocation>[]
            : _campusesFromSnapshot(campusSnapshot.data!);
        final campuses = remoteCampuses.isEmpty
            ? campusLocations
            : remoteCampuses;

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('campusFacilities')
              .snapshots(),
          builder: (context, facilitySnapshot) {
            final remoteFacilities = facilitySnapshot.data == null
                ? <CampusFacility>[]
                : _facilitiesFromSnapshot(facilitySnapshot.data!);
            final facilities = remoteFacilities.isEmpty
                ? cagisFacilities
                : remoteFacilities;
            final selectedLocation = campuses.firstWhere(
              (location) => location.name == _selected.name,
              orElse: () => campuses.first,
            );
            return _buildMap(
              context,
              campuses,
              facilities,
              selectedLocation,
              campusSnapshot.hasError || facilitySnapshot.hasError,
            );
          },
        );
      },
    );
  }

  Widget _buildMap(
    BuildContext context,
    List<CampusLocation> campuses,
    List<CampusFacility> facilities,
    CampusLocation selectedLocation,
    bool hasConnectionError,
  ) {
    final locationsWithPins = campuses
        .where((location) => location.coordinates != null)
        .toList();

    return Column(
      children: [
        Expanded(
          flex: 6,
          child: FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: _balikesirCenter,
              initialZoom: 8.4,
              minZoom: 7,
              maxZoom: 18,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'flutter_application_1',
              ),
              MarkerLayer(
                markers: [
                  for (final location in locationsWithPins)
                    Marker(
                      point: location.coordinates!,
                      width: 44,
                      height: 48,
                      child: Semantics(
                        label: location.name,
                        button: true,
                        child: IconButton(
                          tooltip: location.name,
                          padding: EdgeInsets.zero,
                          onPressed: () => _selectLocation(location),
                          icon: Icon(
                            Icons.location_on,
                            size: 40,
                            color: selectedLocation.name == location.name
                                ? Theme.of(context).colorScheme.primary
                                : Colors.red.shade700,
                          ),
                        ),
                      ),
                    ),
                  for (final facility in facilities)
                    if (facility.coordinates != null)
                      Marker(
                        point: facility.coordinates!,
                        width: 40,
                        height: 44,
                        child: IconButton(
                          tooltip: facility.name,
                          padding: EdgeInsets.zero,
                          onPressed: () =>
                              _openDirections(facility.name, facility.address),
                          icon: const Icon(
                            Icons.location_on,
                            color: Colors.deepOrange,
                            size: 36,
                          ),
                        ),
                      ),
                ],
              ),
              RichAttributionWidget(
                alignment: AttributionAlignment.bottomRight,
                attributions: [
                  TextSourceAttribution(
                    '© OpenStreetMap katkıda bulunanlar',
                    onTap: () => launchUrl(
                      Uri.parse('https://www.openstreetmap.org/copyright'),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          flex: 5,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              if (hasConnectionError)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Çevrimiçi konumlar yüklenemedi; kayıtlı temel liste gösteriliyor.',
                  ),
                ),
              DropdownButtonFormField<CampusLocation>(
                initialValue: selectedLocation,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Yerleşke seç',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_city_outlined),
                ),
                items: [
                  for (final location in campuses)
                    DropdownMenuItem(
                      value: location,
                      child: Text(
                        location.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (location) {
                  if (location != null) _selectLocation(location);
                },
              ),
              const SizedBox(height: 12),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedLocation.name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (selectedLocation.units.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(selectedLocation.units.join(' • ')),
                      ],
                      const SizedBox(height: 8),
                      Text(selectedLocation.address),
                      const SizedBox(height: 4),
                      TextButton.icon(
                        onPressed: () => _call(selectedLocation.phone),
                        icon: const Icon(Icons.call_outlined),
                        label: Text(selectedLocation.phone),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.tonalIcon(
                          onPressed: () => _openDirections(
                            selectedLocation.name,
                            selectedLocation.address,
                          ),
                          icon: const Icon(Icons.directions_outlined),
                          label: const Text('Yol tarifi'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (selectedLocation.name == campusLocations.first.name) ...[
                const SizedBox(height: 16),
                Text(
                  'Çağış içi noktalar',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final category in const [
                      'Fakülteler',
                      'Hizmetler',
                      'Spor',
                    ])
                      ChoiceChip(
                        label: Text(category),
                        selected: _facilityCategory == category,
                        onSelected: (_) =>
                            setState(() => _facilityCategory = category),
                      ),
                  ],
                ),
                for (final facility in facilities.where(
                  (facility) => facility.category == _facilityCategory,
                ))
                  Card(
                    child: ListTile(
                      leading: Icon(
                        _facilityCategory == 'Fakülteler'
                            ? Icons.school_outlined
                            : _facilityCategory == 'Spor'
                            ? Icons.sports_outlined
                            : Icons.place_outlined,
                      ),
                      title: Text(facility.name),
                      subtitle: Text(
                        [
                          facility.phone,
                          if (facility.hours != null &&
                              facility.hours!.isNotEmpty)
                            facility.hours!,
                        ].join(' • '),
                      ),
                      trailing: const Icon(Icons.directions_outlined),
                      onTap: () =>
                          _openDirections(facility.name, facility.address),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

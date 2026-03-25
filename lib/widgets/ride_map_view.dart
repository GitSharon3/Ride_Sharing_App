import 'dart:math' show cos, sqrt, atan2, pi, sin;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlong;
import 'package:geolocator/geolocator.dart';

// Proper map integration with OpenStreetMap, geolocation, and distance calculation
class RideMapView extends StatefulWidget {
  final MapLocation? pickupLocation;
  final MapLocation? destinationLocation;
  final Function(MapLocation)? onPickupSelected;
  final Function(MapLocation)? onDestinationSelected;
  final bool showRoute;

  const RideMapView({
    super.key,
    this.pickupLocation,
    this.destinationLocation,
    this.onPickupSelected,
    this.onDestinationSelected,
    this.showRoute = false,
  });

  @override
  State<RideMapView> createState() => _RideMapViewState();
}

class _RideMapViewState extends State<RideMapView>
    with SingleTickerProviderStateMixin {
  late final MapController _mapController;
  latlong.LatLng? _currentLocation;
  latlong.LatLng? _pickupLocation;
  latlong.LatLng? _destinationLocation;
  bool _isLoadingLocation = false;
  String _locationError = '';
  
  // Nearby vehicles (simulated for demo)
  final List<VehicleMarker> _nearbyVehicles = [];

  // Default center (Kathmandu)
  final latlong.LatLng _defaultCenter = latlong.LatLng(27.7172, 85.3240);

  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _animationController.repeat(reverse: true);
    
    _initializeNearbyVehicles();
    _getCurrentLocation();
  }

  void _initializeNearbyVehicles() {
    // Generate vehicles around the default center
    final random = Random(42);
    for (int i = 0; i < 5; i++) {
      _nearbyVehicles.add(VehicleMarker(
        id: 'bike_$i',
        location: latlong.LatLng(
          _defaultCenter.latitude + (random.nextDouble() - 0.5) * 0.01,
          _defaultCenter.longitude + (random.nextDouble() - 0.5) * 0.01,
        ),
        type: VehicleType.bike,
      ));
    }
    for (int i = 0; i < 3; i++) {
      _nearbyVehicles.add(VehicleMarker(
        id: 'car_$i',
        location: latlong.LatLng(
          _defaultCenter.latitude + (random.nextDouble() - 0.5) * 0.015,
          _defaultCenter.longitude + (random.nextDouble() - 0.5) * 0.015,
        ),
        type: VehicleType.car,
      ));
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoadingLocation = true;
      _locationError = '';
    });

    try {
      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _locationError = 'Location permission denied';
            _isLoadingLocation = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _locationError = 'Location permission permanently denied';
          _isLoadingLocation = false;
        });
        return;
      }

      // Get current position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentLocation = latlong.LatLng(position.latitude, position.longitude);
        _isLoadingLocation = false;
      });

      // Move map to current location
      _mapController.move(_currentLocation!, 15);
    } catch (e) {
      setState(() {
        _locationError = 'Error getting location: $e';
        _isLoadingLocation = false;
      });
    }
  }

  void _handleMapTap(TapPosition tapPosition, latlong.LatLng location) {
    // If no pickup set, set pickup
    if (_pickupLocation == null) {
      setState(() => _pickupLocation = location);
      widget.onPickupSelected?.call(MapLocation(
        latitude: location.latitude,
        longitude: location.longitude,
        address: 'Selected Location (${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)})',
      ));
    } else if (_destinationLocation == null) {
      // If pickup set but no destination, set destination
      setState(() => _destinationLocation = location);
      widget.onDestinationSelected?.call(MapLocation(
        latitude: location.latitude,
        longitude: location.longitude,
        address: 'Selected Destination (${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)})',
      ));
    } else {
      // Both set, reset and set new pickup
      setState(() {
        _pickupLocation = location;
        _destinationLocation = null;
      });
      widget.onPickupSelected?.call(MapLocation(
        latitude: location.latitude,
        longitude: location.longitude,
        address: 'Selected Location (${location.latitude.toStringAsFixed(4)}, ${location.longitude.toStringAsFixed(4)})',
      ));
      widget.onDestinationSelected?.call(MapLocation(
        latitude: 0,
        longitude: 0,
        address: '',
      ));
    }
  }

  // Calculate distance between two points using Haversine formula
  double _calculateDistance(latlong.LatLng point1, latlong.LatLng point2) {
    const double earthRadius = 6371; // Earth's radius in kilometers
    
    final double lat1Rad = point1.latitude * pi / 180;
    final double lat2Rad = point2.latitude * pi / 180;
    final double deltaLat = (point2.latitude - point1.latitude) * pi / 180;
    final double deltaLng = (point2.longitude - point1.longitude) * pi / 180;

    final double a = (sin(deltaLat / 2) * sin(deltaLat / 2)) +
        (cos(lat1Rad) * cos(lat2Rad) * sin(deltaLng / 2) * sin(deltaLng / 2));
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }

  double get distanceKm {
    if (_pickupLocation == null || _destinationLocation == null) return 0;
    return _calculateDistance(_pickupLocation!, _destinationLocation!);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          // Flutter Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _defaultCenter,
              initialZoom: 14,
              onTap: _handleMapTap,
            ),
            children: [
              // OpenStreetMap Tile Layer
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.rideshare.app',
                maxZoom: 19,
              ),
              
              // Route Polyline (if both points selected)
              if (_pickupLocation != null && _destinationLocation != null)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: [_pickupLocation!, _destinationLocation!],
                      strokeWidth: 4,
                      color: colorScheme.primary,
                    ),
                  ],
                ),
              
              // Nearby vehicle markers
              MarkerLayer(
                markers: _nearbyVehicles.map((vehicle) {
                  return Marker(
                    point: vehicle.location,
                    width: 40,
                    height: 40,
                    child: _VehicleMarkerWidget(
                      vehicle: vehicle,
                      animation: _animationController,
                    ),
                  );
                }).toList(),
              ),
              
              // Current location marker
              if (_currentLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentLocation!,
                      width: 40,
                      height: 40,
                      child: _CurrentLocationMarker(animation: _animationController),
                    ),
                  ],
                ),
              
              // Pickup location marker
              if (_pickupLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _pickupLocation!,
                      width: 50,
                      height: 60,
                      child: _LocationMarker(
                        label: 'Pickup',
                        color: colorScheme.primary,
                        icon: Icons.my_location,
                      ),
                    ),
                  ],
                ),
              
              // Destination marker
              if (_destinationLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _destinationLocation!,
                      width: 50,
                      height: 60,
                      child: _LocationMarker(
                        label: 'Destination',
                        color: colorScheme.error,
                        icon: Icons.location_on,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          
          // Top controls
          Positioned(
            top: 16,
            right: 16,
            child: Column(
              children: [
                // My location button
                _MapControlButton(
                  icon: Icons.my_location,
                  onTap: _isLoadingLocation ? null : _getCurrentLocation,
                  colorScheme: colorScheme,
                  isLoading: _isLoadingLocation,
                ),
                const SizedBox(height: 8),
                // Zoom in
                _MapControlButton(
                  icon: Icons.add,
                  onTap: () {
                    final currentZoom = _mapController.camera.zoom;
                    _mapController.move(_mapController.camera.center, currentZoom + 1);
                  },
                  colorScheme: colorScheme,
                ),
                const SizedBox(height: 8),
                // Zoom out
                _MapControlButton(
                  icon: Icons.remove,
                  onTap: () {
                    final currentZoom = _mapController.camera.zoom;
                    _mapController.move(_mapController.camera.center, currentZoom - 1);
                  },
                  colorScheme: colorScheme,
                ),
              ],
            ),
          ),

          // Search overlay
          Positioned(
            top: 16,
            left: 16,
            right: 80,
            child: _SearchBar(
              onSearch: (query) {
                // For demo, center on default location when searching
                _mapController.move(_defaultCenter, 15);
              },
              colorScheme: colorScheme,
            ),
          ),
          
          // Bottom info panel
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Distance info card
                if (_pickupLocation != null && _destinationLocation != null)
                  _DistanceInfoCard(
                    distance: distanceKm,
                    colorScheme: colorScheme,
                    onClear: () {
                      setState(() {
                        _pickupLocation = null;
                        _destinationLocation = null;
                      });
                    },
                  ),
                
                // Location status card
                if (_pickupLocation == null || _destinationLocation == null)
                  _LocationStatusCard(
                    pickupSet: _pickupLocation != null,
                    destinationSet: _destinationLocation != null,
                    colorScheme: colorScheme,
                  ),
                
                if (_locationError.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: colorScheme.error, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _locationError,
                            style: TextStyle(color: colorScheme.onErrorContainer, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Data models
class MapLocation {
  final double latitude;
  final double longitude;
  final String address;

  MapLocation({
    required this.latitude,
    required this.longitude,
    required this.address,
  });
}

class VehicleMarker {
  final String id;
  final latlong.LatLng location;
  final VehicleType type;

  VehicleMarker({
    required this.id,
    required this.location,
    required this.type,
  });
}

enum VehicleType { bike, car }

// Vehicle marker widget with animation
class _VehicleMarkerWidget extends StatelessWidget {
  final VehicleMarker vehicle;
  final AnimationController animation;

  const _VehicleMarkerWidget({
    required this.vehicle,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    final color = vehicle.type == VehicleType.bike ? Colors.orange : Colors.blue;
    final icon = vehicle.type == VehicleType.bike ? Icons.motorcycle : Icons.directions_car;

    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, animation.value * -5),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
        );
      },
    );
  }
}

// Current location marker with pulse animation
class _CurrentLocationMarker extends StatelessWidget {
  final AnimationController animation;

  const _CurrentLocationMarker({required this.animation});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Pulse ring
            Container(
              width: 30 + (animation.value * 10),
              height: 30 + (animation.value * 10),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.3 - (animation.value * 0.2)),
                shape: BoxShape.circle,
              ),
            ),
            // Center dot
            Container(
              width: 16,
              height: 16,
              decoration: const BoxDecoration(
                color: Colors.blue,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue,
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// Location marker (pickup/destination)
class _LocationMarker extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _LocationMarker({
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Icon(icon, color: color, size: 36),
      ],
    );
  }
}

// Map control button
class _MapControlButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final ColorScheme colorScheme;
  final bool isLoading;

  const _MapControlButton({
    required this.icon,
    required this.onTap,
    required this.colorScheme,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(12),
      color: colorScheme.surface,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          child: isLoading
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.primary,
                  ),
                )
              : Icon(icon, color: colorScheme.onSurface, size: 22),
        ),
      ),
    );
  }
}

// Search bar
class _SearchBar extends StatelessWidget {
  final Function(String) onSearch;
  final ColorScheme colorScheme;

  const _SearchBar({
    required this.onSearch,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Search location...',
          prefixIcon: Icon(Icons.search, color: colorScheme.onSurfaceVariant),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          suffixIcon: IconButton(
            icon: Icon(Icons.clear, color: colorScheme.onSurfaceVariant, size: 20),
            onPressed: () {},
          ),
        ),
        onSubmitted: onSearch,
      ),
    );
  }
}

// Distance info card
class _DistanceInfoCard extends StatelessWidget {
  final double distance;
  final ColorScheme colorScheme;
  final VoidCallback onClear;

  const _DistanceInfoCard({
    required this.distance,
    required this.colorScheme,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.route, color: colorScheme.primary, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Distance',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                Text(
                  '${distance.toStringAsFixed(1)} km',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClear,
            icon: Icon(Icons.clear, color: colorScheme.error),
            tooltip: 'Clear selection',
          ),
        ],
      ),
    );
  }
}

// Location status card
class _LocationStatusCard extends StatelessWidget {
  final bool pickupSet;
  final bool destinationSet;
  final ColorScheme colorScheme;

  const _LocationStatusCard({
    required this.pickupSet,
    required this.destinationSet,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.touch_app,
            color: colorScheme.primary,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              pickupSet
                  ? 'Tap on map to set destination'
                  : 'Tap on map to set pickup location',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'Live',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Simple Random class for demo
class Random {
  final int _seed;
  int _state;

  Random(int seed) : _seed = seed, _state = seed;

  double nextDouble() {
    _state = (_state * 1103515245 + 12345) & 0x7fffffff;
    return _state / 0x7fffffff;
  }
}

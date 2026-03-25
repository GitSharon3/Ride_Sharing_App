import 'dart:math' show sin, cos, sqrt, atan2, pi;

// Location search service with autocomplete for Kathmandu area
class LocationSearchService {
  // Demo locations in Kathmandu area
  static final List<LocationSuggestion> _kathmanduLocations = [
    LocationSuggestion(
      name: 'Kathmandu Durbar Square',
      address: 'Basantapur, Kathmandu',
      latitude: 27.7045,
      longitude: 85.3076,
    ),
    LocationSuggestion(
      name: 'Thamel',
      address: 'Thamel, Kathmandu',
      latitude: 27.7154,
      longitude: 85.3103,
    ),
    LocationSuggestion(
      name: 'Patan Durbar Square',
      address: 'Lalitpur, Kathmandu',
      latitude: 27.6733,
      longitude: 85.3252,
    ),
    LocationSuggestion(
      name: 'Boudhanath Stupa',
      address: 'Boudha, Kathmandu',
      latitude: 27.7215,
      longitude: 85.3610,
    ),
    LocationSuggestion(
      name: 'Swayambhunath Temple',
      address: 'Swayambhu, Kathmandu',
      latitude: 27.7149,
      longitude: 85.2904,
    ),
    LocationSuggestion(
      name: 'Pashupatinath Temple',
      address: 'Gaushala, Kathmandu',
      latitude: 27.7105,
      longitude: 85.3488,
    ),
    LocationSuggestion(
      name: 'Tribhuvan International Airport',
      address: 'Kathmandu Airport, Kathmandu',
      latitude: 27.6986,
      longitude: 85.2941,
    ),
    LocationSuggestion(
      name: 'Ratnapark',
      address: 'Ratnapark, Kathmandu',
      latitude: 27.7058,
      longitude: 85.3155,
    ),
    LocationSuggestion(
      name: 'New Baneshwor',
      address: 'Baneshwor, Kathmandu',
      latitude: 27.6896,
      longitude: 85.3423,
    ),
    LocationSuggestion(
      name: 'Lazimpat',
      address: 'Lazimpat, Kathmandu',
      latitude: 27.7217,
      longitude: 85.3196,
    ),
    LocationSuggestion(
      name: 'Baluwatar',
      address: 'Baluwatar, Kathmandu',
      latitude: 27.7295,
      longitude: 85.3280,
    ),
    LocationSuggestion(
      name: 'Maharajgunj',
      address: 'Maharajgunj, Kathmandu',
      latitude: 27.7332,
      longitude: 85.3288,
    ),
    LocationSuggestion(
      name: 'Chabahil',
      address: 'Chabahil, Kathmandu',
      latitude: 27.7213,
      longitude: 85.3480,
    ),
    LocationSuggestion(
      name: 'Koteshwor',
      address: 'Koteshwor, Kathmandu',
      latitude: 27.6792,
      longitude: 85.3491,
    ),
    LocationSuggestion(
      name: 'Lalitpur City Office',
      address: 'Pulchowk, Lalitpur',
      latitude: 27.6823,
      longitude: 85.3188,
    ),
    LocationSuggestion(
      name: 'Kumaripati',
      address: 'Kumaripati, Lalitpur',
      latitude: 27.6781,
      longitude: 85.3236,
    ),
    LocationSuggestion(
      name: 'Satdobato',
      address: 'Satdobato, Lalitpur',
      latitude: 27.6645,
      longitude: 85.3258,
    ),
    LocationSuggestion(
      name: 'Bhaktapur Durbar Square',
      address: 'Bhaktapur',
      latitude: 27.6721,
      longitude: 85.4280,
    ),
    LocationSuggestion(
      name: 'Nagarkot',
      address: 'Nagarkot, Bhaktapur',
      latitude: 27.7179,
      longitude: 85.5176,
    ),
    LocationSuggestion(
      name: 'Durbarmarg',
      address: 'Durbarmarg, Kathmandu',
      latitude: 27.7138,
      longitude: 85.3174,
    ),
    LocationSuggestion(
      name: 'Maitighar Mandala',
      address: 'Maitighar, Kathmandu',
      latitude: 27.6951,
      longitude: 85.3221,
    ),
    LocationSuggestion(
      name: 'Singha Durbar',
      address: 'Singha Durbar, Kathmandu',
      latitude: 27.6982,
      longitude: 85.3310,
    ),
    LocationSuggestion(
      name: 'TU Central Campus',
      address: 'Kirtipur, Kathmandu',
      latitude: 27.6819,
      longitude: 85.2884,
    ),
    LocationSuggestion(
      name: 'Teaching Hospital',
      address: 'Maharajgunj, Kathmandu',
      latitude: 27.7358,
      longitude: 85.3305,
    ),
    LocationSuggestion(
      name: 'Norvic Hospital',
      address: 'Thapathali, Kathmandu',
      latitude: 27.6943,
      longitude: 85.3210,
    ),
    LocationSuggestion(
      name: 'Civil Mall',
      address: 'Sundhara, Kathmandu',
      latitude: 27.6981,
      longitude: 85.3144,
    ),
    LocationSuggestion(
      name: 'City Center',
      address: 'Kamalpokhari, Kathmandu',
      latitude: 27.7089,
      longitude: 85.3258,
    ),
    LocationSuggestion(
      name: 'Labim Mall',
      address: 'Pulchowk, Lalitpur',
      latitude: 27.6813,
      longitude: 85.3169,
    ),
    LocationSuggestion(
      name: 'Patan Hospital',
      address: 'Patan, Lalitpur',
      latitude: 27.6687,
      longitude: 85.3253,
    ),
  ];

  // Search for locations based on query
  static List<LocationSuggestion> search(String query) {
    if (query.isEmpty) return [];
    
    final lowerQuery = query.toLowerCase();
    return _kathmanduLocations
        .where((loc) => 
            loc.name.toLowerCase().contains(lowerQuery) ||
            loc.address.toLowerCase().contains(lowerQuery))
        .toList();
  }

  // Get all locations
  static List<LocationSuggestion> getAll() => List.unmodifiable(_kathmanduLocations);

  // Calculate distance from a reference point
  static List<LocationSuggestion> searchNearby(
    String query, 
    double lat, 
    double lng, {
    double maxDistance = 50,
  }) {
    final results = search(query);
    return results.map((loc) {
      final distance = _calculateDistance(lat, lng, loc.latitude, loc.longitude);
      return loc.copyWith(distance: distance);
    }).where((loc) => loc.distance <= maxDistance).toList()
      ..sort((a, b) => a.distance.compareTo(b.distance));
  }

  static double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const double earthRadius = 6371;
    final lat1Rad = lat1 * pi / 180;
    final lat2Rad = lat2 * pi / 180;
    final deltaLat = (lat2 - lat1) * pi / 180;
    final deltaLng = (lng2 - lng1) * pi / 180;

    final a = sin(deltaLat / 2) * sin(deltaLat / 2) +
        cos(lat1Rad) * cos(lat2Rad) * sin(deltaLng / 2) * sin(deltaLng / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }
}

class LocationSuggestion {
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final double distance;

  LocationSuggestion({
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.distance = 0,
  });

  LocationSuggestion copyWith({
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    double? distance,
  }) {
    return LocationSuggestion(
      name: name ?? this.name,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      distance: distance ?? this.distance,
    );
  }

  String get displayName => name;
  String get fullAddress => address;
}

import 'dart:math' show sin, cos, sqrt, atan2, pi;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/mode_provider.dart';
import '../services/location_search_service.dart';
import '../widgets/side_navbar.dart';
import '../widgets/hero_section.dart';
import '../widgets/vehicle_selector.dart';
import '../widgets/ride_map_view.dart';

// Main home page with mode switching
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final modeProvider = context.watch<ModeProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          modeProvider.isPassengerMode ? 'Find a Ride' : 'Driver Dashboard',
        ),
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      drawer: const SideNavbar(),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.1),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          );
        },
        child: modeProvider.isPassengerMode
            ? const _PassengerView(key: ValueKey('passenger'))
            : const _DriverView(key: ValueKey('driver')),
      ),
    );
  }
}

// Passenger mode UI with map integration
class _PassengerView extends StatefulWidget {
  const _PassengerView({super.key});

  @override
  State<_PassengerView> createState() => _PassengerViewState();
}

class _PassengerViewState extends State<_PassengerView> 
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  VehicleOption? _selectedVehicle;
  MapLocation? _pickupLocation;
  MapLocation? _destinationLocation;
  double _distanceKm = 0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _onVehicleSelected(VehicleOption vehicle) {
    setState(() => _selectedVehicle = vehicle);
  }

  void _onPickupSelected(MapLocation location) {
    setState(() => _pickupLocation = location);
    _updateDistance();
  }

  void _onDestinationSelected(MapLocation location) {
    setState(() => _destinationLocation = location);
    _updateDistance();
  }

  void _updateDistance() {
    if (_pickupLocation != null && _destinationLocation != null) {
      // Calculate distance using Haversine formula
      const double earthRadius = 6371;
      final lat1 = _pickupLocation!.latitude * pi / 180;
      final lat2 = _destinationLocation!.latitude * pi / 180;
      final deltaLat = (_destinationLocation!.latitude - _pickupLocation!.latitude) * pi / 180;
      final deltaLng = (_destinationLocation!.longitude - _pickupLocation!.longitude) * pi / 180;

      final a = sin(deltaLat / 2) * sin(deltaLat / 2) +
          cos(lat1) * cos(lat2) * sin(deltaLng / 2) * sin(deltaLng / 2);
      final c = 2 * atan2(sqrt(a), sqrt(1 - a));
      
      setState(() {
        _distanceKm = earthRadius * c;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return CustomScrollView(
      slivers: [
        // Hero section
        SliverToBoxAdapter(
          child: FadeTransition(
            opacity: _animationController,
            child: const HeroSection(),
          ),
        ),

        // Map view
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: SizedBox(
              height: 320,
              child: RideMapView(
                onPickupSelected: _onPickupSelected,
                onDestinationSelected: _onDestinationSelected,
              ),
            ),
          ),
        ),

        // Location inputs
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_searching, 
                            color: colorScheme.primary, size: 24),
                        const SizedBox(width: 12),
                        Text(
                          'Your Trip',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Pickup location with autocomplete
                    _AutocompleteLocationInput(
                      icon: Icons.my_location,
                      iconColor: colorScheme.primary,
                      label: 'Pickup Location',
                      hint: 'Enter pickup location',
                      onLocationSelected: (suggestion) {
                        _onPickupSelected(MapLocation(
                          latitude: suggestion.latitude,
                          longitude: suggestion.longitude,
                          address: '${suggestion.name}, ${suggestion.address}',
                        ));
                      },
                    ),
                    const SizedBox(height: 12),
                    // Connector line
                    Padding(
                      padding: const EdgeInsets.only(left: 20),
                      child: Container(
                        width: 2,
                        height: 24,
                        color: colorScheme.outlineVariant.withOpacity(0.5),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Destination with autocomplete
                    _AutocompleteLocationInput(
                      icon: Icons.location_on,
                      iconColor: colorScheme.error,
                      label: 'Destination',
                      hint: 'Enter destination',
                      onLocationSelected: (suggestion) {
                        _onDestinationSelected(MapLocation(
                          latitude: suggestion.latitude,
                          longitude: suggestion.longitude,
                          address: '${suggestion.name}, ${suggestion.address}',
                        ));
                      },
                    ),
                    if (_distanceKm > 0) ...[
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.route, color: colorScheme.primary, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            'Distance: ${_distanceKm.toStringAsFixed(1)} km',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),

        // Vehicle selector
        SliverToBoxAdapter(
          child: VehicleSelector(
            onVehicleSelected: _onVehicleSelected,
          ),
        ),

        // Price estimate & CTA
        SliverToBoxAdapter(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _selectedVehicle != null
                ? Padding(
                    key: ValueKey(_selectedVehicle!.label),
                    padding: const EdgeInsets.all(24),
                    child: _buildPriceEstimateCard(context, _selectedVehicle!, _distanceKm),
                  )
                : const SizedBox.shrink(),
          ),
        ),

        const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
      ],
    );
  }

  Widget _buildPriceEstimateCard(BuildContext context, VehicleOption vehicle, double distance) {
    final colorScheme = Theme.of(context).colorScheme;
    final estimatedPrice = distance > 0 
        ? vehicle.calculatePrice(distance) 
        : vehicle.basePrice;
    final displayDistance = distance > 0 ? distance : 5.2;

    return Card(
      elevation: 4,
      shadowColor: vehicle.color.withOpacity(0.3),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              vehicle.color.withOpacity(0.05),
              colorScheme.surface,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Price estimate
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Estimated Price',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rs.${estimatedPrice.toInt()}',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: vehicle.color,
                          ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: vehicle.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: vehicle.color.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(vehicle.icon, color: vehicle.color, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        vehicle.label,
                        style: TextStyle(
                          color: vehicle.color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            // Trip details
            Row(
              children: [
                _TripDetail(
                  icon: Icons.route,
                  value: '${displayDistance.toStringAsFixed(1)} km',
                  label: 'Distance',
                ),
                const SizedBox(width: 24),
                _TripDetail(
                  icon: Icons.schedule,
                  value: vehicle.estimatedTime,
                  label: 'Est. time',
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Book button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.local_taxi),
                label: const Text('Book Now'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: vehicle.color,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Driver mode UI
class _DriverView extends StatelessWidget {
  const _DriverView({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Driver status card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    // Animated status indicator
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.local_taxi,
                        size: 60,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'You are currently offline',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Go online to start accepting ride requests in your area.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),
                    // Go online button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.radio_button_checked),
                        label: const Text('GO ONLINE'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Stats row
            Row(
              children: [
                _StatCard(
                  icon: Icons.star,
                  label: 'Rating',
                  value: '4.9',
                  color: Colors.amber,
                ),
                const SizedBox(width: 12),
                _StatCard(
                  icon: Icons.check_circle,
                  label: 'Trips',
                  value: '1,234',
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 12),
                _StatCard(
                  icon: Icons.attach_money,
                  label: 'Earnings',
                  value: '\$2.5k',
                  color: Colors.green,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Driver stat card widget
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                value,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Autocomplete location input widget
class _AutocompleteLocationInput extends StatefulWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String hint;
  final Function(LocationSuggestion) onLocationSelected;

  const _AutocompleteLocationInput({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.hint,
    required this.onLocationSelected,
  });

  @override
  State<_AutocompleteLocationInput> createState() => _AutocompleteLocationInputState();
}

class _AutocompleteLocationInputState extends State<_AutocompleteLocationInput> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  List<LocationSuggestion> _suggestions = [];
  bool _showSuggestions = false;
  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    _removeOverlay();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (!_focusNode.hasFocus) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) {
          setState(() => _showSuggestions = false);
          _removeOverlay();
        }
      });
    }
  }

  void _onTextChanged(String value) {
    if (value.isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
      _removeOverlay();
      return;
    }

    final results = LocationSearchService.search(value);
    setState(() {
      _suggestions = results.take(5).toList();
      _showSuggestions = _suggestions.isNotEmpty;
    });

    if (_suggestions.isNotEmpty) {
      _showOverlay();
    } else {
      _removeOverlay();
    }
  }

  void _showOverlay() {
    _removeOverlay();
    
    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox;
    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        left: position.dx,
        top: position.dy + size.height + 4,
        width: size.width,
        child: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(12),
          color: Theme.of(context).colorScheme.surface,
          child: Container(
            constraints: const BoxConstraints(maxHeight: 250),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant.withOpacity(0.5),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: _suggestions.length,
                separatorBuilder: (_, __) => Divider(
                  height: 1,
                  color: Theme.of(context).colorScheme.outlineVariant.withOpacity(0.3),
                ),
                itemBuilder: (context, index) {
                  final suggestion = _suggestions[index];
                  return _SuggestionTile(
                    suggestion: suggestion,
                    onTap: () {
                      _controller.text = suggestion.name;
                      widget.onLocationSelected(suggestion);
                      setState(() {
                        _showSuggestions = false;
                        _suggestions = [];
                      });
                      _removeOverlay();
                      _focusNode.unfocus();
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return CompositedTransformTarget(
      link: LayerLink(),
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        onChanged: _onTextChanged,
        decoration: InputDecoration(
          prefixIcon: Icon(widget.icon, color: widget.iconColor),
          hintText: widget.hint,
          labelText: widget.label,
          filled: true,
          fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.5),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: widget.iconColor.withOpacity(0.5),
              width: 2,
            ),
          ),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear, size: 18, color: colorScheme.onSurfaceVariant),
                  onPressed: () {
                    _controller.clear();
                    setState(() {
                      _suggestions = [];
                      _showSuggestions = false;
                    });
                    _removeOverlay();
                  },
                )
              : null,
        ),
      ),
    );
  }
}

// Suggestion list tile
class _SuggestionTile extends StatelessWidget {
  final LocationSuggestion suggestion;
  final VoidCallback onTap;

  const _SuggestionTile({
    required this.suggestion,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(Icons.location_on_outlined, 
                color: colorScheme.primary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    suggestion.name,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    suggestion.address,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Trip detail widget
class _TripDetail extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _TripDetail({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(icon, size: 20, color: colorScheme.primary),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ],
    );
  }
}

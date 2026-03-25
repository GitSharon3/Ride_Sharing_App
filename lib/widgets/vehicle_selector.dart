import 'package:flutter/material.dart';

// Vehicle selector with animated selection cards and pricing
class VehicleSelector extends StatefulWidget {
  final Function(VehicleOption selectedVehicle)? onVehicleSelected;
  
  const VehicleSelector({super.key, this.onVehicleSelected});

  @override
  State<VehicleSelector> createState() => _VehicleSelectorState();
}

class _VehicleSelectorState extends State<VehicleSelector> 
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _animationController;
  late List<Animation<double>> _scaleAnimations;

  final List<VehicleOption> _vehicles = const [
    VehicleOption(
      icon: Icons.motorcycle,
      label: 'Bike',
      description: 'Fast & affordable',
      color: Colors.orange,
      basePrice: 30,
      pricePerKm: 8,
      estimatedTime: '10-15 min',
      features: ['No traffic', 'Eco-friendly', 'Helmet included'],
    ),
    VehicleOption(
      icon: Icons.directions_car,
      label: 'Car',
      description: 'Comfortable ride',
      color: Colors.blue,
      basePrice: 60,
      pricePerKm: 15,
      estimatedTime: '15-25 min',
      features: ['AC included', '4 seats', 'Luggage space'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _scaleAnimations = List.generate(
      _vehicles.length,
      (index) => Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: Interval(index * 0.1, 1.0, curve: Curves.easeOutBack),
        ),
      ),
    );
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _selectVehicle(int index) {
    setState(() => _selectedIndex = index);
    widget.onVehicleSelected?.call(_vehicles[index]);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selectedVehicle = _vehicles[_selectedIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header with animation
        FadeTransition(
          opacity: _animationController,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.local_taxi,
                    color: colorScheme.onPrimaryContainer,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Choose Your Ride',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
        ),
        
        // Vehicle cards with staggered animation
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: List.generate(
              _vehicles.length,
              (index) => Expanded(
                child: AnimatedBuilder(
                  animation: _scaleAnimations[index],
                  builder: (context, child) => Transform.scale(
                    scale: _scaleAnimations[index].value,
                    child: _VehicleCard(
                      vehicle: _vehicles[index],
                      isSelected: _selectedIndex == index,
                      onTap: () => _selectVehicle(index),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        
        const SizedBox(height: 20),
        
        // Price and details panel
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (child, animation) {
            return SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.3),
                end: Offset.zero,
              ).animate(animation),
              child: FadeTransition(
                opacity: animation,
                child: child,
              ),
            );
          },
          child: _PriceDetailsPanel(
            key: ValueKey(_selectedIndex),
            vehicle: selectedVehicle,
            colorScheme: colorScheme,
          ),
        ),
      ],
    );
  }
}

// Public vehicle data model for external use
class VehicleOption {
  final IconData icon;
  final String label;
  final String description;
  final Color color;
  final double basePrice;
  final double pricePerKm;
  final String estimatedTime;
  final List<String> features;

  const VehicleOption({
    required this.icon,
    required this.label,
    required this.description,
    required this.color,
    required this.basePrice,
    required this.pricePerKm,
    required this.estimatedTime,
    required this.features,
  });

  // Calculate estimated price based on distance
  double calculatePrice(double distanceKm) {
    return basePrice + (pricePerKm * distanceKm);
  }
}

// Animated vehicle selection card
class _VehicleCard extends StatefulWidget {
  final VehicleOption vehicle;
  final bool isSelected;
  final VoidCallback onTap;

  const _VehicleCard({
    required this.vehicle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_VehicleCard> createState() => _VehicleCardState();
}

class _VehicleCardState extends State<_VehicleCard> 
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );
    
    if (widget.isSelected) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(_VehicleCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected && !oldWidget.isSelected) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isSelected && oldWidget.isSelected) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) => Transform.scale(
        scale: widget.isSelected ? _pulseAnimation.value : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          child: Material(
            elevation: widget.isSelected ? 8 : 2,
            shadowColor: widget.isSelected 
                ? widget.vehicle.color.withOpacity(0.4) 
                : Colors.transparent,
            color: widget.isSelected 
                ? widget.vehicle.color.withOpacity(0.1) 
                : colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onTap,
              splashColor: widget.vehicle.color.withOpacity(0.2),
              highlightColor: widget.vehicle.color.withOpacity(0.1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOutCubic,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: widget.isSelected 
                        ? widget.vehicle.color 
                        : colorScheme.outlineVariant.withOpacity(0.5),
                    width: widget.isSelected ? 3 : 1,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animated icon container with rotation
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 400),
                      tween: Tween(begin: 0, end: widget.isSelected ? 1 : 0),
                      builder: (context, value, child) {
                        return Transform.rotate(
                          angle: value * 0.1,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: widget.isSelected
                                  ? LinearGradient(
                                      colors: [
                                        widget.vehicle.color,
                                        widget.vehicle.color.withOpacity(0.7),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    )
                                  : null,
                              color: widget.isSelected 
                                  ? null 
                                  : colorScheme.onSurfaceVariant.withOpacity(0.1),
                              shape: BoxShape.circle,
                              boxShadow: widget.isSelected
                                  ? [
                                      BoxShadow(
                                        color: widget.vehicle.color.withOpacity(0.4),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Icon(
                              widget.vehicle.icon,
                              color: widget.isSelected 
                                  ? Colors.white 
                                  : colorScheme.onSurfaceVariant,
                              size: 32,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    // Vehicle label
                    Text(
                      widget.vehicle.label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: widget.isSelected 
                                ? FontWeight.bold 
                                : FontWeight.w500,
                            color: widget.isSelected 
                                ? widget.vehicle.color 
                                : colorScheme.onSurface,
                          ),
                    ),
                    const SizedBox(height: 6),
                    // Description
                    Text(
                      widget.vehicle.description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    // Starting price badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: widget.isSelected
                            ? widget.vehicle.color.withOpacity(0.15)
                            : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'From Rs.${widget.vehicle.basePrice.toInt()}',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: widget.isSelected
                                  ? widget.vehicle.color
                                  : colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Price details panel showing comprehensive info
class _PriceDetailsPanel extends StatelessWidget {
  final VehicleOption vehicle;
  final ColorScheme colorScheme;

  const _PriceDetailsPanel({
    super.key,
    required this.vehicle,
    required this.colorScheme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            vehicle.color.withOpacity(0.05),
            colorScheme.surface,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: vehicle.color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Price breakdown header
          Row(
            children: [
              Icon(
                Icons.account_balance_wallet,
                color: vehicle.color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Price Breakdown',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          
          // Price details
          _PriceRow(
            label: 'Base fare',
            value: 'Rs.${vehicle.basePrice.toInt()}',
            icon: Icons.flag,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          _PriceRow(
            label: 'Per km',
            value: 'Rs.${vehicle.pricePerKm.toInt()}',
            icon: Icons.route,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          _PriceRow(
            label: 'Est. time',
            value: vehicle.estimatedTime,
            icon: Icons.schedule,
            color: colorScheme.onSurfaceVariant,
          ),
          
          const Divider(height: 24),
          
          // Features
          Text(
            'Features included:',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: vehicle.features.map((feature) {
              return Chip(
                avatar: Icon(
                  Icons.check_circle,
                  color: vehicle.color,
                  size: 18,
                ),
                label: Text(
                  feature,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                backgroundColor: vehicle.color.withOpacity(0.1),
                side: BorderSide.none,
                padding: const EdgeInsets.symmetric(horizontal: 4),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// Helper widget for price rows
class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _PriceRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
        ),
        const Spacer(),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

// Enum for app modes
enum AppMode { passenger, driver }

// Provider for managing passenger/driver mode state
class ModeProvider extends ChangeNotifier {
  AppMode _currentMode = AppMode.passenger;

  AppMode get currentMode => _currentMode;

  bool get isPassengerMode => _currentMode == AppMode.passenger;
  bool get isDriverMode => _currentMode == AppMode.driver;

  // Switch to passenger mode
  void setPassengerMode() {
    _currentMode = AppMode.passenger;
    notifyListeners();
  }

  // Switch to driver mode
  void setDriverMode() {
    _currentMode = AppMode.driver;
    notifyListeners();
  }

  // Toggle between modes
  void toggleMode() {
    _currentMode = _currentMode == AppMode.passenger ? AppMode.driver : AppMode.passenger;
    notifyListeners();
  }
}

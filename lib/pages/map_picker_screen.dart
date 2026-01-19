import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapLocationPickerScreen extends StatefulWidget {
  final LatLng? initialLocation;

  const MapLocationPickerScreen({Key? key, this.initialLocation})
    : super(key: key);

  @override
  _MapLocationPickerScreenState createState() =>
      _MapLocationPickerScreenState();
}

class _MapLocationPickerScreenState extends State<MapLocationPickerScreen> {
  final MapController _mapController = MapController();
  LatLng? _selectedLocation;
  bool _isLoading = true;
  double _zoomLevel = 15.0;

  // Default location if GPS fails
  LatLng? _defaultLocation; // San Francisco
  LatLng? _initialCenter;

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    try {
      // Get current location using your Functions().getLocation()
      LatLng currentLocation = await Functions().getLocation();

      setState(() {
        _selectedLocation = widget.initialLocation ?? currentLocation;
        _initialCenter = _selectedLocation!;
        _isLoading = false;
      });
    } catch (e) {
      print("Error getting location: $e");
      setState(() {
        _selectedLocation = widget.initialLocation ?? _defaultLocation;
        _initialCenter = _selectedLocation!;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'SELECT FIRE LOCATION',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        backgroundColor: Colors.red[800],
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.my_location),
            tooltip: 'Go to my location',
            onPressed: _goToMyLocation,
          ),
        ],
      ),
      body: _selectedLocation == null
          ? Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                // MAP
                _buildMap(),

                // LOADING OVERLAY
                if (_isLoading) _buildLoadingOverlay(),

                // LOCATION MARKER
                if (_selectedLocation != null && !_isLoading)
                  _buildLocationMarker(),

                // CONTROLS OVERLAY
                _buildControlsOverlay(),

                // BOTTOM ACTION BAR
                _buildActionBar(),
              ],
            ),
    );
  }

  // In your _buildMap() method, add a MarkerLayer:
  Widget _buildMap() {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _initialCenter!,
        initialZoom: _zoomLevel,
        minZoom: 5,
        maxZoom: 18,
        onTap: (tapPosition, latlng) {
          _onMapTap(latlng);
        },
        onPositionChanged: (position, hasGesture) {
          if (hasGesture) {
            setState(() {
              _selectedLocation = position.center;
              _zoomLevel = position.zoom;
            });
          }
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.example.fire_emergency_app',
          subdomains: const ['a', 'b', 'c'],
        ),

        // User location marker
        if (_defaultLocation != null && !_isLoading)
          MarkerLayer(
            markers: [
              Marker(
                point: _defaultLocation!,
                width: 30,
                height: 30,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.blue.withOpacity(0.3),
                  ),
                  child: Center(
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.blue,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black54,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 20),
            Text(
              'Getting your location...',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationMarker() {
    return Center(
      child: IgnorePointer(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Crosshair
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.red, width: 2),
              ),
              child: Icon(Icons.location_pin, color: Colors.red, size: 40),
            ),
            // Pin point
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsOverlay() {
    return Positioned(
      bottom: 100,
      right: 16,
      child: Column(
        children: [
          // Zoom In
          FloatingActionButton.small(
            heroTag: 'zoom_in',
            onPressed: () {
              _mapController.move(
                _mapController.camera.center,
                _mapController.camera.zoom + 1,
              );
              setState(() {
                _zoomLevel = _mapController.camera.zoom + 1;
              });
            },
            child: Icon(Icons.add),
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
          ),
          SizedBox(height: 8),
          // Zoom Out
          FloatingActionButton.small(
            heroTag: 'zoom_out',
            onPressed: () {
              _mapController.move(
                _mapController.camera.center,
                _mapController.camera.zoom - 1,
              );
              setState(() {
                _zoomLevel = _mapController.camera.zoom - 1;
              });
            },
            child: Icon(Icons.remove),
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
          ),
          SizedBox(height: 8),
          // Re-center
          FloatingActionButton.small(
            heroTag: 'recenter',
            onPressed: _goToMyLocation,
            child: Icon(Icons.my_location),
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildActionBar() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(color: Colors.black26, blurRadius: 10, spreadRadius: 2),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Selected coordinates
            Row(
              children: [
                Icon(Icons.location_on, color: Colors.red),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selected Location:',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      SizedBox(height: 2),
                      Text(
                        _selectedLocation != null
                            ? '${_selectedLocation!.latitude.toStringAsFixed(6)}, '
                                  '${_selectedLocation!.longitude.toStringAsFixed(6)}'
                            : 'No location selected',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_selectedLocation != null)
                        Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Text(
                            'Zoom: ${_zoomLevel.toStringAsFixed(1)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),

            // Accuracy warning (if using GPS)
            if (_selectedLocation != null)
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info, color: Colors.orange[800], size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tap on map or drag to adjust fire location. Be as accurate as possible.',
                        style: TextStyle(
                          color: Colors.orange[800],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            SizedBox(height: 16),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 15),
                      side: BorderSide(color: Colors.grey),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text('CANCEL'),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _selectedLocation != null
                        ? () => _confirmLocation()
                        : null,
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.symmetric(vertical: 15),
                      backgroundColor: Colors.red[700],
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text('CONFIRM LOCATION'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _onMapTap(LatLng latlng) {
    setState(() {
      _selectedLocation = latlng;
    });

    // Smooth move to tapped location
    _mapController.move(latlng, _zoomLevel);
  }

  Future<void> _goToMyLocation() async {
    try {
      setState(() => _isLoading = true);
      LatLng currentLocation = await Functions().getLocation();

      setState(() {
        _selectedLocation = currentLocation;
        _isLoading = false;
      });

      _mapController.move(currentLocation, 16.0);
      setState(() {
        _zoomLevel = 16.0;
      });
    } catch (e) {
      print("Error getting current location: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not get current location'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _isLoading = false);
    }
  }

  void _confirmLocation() {
    double distance = Functions().haversineDistance(
      widget.initialLocation!.latitude,
      widget.initialLocation!.longitude,
      _selectedLocation!.latitude,
      _selectedLocation!.longitude,
    );

    if (distance > 150) {
      String msg =
          "To ensure accurate reporting and prevent fake reports, your location must be within 150 meters of the incident area.";
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.blue),
      );
      return;
    }
    Navigator.pop(context, _selectedLocation);
  }
}

// For testing - replace with your actual Functions class
class Functions {
  Future<LatLng> getLocation() async {
    await Future.delayed(Duration(seconds: 1));
    return LatLng(37.7749, -122.4194); // Simulated location
  }

  double haversineDistance(double lat1, double lng1, double lat2, double lng2) {
    const R = 6371000; // Earth radius in meters
    final phi1 = lat1 * pi / 180;
    final phi2 = lat2 * pi / 180;
    final deltaPhi = (lat2 - lat1) * pi / 180;
    final deltaLambda = (lng2 - lng1) * pi / 180;

    final a =
        sin(deltaPhi / 2) * sin(deltaPhi / 2) +
        cos(phi1) * cos(phi2) * sin(deltaLambda / 2) * sin(deltaLambda / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return R * c; // distance in meters
  }
}

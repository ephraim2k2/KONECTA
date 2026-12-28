import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart' hide Path;

enum KonectaLocationStatus {
  checking,
  ready,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
}

class KonectaLocationService {
  KonectaLocationService._();
  static final KonectaLocationService instance = KonectaLocationService._();

  Future<KonectaLocationStatus> checkAndRequest() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return KonectaLocationStatus.serviceDisabled;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return KonectaLocationStatus.permissionDenied;
      }
      if (permission == LocationPermission.deniedForever) {
        return KonectaLocationStatus.permissionDeniedForever;
      }
      return KonectaLocationStatus.ready;
    } catch (_) {
      return KonectaLocationStatus.serviceDisabled;
    }
  }

  Future<LatLng?> getCurrentLatLng() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return LatLng(pos.latitude, pos.longitude);
    } catch (_) {
      return null;
    }
  }
}

Future<LatLng?> requireLocationAccess(BuildContext context) async {
  var status = await KonectaLocationService.instance.checkAndRequest();
  while (status != KonectaLocationStatus.ready && context.mounted) {
    final retry = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.location_on_rounded,
          color: Color(0xFF0F6E4C),
          size: 36,
        ),
        title: const Text('Turn On Location'),
        content: Text(
          status == KonectaLocationStatus.serviceDisabled
              ? 'KONECTA requires device Location (GPS) to be turned on to show maps, nearby drivers, and accurate pickup points.'
              : status == KonectaLocationStatus.permissionDeniedForever
                  ? 'Location permission is permanently denied. Please allow Location access in App Settings to use KONECTA maps.'
                  : 'Please allow Location permission so KONECTA can display your live position on the map.',
        ),
        actions: [
          if (!kIsWeb && status == KonectaLocationStatus.serviceDisabled)
            TextButton(
              onPressed: () async {
                await Geolocator.openLocationSettings();
              },
              child: const Text('Open GPS Settings'),
            ),
          if (!kIsWeb && status == KonectaLocationStatus.permissionDeniedForever)
            TextButton(
              onPressed: () async {
                await Geolocator.openAppSettings();
              },
              child: const Text('App Settings'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Enable & Retry'),
          ),
        ],
      ),
    );
    if (retry != true) break;
    status = await KonectaLocationService.instance.checkAndRequest();
  }
  if (status == KonectaLocationStatus.ready) {
    return KonectaLocationService.instance.getCurrentLatLng();
  }
  return null;
}

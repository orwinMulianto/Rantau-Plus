import 'package:geolocator/geolocator.dart';
import 'food_api.dart';

class FoodLocationFailure implements Exception {
  const FoodLocationFailure(
    this.message, {
    this.settings = false,
    this.service = false,
  });
  final String message;
  final bool settings;
  final bool service;
}

abstract interface class FoodLocationGateway {
  Future<FoodCoordinates> request();
  Future<void> openSettings({bool service = false});
}

class DeviceFoodLocation implements FoodLocationGateway {
  const DeviceFoodLocation();
  @override
  Future<FoodCoordinates> request() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const FoodLocationFailure(
        'Layanan lokasi belum aktif. Aktifkan lokasi '
        'atau pilih area secara manual.',
        service: true,
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const FoodLocationFailure(
        'Izin lokasi dinonaktifkan. Kamu bisa '
        'mengubahnya di pengaturan atau memilih area secara manual.',
        settings: true,
      );
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw const FoodLocationFailure(
        'Izin lokasi belum diberikan. Kamu tetap '
        'bisa mencari dengan memilih area secara manual.',
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return FoodCoordinates(position.latitude, position.longitude);
  }

  @override
  Future<void> openSettings({bool service = false}) async {
    if (service) {
      await Geolocator.openLocationSettings();
    } else {
      await Geolocator.openAppSettings();
    }
  }
}

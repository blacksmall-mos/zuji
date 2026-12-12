import 'package:geolocator/geolocator.dart';

/// 定位结果：经纬度。
class LocResult {
  const LocResult({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// 获取当前位置；返回 null 表示无定位服务、用户拒绝或超时。
Future<LocResult?> locateCurrent() async {
  final serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) return null;

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    return null;
  }

  try {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 12),
      ),
    );
    return LocResult(latitude: pos.latitude, longitude: pos.longitude);
  } catch (_) {
    return null;
  }
}

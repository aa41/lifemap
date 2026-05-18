import 'dart:math';
import 'package:latlong2/latlong.dart';

const double _pi = 3.1415926535897932384626;
const double _a = 6378245.0;
const double _ee = 0.00669342162296594323;

bool _outOfChina(double lat, double lng) {
  if (lng < 72.004 || lng > 137.8347) return true;
  if (lat < 0.8293 || lat > 55.8271) return true;
  return false;
}

double _transformLat(double x, double y) {
  double ret = -100.0 +
      2.0 * x +
      3.0 * y +
      0.2 * y * y +
      0.1 * x * y +
      0.2 * sqrt(x.abs());
  ret += (20.0 * sin(6.0 * x * _pi) + 20.0 * sin(2.0 * x * _pi)) * 2.0 / 3.0;
  ret += (20.0 * sin(y * _pi) + 40.0 * sin(y / 3.0 * _pi)) * 2.0 / 3.0;
  ret += (160.0 * sin(y / 12.0 * _pi) + 320 * sin(y * _pi / 30.0)) * 2.0 / 3.0;
  return ret;
}

double _transformLng(double x, double y) {
  double ret = 300.0 +
      x +
      2.0 * y +
      0.1 * x * x +
      0.1 * x * y +
      0.1 * sqrt(x.abs());
  ret += (20.0 * sin(6.0 * x * _pi) + 20.0 * sin(2.0 * x * _pi)) * 2.0 / 3.0;
  ret += (20.0 * sin(x * _pi) + 40.0 * sin(x / 3.0 * _pi)) * 2.0 / 3.0;
  ret += (150.0 * sin(x / 12.0 * _pi) + 300.0 * sin(x / 30.0 * _pi)) * 2.0 / 3.0;
  return ret;
}

/// Convert WGS-84 (GPS) to GCJ-02 (Chinese national standard).
/// Used to align coordinates with domestic tile services like Amap.
LatLng wgs84ToGcj02(LatLng point) {
  if (_outOfChina(point.latitude, point.longitude)) return point;
  double dLat = _transformLat(point.longitude - 105.0, point.latitude - 35.0);
  double dLng = _transformLng(point.longitude - 105.0, point.latitude - 35.0);
  double radLat = point.latitude / 180.0 * _pi;
  double magic = sin(radLat);
  magic = 1 - _ee * magic * magic;
  double sqrtMagic = sqrt(magic);
  dLat = (dLat * 180.0) / ((_a * (1 - _ee)) / (magic * sqrtMagic) * _pi);
  dLng = (dLng * 180.0) / (_a / sqrtMagic * cos(radLat) * _pi);
  return LatLng(point.latitude + dLat, point.longitude + dLng);
}

/// Convert GCJ-02 back to WGS-84 (GPS) using iterative approximation.
/// Used when capturing coordinates from GCJ-02 based tiles.
LatLng gcj02ToWgs84(LatLng gcj) {
  if (_outOfChina(gcj.latitude, gcj.longitude)) return gcj;
  LatLng wgs = gcj;
  for (int i = 0; i < 5; i++) {
    LatLng transformed = wgs84ToGcj02(wgs);
    double dLat = transformed.latitude - gcj.latitude;
    double dLng = transformed.longitude - gcj.longitude;
    wgs = LatLng(wgs.latitude - dLat, wgs.longitude - dLng);
  }
  return wgs;
}

/// Convert a list of WGS-84 points to GCJ-02.
List<LatLng> wgs84ToGcj02List(List<LatLng> points) =>
    points.map(wgs84ToGcj02).toList();

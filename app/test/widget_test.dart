import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lifemap_app/src/app.dart';
import 'package:lifemap_app/src/core/app_environment.dart';
import 'package:lifemap_app/src/core/services.dart';

void main() {
  testWidgets('renders app shell', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    appPrefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          notificationServiceProvider.overrideWithValue(
            _FakeNotificationService(),
          ),
          locationServiceProvider.overrideWithValue(_FakeLocationService()),
          permissionServiceProvider.overrideWithValue(_FakePermissionService()),
        ],
        child: const LifeMapApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('人生地图'), findsWidgets);
  });
}

class _FakeNotificationService extends NotificationService {
  @override
  Future<void> initialize() async {}
}

class _FakeLocationService extends LocationService {
  @override
  Future<bool> isServiceEnabled() async => true;

  @override
  Future<Position?> currentPosition() async => Position(
    longitude: 121.4737,
    latitude: 31.2304,
    timestamp: DateTime.now(),
    accuracy: 5,
    altitude: 10,
    altitudeAccuracy: 1,
    heading: 0,
    headingAccuracy: 1,
    speed: 0,
    speedAccuracy: 0,
  );

  @override
  Stream<Position> track({required bool backgroundHint}) => Stream.value(
    Position(
      longitude: 121.4737,
      latitude: 31.2304,
      timestamp: DateTime.now(),
      accuracy: 5,
      altitude: 10,
      altitudeAccuracy: 1,
      heading: 0,
      headingAccuracy: 1,
      speed: 0,
      speedAccuracy: 0,
    ),
  );
}

class _FakePermissionService extends PermissionService {
  @override
  Future<PermissionStatus> status(PermissionPurpose purpose) async =>
      PermissionStatus.granted;

  @override
  Future<PermissionStatus> request(PermissionPurpose purpose) async =>
      PermissionStatus.granted;

  @override
  Future<Map<PermissionPurpose, PermissionStatus>> snapshotAll() async => {
    for (final purpose in PermissionPurpose.values)
      purpose: PermissionStatus.granted,
  };

  @override
  Future<bool> requestBackgroundLocationIfPossible() async => true;
}

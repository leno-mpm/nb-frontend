import 'package:next_bus/data/api/api_client.dart';
import 'package:next_bus/data/api/enum_mapping.dart';
import 'package:next_bus/data/repositories/bus_repository.dart';
import 'package:next_bus/models/bus.dart';

Bus _fromJson(Map<String, dynamic> json) => Bus(
      id: json['id'] as String,
      name: json['name'] as String,
      plate: json['plate'] as String,
      status: busStatusFromApi(json['status'] as String),
      routeId: json['route_id'] as String?,
      direction: (json['direction'] as String?) == null
          ? null
          : directionFromApi(json['direction'] as String),
      currentSegmentFromStopId: json['current_segment_from_stop_id'] as String?,
      currentSegmentToStopId: json['current_segment_to_stop_id'] as String?,
      currentStopId: json['current_stop_id'] as String?,
      nextStopId: json['next_stop_id'] as String?,
      capacity: (json['capacity'] as num?)?.toInt() ?? 50,
      passengerCount: (json['passenger_count'] as num?)?.toInt() ?? 0,
    );

/// Implementación real contra `GET /buses`. `adjustFuelUsed` y
/// `setPassengerCount` no mutan el backend todavía — no hay endpoint real
/// para esas dos acciones (quedan en el alcance de `FuelRepository`, que
/// sigue en Mock, ver `lib/app/app.dart`); se mantienen como no-op para
/// no romper esos flujos de UI del conductor mientras se agrega.
class HttpBusRepository implements BusRepository {
  final ApiClient _client;
  const HttpBusRepository(this._client);

  @override
  Future<List<Bus>> getAllBuses() async {
    final data = await _client.getJson('/buses') as List<dynamic>;
    return data.map((e) => _fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<Bus?> getBusById(String id) async {
    try {
      final data = await _client.getJson('/buses/$id');
      return _fromJson(data as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<void> adjustFuelUsed(String busId, double delta) async {}

  @override
  Future<void> setPassengerCount(String busId, int count) async {}
}

import 'package:next_bus/data/api/api_client.dart';
import 'package:next_bus/data/repositories/stop_repository.dart';
import 'package:next_bus/models/stop.dart';

Stop _fromJson(Map<String, dynamic> json) => Stop(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      active: json['active'] as bool? ?? true,
    );

/// Implementación real contra `GET /stops` — reemplaza a `MockStopRepository`
/// cuando `NextBusApp(useRealBackend: true)` (ver `lib/app/app.dart`).
class HttpStopRepository implements StopRepository {
  final ApiClient _client;
  const HttpStopRepository(this._client);

  @override
  Future<List<Stop>> getAllStops() async {
    final data = await _client.getJson('/stops') as List<dynamic>;
    return data.map((e) => _fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<Stop?> getStopById(String id) async {
    try {
      final data = await _client.getJson('/stops/$id');
      return _fromJson(data as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }
}

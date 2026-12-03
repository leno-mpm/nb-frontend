import 'package:next_bus/data/api/api_client.dart';
import 'package:next_bus/data/api/enum_mapping.dart';
import 'package:next_bus/data/repositories/route_repository.dart';
import 'package:next_bus/models/transit_route.dart';

TransitRoute _fromJson(Map<String, dynamic> json) => TransitRoute(
      id: json['id'] as String,
      groupId: json['group_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      direction: directionFromApi(json['direction'] as String),
      stopIds: (json['stop_ids'] as List<dynamic>).cast<String>(),
      status: routeStatusFromApi(json['status'] as String),
    );

/// Implementación real contra `GET /routes` (IN/OUT reales, orden real de
/// paradas — ver `app/repositories/historical/route_repository.py`).
class HttpRouteRepository implements RouteRepository {
  final ApiClient _client;
  const HttpRouteRepository(this._client);

  @override
  Future<List<TransitRoute>> getAllRoutes() async {
    final data = await _client.getJson('/routes') as List<dynamic>;
    return data.map((e) => _fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<TransitRoute?> getRouteById(String id) async {
    try {
      final data = await _client.getJson('/routes/$id');
      return _fromJson(data as Map<String, dynamic>);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<List<TransitRoute>> getRoutesForStop(String stopId) async {
    final routes = await getAllRoutes();
    return routes.where((route) => route.stopIds.contains(stopId)).toList();
  }
}

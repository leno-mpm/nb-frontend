import 'package:next_bus/core/enums/enums.dart';
import 'package:next_bus/data/api/api_client.dart';
import 'package:next_bus/data/repositories/arrivals_repository.dart';
import 'package:next_bus/data/repositories/bus_repository.dart';
import 'package:next_bus/data/repositories/route_repository.dart';
import 'package:next_bus/data/services/arrivals_resolver.dart';
import 'package:next_bus/models/bus_eta.dart';

/// Llegadas reales a una parada (`GET /stops/{id}/arrivals`): ETA real
/// calculado por el backend (`app/services/eta`) para los viajes
/// actualmente en reproducción (`POST /trips/{id}/replay`) — vacío si no
/// hay ninguna reproducción activa, ya que todavía no hay GPS en vivo.
class HttpArrivalsRepository implements ArrivalsRepository {
  final ApiClient _client;
  final BusRepository _busRepository;
  final RouteRepository _routeRepository;

  const HttpArrivalsRepository(
    this._client,
    this._busRepository,
    this._routeRepository,
  );

  @override
  Future<List<StopArrival>> getArrivalsForStop(String stopId) async {
    final data =
        await _client.getJson('/stops/$stopId/arrivals') as List<dynamic>;
    final arrivals = <StopArrival>[];

    for (final entry in data) {
      final json = entry as Map<String, dynamic>;
      final busId = json['bus_id'] as String;
      final bus = await _busRepository.getBusById(busId);
      if (bus == null) continue;

      final route = await _routeRepository.getRouteById(json['route_id'] as String);
      final etaMinutes = ((json['eta_seconds'] as num) / 60).round();
      final confidence = (json['confidence'] as String) == 'alta'
          ? EtaConfidence.alta
          : EtaConfidence.media;

      arrivals.add(
        StopArrival(
          bus: bus,
          route: route,
          eta: BusEta(
            busId: busId,
            stopId: stopId,
            etaMinutes: etaMinutes,
            // El backend todavía no expone una banda de incertidumbre
            // real por tramo (solo el punto estimado) — se iguala al
            // valor central en vez de inventar un rango.
            etaLowerMinutes: etaMinutes,
            etaUpperMinutes: etaMinutes,
            confidence: confidence,
            lastUpdated: DateTime.now(),
            gpsStatus: GpsStatus.actualizado,
          ),
        ),
      );
    }

    arrivals.sort((a, b) => a.eta.etaMinutes.compareTo(b.eta.etaMinutes));
    return arrivals;
  }
}

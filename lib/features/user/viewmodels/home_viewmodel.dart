import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:next_bus/core/enums/enums.dart';
import 'package:next_bus/data/repositories/arrivals_repository.dart';
import 'package:next_bus/data/repositories/bus_repository.dart';
import 'package:next_bus/data/repositories/eta_repository.dart';
import 'package:next_bus/data/repositories/route_repository.dart';
import 'package:next_bus/data/repositories/stop_repository.dart';
import 'package:next_bus/data/services/arrivals_resolver.dart';
import 'package:next_bus/models/bus.dart';
import 'package:next_bus/models/stop.dart';
import 'package:next_bus/models/transit_route.dart';

/// ViewModel de Inicio (S2): mapa esquemático en vivo + la parada
/// seleccionada con sus llegadas. El mapa usa la flota "en reposo" de
/// `BusRepository` (posición estable). Las llegadas a la parada
/// seleccionada vienen del motor de escenarios de ETA de demo (sección 9)
/// salvo que se inyecte un [ArrivalsRepository] real (backend real, ver
/// `lib/app/app.dart`), en cuyo caso se usa ese ETA real en su lugar.
class HomeViewModel extends ChangeNotifier {
  final BusRepository _busRepository;
  final StopRepository _stopRepository;
  final RouteRepository _routeRepository;
  final ArrivalsRepository? _arrivalsRepository;
  late final ArrivalsResolver _resolver;

  HomeViewModel({
    required BusRepository busRepository,
    required StopRepository stopRepository,
    required RouteRepository routeRepository,
    required EtaRepository etaRepository,
    ArrivalsRepository? arrivalsRepository,
  })  : _busRepository = busRepository,
        _stopRepository = stopRepository,
        _routeRepository = routeRepository,
        _arrivalsRepository = arrivalsRepository {
    _resolver = ArrivalsResolver(
      stopRepository: stopRepository,
      routeRepository: routeRepository,
      etaRepository: etaRepository,
    );
  }

  bool isLoading = true;
  String? errorMessage;

  List<Bus> buses = const [];
  List<Stop> allStops = const [];
  Map<String, Stop> _stopsById = const {};

  String selectedStopId = 'FIEC';
  Stop? selectedStop;
  List<StopArrival> arrivals = const [];
  List<TransitRoute> routesForStop = const [];

  Timer? _simTimer;

  int get busesEnMarchaCount =>
      buses.where((bus) => bus.status == BusStatus.enRuta).length;

  /// Ruta de referencia para el mapa: la de la llegada más próxima o, si no
  /// hay llegadas, la primera ruta de la flota en reposo.
  TransitRoute? get primaryRoute => _primaryRoute;
  TransitRoute? _primaryRoute;

  List<Stop> get orderedStopsForMap {
    final route = _primaryRoute;
    if (route == null) return const [];
    return route.stopIds
        .where(_stopsById.containsKey)
        .map((id) => _stopsById[id]!)
        .toList();
  }

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      buses = await _busRepository.getAllBuses();
      allStops = await _stopRepository.getAllStops();
      _stopsById = {for (final s in allStops) s.id: s};
      await _loadArrivalsForSelectedStop();
      _startSimulatedUpdates();
    } catch (e) {
      errorMessage = 'No se pudo cargar la información de inicio.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> selectStop(String stopId) async {
    if (stopId == selectedStopId) return;
    selectedStopId = stopId;
    isLoading = true;
    notifyListeners();
    await _loadArrivalsForSelectedStop();
    isLoading = false;
    notifyListeners();
  }

  Future<void> _loadArrivalsForSelectedStop() async {
    final arrivalsRepository = _arrivalsRepository;
    if (arrivalsRepository != null) {
      selectedStop = await _stopRepository.getStopById(selectedStopId);
      routesForStop = await _routeRepository.getRoutesForStop(selectedStopId);
      arrivals = await arrivalsRepository.getArrivalsForStop(selectedStopId);
      _primaryRoute =
          arrivals.firstOrNull?.route ?? routesForStop.firstOrNull ?? _primaryRoute;
      return;
    }

    final scenario = _resolver.findScenarioFor(selectedStopId);
    final result = await _resolver.resolve(
      scenario,
      preferredStopId: selectedStopId,
    );
    selectedStop = result.stop;
    arrivals = result.arrivals;
    routesForStop = result.routesForStop;
    _primaryRoute =
        arrivals.firstOrNull?.route ?? routesForStop.firstOrNull ?? _primaryRoute;
  }

  void _startSimulatedUpdates() {
    _simTimer?.cancel();
    if (_arrivalsRepository != null) {
      // Con backend real no se simula el decremento: se vuelve a
      // consultar el ETA real, igual de seguido que el GPS real
      // (`gps_poll_interval_seconds=5` en `app/core/config.py`).
      _simTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
        await _loadArrivalsForSelectedStop();
        notifyListeners();
      });
      return;
    }
    _simTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      arrivals = simulateArrivalsTick(arrivals);
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    super.dispose();
  }
}

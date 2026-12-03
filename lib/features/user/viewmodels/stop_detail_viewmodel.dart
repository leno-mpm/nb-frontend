import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:next_bus/core/enums/enums.dart';
import 'package:next_bus/data/repositories/arrivals_repository.dart';
import 'package:next_bus/data/repositories/eta_repository.dart';
import 'package:next_bus/data/repositories/route_repository.dart';
import 'package:next_bus/data/repositories/stop_repository.dart';
import 'package:next_bus/data/services/arrivals_resolver.dart';
import 'package:next_bus/models/stop.dart';
import 'package:next_bus/models/transit_route.dart';

export 'package:next_bus/data/services/arrivals_resolver.dart' show StopArrival;

/// ViewModel de "Seguimiento de buses y ETA" por parada (sección 9), el
/// núcleo funcional de la app. Sin backend real, administra el escenario
/// de demostración activo y simula su actualización periódica. Con
/// backend real inyectado (`ArrivalsRepository`, ver `lib/app/app.dart`),
/// el selector de escenario queda inerte y en su lugar se consulta y
/// refresca el ETA real de esta parada.
class StopDetailViewModel extends ChangeNotifier {
  final String initialStopId;
  final StopRepository _stopRepository;
  final RouteRepository _routeRepository;
  final ArrivalsRepository? _arrivalsRepository;
  late final ArrivalsResolver _resolver;

  StopDetailViewModel({
    required this.initialStopId,
    required StopRepository stopRepository,
    required RouteRepository routeRepository,
    required EtaRepository etaRepository,
    ArrivalsRepository? arrivalsRepository,
  })  : _stopRepository = stopRepository,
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

  Stop? stop;
  List<TransitRoute> routesForStop = const [];
  List<StopArrival> arrivals = const [];
  late EtaDemoScenario scenario;
  String scenarioExplanation = '';
  Timer? _simTimer;
  Map<String, Stop> _stopsById = const {};

  /// Ruta de referencia para el esquema del recorrido: la del bus más
  /// próximo, o la primera que pase por la parada si no hay llegadas.
  TransitRoute? get primaryRoute =>
      arrivals.firstOrNull?.route ?? routesForStop.firstOrNull;

  List<Stop> get orderedStopsForPrimaryRoute {
    final route = primaryRoute;
    if (route == null) return const [];
    return route.stopIds
        .where(_stopsById.containsKey)
        .map((id) => _stopsById[id]!)
        .toList();
  }

  List<EtaDemoScenario> get availableScenarios =>
      _resolver.etaRepository.getAvailableScenarios();

  Future<void> load() async {
    scenario = _resolver.findScenarioFor(initialStopId);
    if (_arrivalsRepository != null) {
      await _loadRealArrivals();
    } else {
      await _loadScenario(scenario, preferredStopId: initialStopId);
    }
    _startSimulatedUpdates();
  }

  /// Sin efecto con backend real (ver clase doc) — se conserva para no
  /// romper el selector de escenario existente en la vista.
  Future<void> selectScenario(EtaDemoScenario newScenario) async {
    if (_arrivalsRepository != null) return;
    if (newScenario == scenario) return;
    scenario = newScenario;
    await _loadScenario(newScenario);
  }

  Future<void> _loadRealArrivals() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      stop = await _stopRepository.getStopById(initialStopId);
      routesForStop = await _routeRepository.getRoutesForStop(initialStopId);
      arrivals = await _arrivalsRepository!.getArrivalsForStop(initialStopId);
      scenarioExplanation = 'ETA real calculado por el backend.';
      if (_stopsById.isEmpty) {
        final allStops = await _stopRepository.getAllStops();
        _stopsById = {for (final s in allStops) s.id: s};
      }
    } catch (e) {
      errorMessage = 'No se pudo cargar la información de la parada.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadScenario(EtaDemoScenario target,
      {String? preferredStopId}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      final result =
          await _resolver.resolve(target, preferredStopId: preferredStopId);
      if (_stopsById.isEmpty) {
        final allStops = await _stopRepository.getAllStops();
        _stopsById = {for (final s in allStops) s.id: s};
      }

      stop = result.stop;
      routesForStop = result.routesForStop;
      arrivals = result.arrivals;
      scenarioExplanation = result.scenarioExplanation;
    } catch (e) {
      errorMessage = 'No se pudo cargar la información de la parada.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void _startSimulatedUpdates() {
    _simTimer?.cancel();
    if (_arrivalsRepository != null) {
      _simTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
        await _loadRealArrivals();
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

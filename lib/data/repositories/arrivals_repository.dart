import 'package:next_bus/data/services/arrivals_resolver.dart';

/// Contrato de llegadas REALES a una parada — a diferencia de
/// `EtaRepository` (sección 9), que es deliberadamente de demo (escenarios
/// fijos, ver `EtaDemoScenario`) y se conserva intacto para no romper esa
/// pantalla. Cuando hay backend real (`useRealBackend: true` en
/// `lib/app/app.dart`), `HomeViewModel`/`StopDetailViewModel` usan esto en
/// vez del resolver de escenarios.
abstract class ArrivalsRepository {
  Future<List<StopArrival>> getArrivalsForStop(String stopId);
}

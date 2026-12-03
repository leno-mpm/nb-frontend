import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:next_bus/app/routes/app_routes.dart';
import 'package:next_bus/app/theme/app_theme.dart';
import 'package:next_bus/data/api/api_client.dart';
import 'package:next_bus/data/repositories/arrivals_repository.dart';
import 'package:next_bus/data/repositories/bus_repository.dart';
import 'package:next_bus/data/repositories/driver_repository.dart';
import 'package:next_bus/data/repositories/eta_repository.dart';
import 'package:next_bus/data/repositories/fuel_repository.dart';
import 'package:next_bus/data/repositories/http/http_arrivals_repository.dart';
import 'package:next_bus/data/repositories/http/http_bus_repository.dart';
import 'package:next_bus/data/repositories/http/http_driver_repository.dart';
import 'package:next_bus/data/repositories/http/http_route_repository.dart';
import 'package:next_bus/data/repositories/http/http_stop_repository.dart';
import 'package:next_bus/data/repositories/incident_repository.dart';
import 'package:next_bus/data/repositories/preferences_repository.dart';
import 'package:next_bus/data/repositories/route_repository.dart';
import 'package:next_bus/data/repositories/shift_repository.dart';
import 'package:next_bus/data/repositories/stop_repository.dart';
import 'package:next_bus/data/repositories/trip_repository.dart';
import 'package:next_bus/features/driver/shell/driver_shell.dart';
import 'package:next_bus/features/profile_selection/views/profile_selection_view.dart';
import 'package:next_bus/features/user/shell/user_shell.dart';

/// Punto único de inyección de dependencias. Las vistas y ViewModels solo
/// conocen los contratos (`XRepository`); para conectar un backend real
/// basta reemplazar las implementaciones `Mock...` aquí — es justamente lo
/// que hace `useRealBackend`.
///
/// `Incident`/`Shift`/`Fuel`/`Preferences`/`Trip` (el recorrido ACTIVO del
/// conductor, con sus acciones de iniciar/finalizar) siguen en Mock aun
/// con `useRealBackend: true`: no hay todavía una API real de escritura
/// para esas acciones — el backend real (`nb-backend`) solo expone viajes
/// HISTÓRICOS (`GET /trips`) para alimentar el motor de ETA y el replay de
/// monitoreo, no un flujo de turno en vivo.
class NextBusApp extends StatelessWidget {
  final bool useRealBackend;
  final String apiBaseUrl;

  const NextBusApp({
    super.key,
    this.useRealBackend = false,
    this.apiBaseUrl = ApiClient.defaultBaseUrl,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (useRealBackend) ...[
          Provider<ApiClient>(create: (_) => ApiClient(baseUrl: apiBaseUrl)),
          Provider<StopRepository>(
            create: (ctx) => HttpStopRepository(ctx.read<ApiClient>()),
          ),
          Provider<RouteRepository>(
            create: (ctx) => HttpRouteRepository(ctx.read<ApiClient>()),
          ),
          Provider<BusRepository>(
            create: (ctx) => HttpBusRepository(ctx.read<ApiClient>()),
          ),
          Provider<DriverRepository>(
            create: (ctx) => HttpDriverRepository(ctx.read<ApiClient>()),
          ),
          Provider<ArrivalsRepository?>(
            create: (ctx) => HttpArrivalsRepository(
              ctx.read<ApiClient>(),
              ctx.read<BusRepository>(),
              ctx.read<RouteRepository>(),
            ),
          ),
        ] else ...[
          Provider<StopRepository>(create: (_) => MockStopRepository()),
          Provider<RouteRepository>(create: (_) => MockRouteRepository()),
          Provider<BusRepository>(create: (_) => MockBusRepository()),
          Provider<DriverRepository>(create: (_) => MockDriverRepository()),
          // Sin backend real no hay ETA real que consultar (sección 9
          // sigue siendo demo) — `null` deja explícito que no existe,
          // en vez de omitir el provider y arriesgar un lookup fallido.
          Provider<ArrivalsRepository?>(create: (_) => null),
        ],
        Provider<EtaRepository>(create: (_) => MockEtaRepository()),
        Provider<IncidentRepository>(create: (_) => MockIncidentRepository()),
        Provider<TripRepository>(create: (_) => MockTripRepository()),
        Provider<FuelRepository>(
          create: (ctx) => MockFuelRepository(ctx.read<BusRepository>()),
        ),
        Provider<ShiftRepository>(create: (_) => MockShiftRepository()),
        Provider<PreferencesRepository>(
          create: (_) => MockPreferencesRepository(),
        ),
      ],
      child: MaterialApp(
        title: 'Ruta ESPOL',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.profileSelection,
        routes: {
          AppRoutes.profileSelection: (_) => const ProfileSelectionView(),
          AppRoutes.user: (_) => const UserShell(),
          AppRoutes.driver: (_) => const DriverShell(),
        },
      ),
    );
  }
}

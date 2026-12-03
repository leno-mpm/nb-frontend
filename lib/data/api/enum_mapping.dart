import 'package:next_bus/core/enums/enums.dart';

/// El backend serializa los enums por su VALOR Python (snake_case, p. ej.
/// `"en_ruta"`), no por el nombre del enum Dart (`enRuta`) — estas
/// funciones traducen uno al otro en los `Http...Repository`.

BusStatus busStatusFromApi(String value) => switch (value) {
      'en_ruta' => BusStatus.enRuta,
      'en_parada' => BusStatus.enParada,
      'disponible' => BusStatus.disponible,
      'sin_servicio' => BusStatus.sinServicio,
      'gps_desactualizado' => BusStatus.gpsDesactualizado,
      'fuera_de_ruta' => BusStatus.fueraDeRuta,
      _ => BusStatus.sinServicio,
    };

Direction directionFromApi(String value) => switch (value) {
      'entrada' => Direction.entrada,
      _ => Direction.salida,
    };

RouteStatus routeStatusFromApi(String value) => switch (value) {
      'suspendida' => RouteStatus.suspendida,
      'inactiva' => RouteStatus.inactiva,
      _ => RouteStatus.activa,
    };

TripStatus tripStatusFromApi(String value) => switch (value) {
      'en_curso' => TripStatus.enCurso,
      'finalizado' => TripStatus.finalizado,
      _ => TripStatus.noIniciado,
    };

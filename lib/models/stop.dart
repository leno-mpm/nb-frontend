/// Parada del catálogo real de la universidad (sección 4 del
/// requerimiento). `latitude`/`longitude` quedan nullable porque los datos
/// mock originales llegaron corruptos para estas 13 paradas de demo; el
/// backend real (`HttpStopRepository`, 15 paradas del export histórico) sí
/// trae coordenadas válidas.
class Stop {
  final String id;
  final String name;
  final double? latitude;
  final double? longitude;
  final String description;
  final bool active;

  const Stop({
    required this.id,
    required this.name,
    this.latitude,
    this.longitude,
    required this.description,
    this.active = true,
  });

  bool get hasValidCoordinates => latitude != null && longitude != null;
}

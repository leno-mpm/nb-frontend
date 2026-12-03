import 'package:flutter/material.dart';
import 'package:next_bus/app/app.dart';

void main() {
  // `useRealBackend: true` apunta al backend real (`nb-backend`, levantado
  // con `uvicorn app.main:app`) en vez de los repositorios Mock. Si no hay
  // backend corriendo, la app sigue viva pero las pantallas que dependen
  // de red muestran su estado de error — ver `lib/data/api/api_client.dart`
  // para la URL base.
  runApp(const NextBusApp(useRealBackend: true));
}

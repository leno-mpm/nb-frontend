import 'package:next_bus/data/api/api_client.dart';
import 'package:next_bus/data/repositories/driver_repository.dart';
import 'package:next_bus/models/driver.dart';

Driver _fromJson(Map<String, dynamic> json) => Driver(
      id: json['id'] as String,
      name: json['name'] as String,
      licenseId: json['license_id'] as String,
      assignedBusId: json['assigned_bus_id'] as String,
      assignedRouteId: json['assigned_route_id'] as String,
      employeeCode: json['employee_code'] as String? ?? '',
      licenseType: json['license_type'] as String? ?? '',
      licenseExpiry: (json['license_expiry'] as String?) == null
          ? null
          : DateTime.parse(json['license_expiry'] as String),
      shiftHoursLabel: json['shift_hours_label'] as String? ?? '',
    );

/// Implementación real contra `GET /drivers` (perfiles reales del export
/// histórico). No hay autenticación real todavía (igual que
/// `MockDriverRepository`): se usa el primer conductor del export como
/// "conductor de demostración" actual.
class HttpDriverRepository implements DriverRepository {
  final ApiClient _client;
  Driver? _cachedCurrent;

  HttpDriverRepository(this._client);

  Future<List<Driver>> _fetchAll() async {
    final data = await _client.getJson('/drivers') as List<dynamic>;
    return data.map((e) => _fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<Driver> getCurrentDriver() async {
    if (_cachedCurrent != null) return _cachedCurrent!;
    final drivers = await _fetchAll();
    if (drivers.isEmpty) {
      throw StateError('El backend real no tiene conductores registrados.');
    }
    _cachedCurrent = drivers.first;
    return _cachedCurrent!;
  }

  @override
  Future<Driver?> getDriverForBus(String busId) async {
    final drivers = await _fetchAll();
    for (final driver in drivers) {
      if (driver.assignedBusId == busId) return driver;
    }
    return null;
  }
}

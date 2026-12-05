import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/delivery.dart';
import '../models/delivery_model.dart';

/// GET /driver/deliveries?date=YYYY-MM-DD  ->  {data: [...]} o [...]
/// GET /driver/deliveries/{id}             ->  {data: {...}} o {...}
class DeliveryRemoteDataSource {
  const DeliveryRemoteDataSource(this._api);
  final ApiClient _api;

  Future<List<Delivery>> fetchRoute(DateTime date) async {
    final data = await _api.get('/driver/deliveries', query: {'date': Fmt.apiDate(date)});
    final list = data is Map ? data['data'] : data;
    if (list is! List) throw const ApiException(ApiErrorType.unknown, 'La ruta llegó en un formato no válido.');
    final deliveries = [
      for (final item in list)
        if (item is Map) DeliveryModel.fromJson(Map<String, dynamic>.from(item)),
    ]..sort((a, b) => a.sequence.compareTo(b.sequence));
    return deliveries;
  }

  Future<Delivery> fetchOne(String id) async {
    final data = await _api.get('/driver/deliveries/$id');
    final json = data is Map && data['data'] is Map ? data['data'] : data;
    if (json is! Map) throw const ApiException(ApiErrorType.unknown, 'La entrega llegó en un formato no válido.');
    return DeliveryModel.fromJson(Map<String, dynamic>.from(json));
  }
}

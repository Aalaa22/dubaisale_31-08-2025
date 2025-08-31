import 'package:advertising_app/data/model/my_ad_model.dart';
import 'package:advertising_app/data/web_services/api_service.dart';

class MyAdsRepository {
  final ApiService _apiService;
  MyAdsRepository(this._apiService);

  Future<MyAdsResponse> getMyAds({required String token}) async {
    // يمكن إضافة query parameters هنا إذا احتجت للـ pagination
    // مثال: final response = await _apiService.get('/api/my-ads', token: token, query: {'page': 1});
    final response = await _apiService.get('/api/my-ads', token: token);

    if (response is Map<String, dynamic>) {
      return MyAdsResponse.fromJson(response);
    }
    
    throw Exception('Failed to parse MyAdsResponse');
  }
}
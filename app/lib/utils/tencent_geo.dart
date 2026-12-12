import 'dart:convert';

import 'package:http/http.dart' as http;

import 'secrets.dart';

/// 腾讯位置服务 WebService API Key（逆地址解析 + 地点搜索）。
/// 注意：客户端内置 key 会被反编译看到；正式版建议走服务端代理。
const _key = kTencentMapKey;

/// 地点搜索结果。
class GeoPlace {
  const GeoPlace({
    required this.title,
    required this.address,
    required this.lat,
    required this.lng,
  });

  final String title;
  final String address;
  final double lat;
  final double lng;
}

/// 逆地址解析：坐标 → 推荐地名（短名）。失败返回 null。
Future<String?> reverseGeocodeName(double lat, double lng) async {
  try {
    final uri = Uri.parse('https://apis.map.qq.com/ws/geocoder/v1/').replace(
      queryParameters: {'location': '$lat,$lng', 'key': _key},
    );
    final resp = await http.get(uri).timeout(const Duration(seconds: 10));
    final body =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    if (body['status'] != 0) return null;
    final result = body['result'] as Map<String, dynamic>?;
    if (result == null) return null;
    // 优先取短名（适合印章 5 字上限）：知名商圈 → 区 → 市 → recommend
    final ref = result['address_reference'] as Map<String, dynamic>?;
    final fa = ref?['famous_area'] as Map<String, dynamic>?;
    final faTitle = fa?['title'] as String?;
    if (faTitle != null && faTitle.isNotEmpty) return faTitle;
    final comp = result['address_component'] as Map<String, dynamic>?;
    final district = comp?['district'] as String?;
    if (district != null && district.isNotEmpty) return district;
    final city = comp?['city'] as String?;
    if (city != null && city.isNotEmpty) return city;
    final formatted = result['formatted_addresses'] as Map<String, dynamic>?;
    return (formatted?['recommend'] as String?) ?? (result['address'] as String?);
  } catch (_) {
    return null;
  }
}

/// 地点搜索：关键词 → POI 列表。失败返回空列表。
Future<List<GeoPlace>> searchPlaces(
  String keyword, {
  double? lat,
  double? lng,
}) async {
  try {
    // boundary 必填：已定位用 nearby（就近），否则退化为全国搜索
    final boundary = (lat != null && lng != null)
        ? 'nearby($lat,$lng,50000,1)'
        : 'region(全国,1)';
    final uri = Uri.parse('https://apis.map.qq.com/ws/place/v1/search').replace(
      queryParameters: {
        'keyword': keyword,
        'key': _key,
        'page_size': '10',
        'boundary': boundary,
      },
    );
    final resp = await http.get(uri).timeout(const Duration(seconds: 10));
    final body =
        jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
    if (body['status'] != 0) return const [];
    final data = body['data'] as List<dynamic>? ?? const [];
    return data.map((e) {
      final m = e as Map<String, dynamic>;
      final loc = m['location'] as Map<String, dynamic>?;
      return GeoPlace(
        title: (m['title'] as String?) ?? '',
        address: (m['address'] as String?) ?? '',
        lat: (loc?['lat'] as num?)?.toDouble() ?? 0,
        lng: (loc?['lng'] as num?)?.toDouble() ?? 0,
      );
    }).toList();
  } catch (_) {
    return const [];
  }
}

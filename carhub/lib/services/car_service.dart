import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../config/api_config.dart';
import '../models/car_model.dart';
import 'auth_service.dart';

// ─── Helpers ──────────────────────────────────────────────────────────────────
Map<String, dynamic> _parse(http.Response res) {
  try {
    return jsonDecode(res.body) as Map<String, dynamic>;
  } catch (_) {
    return {
      'status': false,
      'message': 'Server error (HTTP ${res.statusCode}): ${res.body.substring(0, res.body.length.clamp(0, 300))}',
    };
  }
}

Map<String, dynamic> _err(Object e) =>
    {'status': false, 'message': 'Network error: ${e.toString()}'};

const _t = Duration(seconds: 15);

class CarService {
  // ─── Search / List ───────────────────────────────────────
  static Future<List<CarModel>> searchCars({
    String search = '',
    String location = '',
    double minPrice = 0,
    double maxPrice = 0,
    String fuelType = '',
    String transmission = '',
    int seats = 0,
    String startDate = '',
    String endDate = '',
    String sortBy = 'price_asc',
  }) async {
    try {
      final params = {
        if (search.isNotEmpty)       'search': search,
        if (location.isNotEmpty)     'location': location,
        if (minPrice > 0)            'min_price': minPrice.toString(),
        if (maxPrice > 0)            'max_price': maxPrice.toString(),
        if (fuelType.isNotEmpty)     'fuel_type': fuelType,
        if (transmission.isNotEmpty) 'transmission': transmission,
        if (seats > 0)               'seats': seats.toString(),
        if (startDate.isNotEmpty)    'start_date': startDate,
        if (endDate.isNotEmpty)      'end_date': endDate,
        'sort_by': sortBy,
      };
      final uri  = Uri.parse(ApiConfig.searchCars).replace(queryParameters: params);
      final res  = await http.get(uri).timeout(_t);
      final body = _parse(res);
      if (body['status'] == true) {
        return (body['data'] as List).map((e) => CarModel.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  // ─── Car Detail ──────────────────────────────────────────
  static Future<CarModel?> getCarDetail(int carId) async {
    try {
      final res  = await http.get(Uri.parse('${ApiConfig.carDetail}?id=$carId')).timeout(_t);
      final body = _parse(res);
      if (body['status'] == true) return CarModel.fromJson(body['data']);
    } catch (_) {}
    return null;
  }

  // ─── Admin: My Cars ──────────────────────────────────────
  static Future<List<CarModel>> getAdminCars() async {
    try {
      final headers = await AuthService.authHeaders();
      final res     = await http.get(Uri.parse(ApiConfig.adminCars), headers: headers).timeout(_t);
      final body    = _parse(res);
      if (body['status'] == true) {
        return (body['data'] as List).map((e) => CarModel.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  // ─── Admin: Add Car ──────────────────────────────────────
  static Future<Map<String, dynamic>> addCar(Map<String, dynamic> data) async {
    try {
      final headers = await AuthService.authHeaders();
      final res     = await http.post(
        Uri.parse(ApiConfig.adminCars),
        headers: headers,
        body: jsonEncode(data),
      ).timeout(_t);
      return _parse(res);
    } catch (e) {
      return _err(e);
    }
  }

  // ─── Admin: Update Car ───────────────────────────────────
  static Future<Map<String, dynamic>> updateCar(Map<String, dynamic> data) async {
    try {
      final headers = await AuthService.authHeaders();
      final res     = await http.put(
        Uri.parse(ApiConfig.adminCars),
        headers: headers,
        body: jsonEncode(data),
      ).timeout(_t);
      return _parse(res);
    } catch (e) {
      return _err(e);
    }
  }

  // ─── Admin: Delete Car ───────────────────────────────────
  static Future<Map<String, dynamic>> deleteCar(int carId) async {
    try {
      final headers = await AuthService.authHeaders();
      final res     = await http.delete(
        Uri.parse('${ApiConfig.adminCars}?id=$carId'),
        headers: headers,
      ).timeout(_t);
      return _parse(res);
    } catch (e) {
      return _err(e);
    }
  }

  // ─── Admin: Upload Image ─────────────────────────────────
  static Future<Map<String, dynamic>> uploadCarImage({
    required int carId,
    required File image,
    bool isPrimary = false,
  }) async {
    try {
      final token   = await AuthService.getToken();
      final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.adminUploadImage));
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['car_id']     = carId.toString();
      request.fields['is_primary'] = isPrimary ? '1' : '0';
      request.files.add(await http.MultipartFile.fromPath('image', image.path));
      final streamed = await request.send().timeout(_t);
      final res      = await http.Response.fromStream(streamed);
      return _parse(res);
    } catch (e) {
      return _err(e);
    }
  }

  // ─── Admin: Upload Image (Web-safe via XFile) ────────────
  static Future<Map<String, dynamic>> uploadCarImageWeb({
    required int carId,
    required XFile xfile,
    bool isPrimary = false,
  }) async {
    try {
      final token   = await AuthService.getToken();
      final bytes   = await xfile.readAsBytes();
      final request = http.MultipartRequest('POST', Uri.parse(ApiConfig.adminUploadImage));
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['car_id']     = carId.toString();
      request.fields['is_primary'] = isPrimary ? '1' : '0';
      request.files.add(http.MultipartFile.fromBytes('image', bytes, filename: xfile.name));
      final streamed = await request.send().timeout(_t);
      final res      = await http.Response.fromStream(streamed);
      return _parse(res);
    } catch (e) {
      return _err(e);
    }
  }

  // ─── Super Admin: All Cars ───────────────────────────────
  static Future<List<CarModel>> getAllCars({String search = '', String location = ''}) async {
    try {
      final headers = await AuthService.authHeaders();
      final uri     = Uri.parse(ApiConfig.superAdminAllCars).replace(queryParameters: {
        if (search.isNotEmpty)   'search': search,
        if (location.isNotEmpty) 'location': location,
      });
      final res  = await http.get(uri, headers: headers).timeout(_t);
      final body = _parse(res);
      if (body['status'] == true) {
        return (body['data'] as List).map((e) => CarModel.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }
}

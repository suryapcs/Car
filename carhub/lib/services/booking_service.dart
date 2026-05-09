import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/booking_model.dart';
import 'auth_service.dart';

// ─── Shared helper ────────────────────────────────────────────────────────────
Map<String, dynamic> _parseResponse(http.Response res) {
  try {
    return jsonDecode(res.body) as Map<String, dynamic>;
  } catch (_) {
    return {
      'status': false,
      'message': 'Server returned invalid response (HTTP ${res.statusCode}).\n${res.body.substring(0, res.body.length.clamp(0, 200))}',
    };
  }
}

Map<String, dynamic> _networkError(Object e) =>
    {'status': false, 'message': 'Network error: ${e.toString()}'};

const _timeout = Duration(seconds: 15);

class BookingService {
  // ─── User: Book a car ────────────────────────────────────
  static Future<Map<String, dynamic>> bookCar({
    required int carId,
    required String startDate,
    required String endDate,
    required String paymentMethod,
    String notes = '',
  }) async {
    try {
      final headers = await AuthService.authHeaders();
      final res = await http
          .post(
            Uri.parse(ApiConfig.bookCar),
            headers: headers,
            body: jsonEncode({
              'car_id': carId,
              'start_date': startDate,
              'end_date': endDate,
              'payment_method': paymentMethod,
              'notes': notes,
            }),
          )
          .timeout(_timeout);
      return _parseResponse(res);
    } catch (e) {
      return _networkError(e);
    }
  }

  // ─── User: My bookings ───────────────────────────────────
  static Future<List<BookingModel>> getMyBookings({String status = 'all'}) async {
    try {
      final headers = await AuthService.authHeaders();
      final uri = Uri.parse(ApiConfig.myBookings)
          .replace(queryParameters: {'status': status});
      final res  = await http.get(uri, headers: headers).timeout(_timeout);
      final body = _parseResponse(res);
      if (body['status'] == true) {
        return (body['data'] as List).map((e) => BookingModel.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  // ─── User: Cancel booking ────────────────────────────────
  static Future<Map<String, dynamic>> cancelBooking(int bookingId) async {
    try {
      final headers = await AuthService.authHeaders();
      final res = await http
          .put(
            Uri.parse(ApiConfig.myBookings),
            headers: headers,
            body: jsonEncode({'booking_id': bookingId, 'action': 'cancel'}),
          )
          .timeout(_timeout);
      return _parseResponse(res);
    } catch (e) {
      return _networkError(e);
    }
  }

  // ─── User: Pay ───────────────────────────────────────────
  static Future<Map<String, dynamic>> makePayment({
    required int bookingId,
    required String method,
    String cardName = '',
    String upiId = '',
  }) async {
    try {
      final headers = await AuthService.authHeaders();
      final res = await http
          .post(
            Uri.parse(ApiConfig.payment),
            headers: headers,
            body: jsonEncode({
              'booking_id': bookingId,
              'method': method,
              'card_name': cardName,
              'upi_id': upiId,
            }),
          )
          .timeout(_timeout);
      return _parseResponse(res);
    } catch (e) {
      return _networkError(e);
    }
  }

  // ─── User: Upload ID proof ───────────────────────────────
  static Future<Map<String, dynamic>> uploadIdProof(File file) async {
    try {
      final token = await AuthService.getToken();
      final request =
          http.MultipartRequest('POST', Uri.parse(ApiConfig.uploadId));
      request.headers['Authorization'] = 'Bearer $token';
      request.files.add(await http.MultipartFile.fromPath('id_proof', file.path));
      final streamed = await request.send().timeout(_timeout);
      final res = await http.Response.fromStream(streamed);
      return _parseResponse(res);
    } catch (e) {
      return _networkError(e);
    }
  }

  // ─── User: Review ────────────────────────────────────────
  static Future<Map<String, dynamic>> submitReview({
    required int bookingId,
    required int rating,
    required String comment,
  }) async {
    try {
      final headers = await AuthService.authHeaders();
      final res = await http
          .post(
            Uri.parse(ApiConfig.review),
            headers: headers,
            body: jsonEncode({'booking_id': bookingId, 'rating': rating, 'comment': comment}),
          )
          .timeout(_timeout);
      return _parseResponse(res);
    } catch (e) {
      return _networkError(e);
    }
  }

  // ─── User/Admin: Dispute ─────────────────────────────────
  static Future<Map<String, dynamic>> raiseDispute({
    required int bookingId,
    required String description,
  }) async {
    try {
      final headers = await AuthService.authHeaders();
      final res = await http
          .post(
            Uri.parse(ApiConfig.dispute),
            headers: headers,
            body: jsonEncode({'booking_id': bookingId, 'description': description}),
          )
          .timeout(_timeout);
      return _parseResponse(res);
    } catch (e) {
      return _networkError(e);
    }
  }

  // ─── Admin: Get bookings ─────────────────────────────────
  static Future<List<BookingModel>> getAdminBookings({String status = 'all'}) async {
    try {
      final headers = await AuthService.authHeaders();
      final uri = Uri.parse(ApiConfig.adminBookings)
          .replace(queryParameters: {'status': status});
      final res  = await http.get(uri, headers: headers).timeout(_timeout);
      final body = _parseResponse(res);
      if (body['status'] == true) {
        return (body['data'] as List).map((e) => BookingModel.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  // ─── Admin: Update booking status ────────────────────────
  static Future<Map<String, dynamic>> updateBookingStatus({
    required int bookingId,
    required String action,
    String reason = '',
  }) async {
    try {
      final headers = await AuthService.authHeaders();
      final res = await http
          .put(
            Uri.parse(ApiConfig.adminBookings),
            headers: headers,
            body: jsonEncode({'booking_id': bookingId, 'action': action, 'reason': reason}),
          )
          .timeout(_timeout);
      return _parseResponse(res);
    } catch (e) {
      return _networkError(e);
    }
  }

  // ─── Super Admin: All bookings ───────────────────────────
  static Future<Map<String, dynamic>> getAllBookings(
      {String status = 'all', int page = 1}) async {
    try {
      final headers = await AuthService.authHeaders();
      final uri = Uri.parse(ApiConfig.superAdminAllBookings).replace(
          queryParameters: {'status': status, 'page': page.toString()});
      final res = await http.get(uri, headers: headers).timeout(_timeout);
      return _parseResponse(res);
    } catch (e) {
      return _networkError(e);
    }
  }
}

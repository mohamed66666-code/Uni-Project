import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Error coming from the API (wrong password, trip full, ...) or the network.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  /// Arabic text for the messages the API sends (falls back to the original).
  String get arabic {
    const map = {
      'Wrong email or password': 'البريد الإلكتروني أو كلمة المرور غير صحيحة',
      'This account is disabled': 'هذا الحساب موقوف',
      'This record already exists': 'هذا السجل موجود بالفعل',
      'Invalid QR code': 'رمز الحضور غير صالح',
      'This QR code has expired': 'انتهت صلاحية رمز الحضور، راجع الدكتور',
      'You are not enrolled in this class': 'أنت غير مسجل في هذه المادة',
      'Already checked in': 'لقد سجلت حضورك في هذه المحاضرة بالفعل',
      'This class belongs to another professor': 'هذه المادة تخص دكتور آخر',
      'This trip has already departed': 'هذه الرحلة انطلقت بالفعل',
      'You already booked this trip': 'لقد حجزت هذه الرحلة من قبل',
      'Not enough seats left on this trip.': 'لا توجد مقاعد كافية في هذه الرحلة',
      'Trip is not open for booking.': 'الحجز مغلق لهذه الرحلة',
      'This fee is already paid': 'تم سداد هذه الرسوم بالفعل',
      'Restaurant is closed': 'المطعم مغلق الآن',
      'Order is empty': 'الطلب فارغ',
      'Student not found': 'الطالب غير موجود',
    };
    if (map.containsKey(message)) return map[message]!;
    if (message.startsWith('Amount is more than the remaining')) {
      return 'المبلغ أكبر من المتبقي (${message.split(' ').last} ج.م)';
    }
    if (message.startsWith('Menu item')) return 'أحد الأصناف غير متاح حالياً';
    return message;
  }

  @override
  String toString() => arabic;
}

/// Talks to the FastAPI backend in /backend/main.py.
///
/// Server address:
///  - Android emulator  -> http://10.0.2.2:8000   (default on Android)
///  - Web / Windows     -> http://localhost:8000  (default elsewhere)
///  - Real phone        -> run with your PC's Wi-Fi IP, e.g.
///      flutter run --dart-define=API_URL=http://192.168.1.5:8000
class ApiService {
  static const String _override = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  static const Duration _timeout = Duration(seconds: 10);

  static dynamic _handle(http.Response res) {
    final body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    String msg = 'Request failed (${res.statusCode})';
    if (body is Map && body['detail'] != null) {
      final d = body['detail'];
      msg = d is String ? d : (d is List && d.isNotEmpty ? '${d.first['msg']}' : '$d');
    }
    throw ApiException(msg, statusCode: res.statusCode);
  }

  static Future<dynamic> _send(Future<http.Response> Function() call) async {
    try {
      return _handle(await call().timeout(_timeout));
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('انتهت مهلة الاتصال بالسيرفر ($baseUrl)');
    } catch (_) {
      throw ApiException('تعذر الاتصال بالسيرفر ($baseUrl). تأكد أن الـ API شغال.');
    }
  }

  static Future<dynamic> get(String path) =>
      _send(() => http.get(Uri.parse('$baseUrl$path')));

  static Future<dynamic> post(String path, [Map<String, dynamic>? body]) =>
      _send(() => http.post(
            Uri.parse('$baseUrl$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body ?? {}),
          ));

  static Future<dynamic> delete(String path) =>
      _send(() => http.delete(Uri.parse('$baseUrl$path')));

  // ---------------- Accounts ----------------
  static Future<Map<String, dynamic>> login(String email, String password) async =>
      Map<String, dynamic>.from(
          await post('/login', {'email': email, 'password': password}));

  static Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String password,
    required String studentCode,
    required int departmentId,
    int academicLevel = 1,
    String? phone,
  }) async =>
      Map<String, dynamic>.from(await post('/register', {
        'full_name': fullName,
        'email': email,
        'password': password,
        'student_code': studentCode,
        'department_id': departmentId,
        'academic_level': academicLevel,
        'phone': phone,
      }));

  static Future changePassword(int userId, String oldPassword, String newPassword) =>
      post('/change-password', {
        'user_id': userId,
        'old_password': oldPassword,
        'new_password': newPassword,
      });

  static Future getStudent(int id) => get('/students/$id');
  static Future getStudentClasses(int id) => get('/students/$id/classes');
  static Future getDepartments() => get('/departments');
  static Future getSchedule(int userId) => get('/users/$userId/schedule');

  // ---------------- Attendance ----------------
  static Future scanQr(int studentId, String qrToken) =>
      post('/attendance/scan', {'student_id': studentId, 'qr_token': qrToken});
  static Future getAttendance(int studentId) => get('/students/$studentId/attendance');
  static Future openLectureSession(int professorId, int classId, {int minutesValid = 15}) =>
      post('/lecture-sessions', {
        'professor_id': professorId,
        'class_id': classId,
        'minutes_valid': minutesValid,
      });
  static Future getSessionAttendance(int sessionId) => get('/sessions/$sessionId/attendance');
  static Future getProfessorClasses(int professorId) => get('/professors/$professorId/classes');

  // ---------------- Announcements ----------------
  static Future getAnnouncements({int? facultyId}) =>
      get(facultyId == null ? '/announcements' : '/announcements?faculty_id=$facultyId');

  // ---------------- Restaurant ----------------
  static Future getRestaurants() => get('/restaurants');
  static Future getMenu(int restaurantId) => get('/restaurants/$restaurantId/menu');
  static Future createOrder(int studentId, int restaurantId, List<Map<String, int>> items) =>
      post('/orders', {'student_id': studentId, 'restaurant_id': restaurantId, 'items': items});
  static Future getStudentOrders(int studentId) => get('/students/$studentId/orders');

  // ---------------- Trips ----------------
  static Future getTrips() => get('/trips');
  static Future bookTrip(int tripId, int studentId, {int seats = 1}) =>
      post('/trips/$tripId/book', {'student_id': studentId, 'seats': seats});
  static Future getStudentBookings(int studentId) => get('/students/$studentId/bookings');
  static Future cancelBooking(int bookingId) => post('/bookings/$bookingId/cancel');

  // ---------------- Fees ----------------
  static Future getFees(int studentId) => get('/students/$studentId/fees');
  static Future pay(int feeId, double amount, {String method = 'wallet'}) =>
      post('/payments', {'fee_id': feeId, 'amount': amount, 'method': method});
  static Future getPayments(int studentId) => get('/students/$studentId/payments');
}

import '../models/student.dart';
import 'api_service.dart';

class AuthService {
  /// Checks email + password against the database through the API.
  /// Throws [ApiException] with a readable message on failure.
  Future<Student> login(String email, String password) async {
    final json = await ApiService.login(email, password);
    return Student.fromJson(json);
  }
}

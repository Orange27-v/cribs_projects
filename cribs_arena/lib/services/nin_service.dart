import 'package:cribs_arena/services/auth_service.dart';
import 'package:cribs_arena/services/identity_verification_client.dart';
import 'package:http/http.dart' as http;

class NinService {
  final IdentityVerificationClient _api;

  NinService({http.Client? client, AuthService? authService})
      : _api = IdentityVerificationClient(
          client: client,
          authService: authService,
        );

  Future<Map<String, dynamic>> verifyNin({
    required String nin,
    required String firstname,
    required String lastname,
    String? dob,
    String? phone,
    String? email,
    String? gender,
  }) {
    return _api.initiate(
      endpoint: '/verify/nin',
      fallbackError: 'Failed to start NIN verification',
      body: {
        'nin': nin,
        'firstname': firstname,
        'lastname': lastname,
        'dob': dob,
        'phone': phone,
        'email': email,
        'gender': gender,
      },
    );
  }

  Future<Map<String, dynamic>> checkExistingVerification(String type) =>
      _api.checkExisting(type);

  Future<Map<String, dynamic>> getNinStatus(String verificationId) =>
      _api.getStatus(
        verificationId,
        fallbackError: 'Failed to get NIN status',
      );

  void dispose() => _api.dispose();
}

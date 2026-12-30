import 'package:cribs_arena/services/auth_service.dart';
import 'package:cribs_arena/services/identity_verification_client.dart';
import 'package:http/http.dart' as http;

class BvnService {
  final IdentityVerificationClient _api;

  BvnService({http.Client? client, AuthService? authService})
      : _api = IdentityVerificationClient(
          client: client,
          authService: authService,
        );

  Future<Map<String, dynamic>> verifyBvn({
    required String bvn,
    required String firstname,
    required String lastname,
    String? dob,
    String? phone,
    String? email,
    String? gender,
  }) {
    return _api.initiate(
      endpoint: '/verify/bvn',
      fallbackError: 'Failed to start BVN verification',
      body: {
        'bvn': bvn,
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

  Future<Map<String, dynamic>> getBvnStatus(String verificationId) =>
      _api.getStatus(
        verificationId,
        fallbackError: 'Failed to get BVN status',
      );

  void dispose() => _api.dispose();
}

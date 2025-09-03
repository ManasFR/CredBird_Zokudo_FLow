import 'package:flutter/material.dart';
import 'package:credbird/model/registration_models/registration_model.dart';
import 'package:credbird/repositories/user_repository/registration_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:provider/provider.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';


class RegistrationProvider with ChangeNotifier {
  final RegistrationRepository _repository = RegistrationRepository();
  RegistrationModel _registrationData = RegistrationModel();
  bool _isLoading = false;
  String? _errorMessage;
  int _currentStep = 0;
  String? _registrationId;
  bool _selfieUploaded = false;
  bool _passportUploaded = false;
  
  // Verification status tracking
  bool _passportVerified = false;
  bool _selfieVerified = false;
  
  // NEW: Passport details from API response
  Map<String, dynamic>? _passportDetails;
  
  String? _tempAccountNumber;
  String? _tempIfsc;

  RegistrationModel get registrationData => _registrationData;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get currentStep => _currentStep;
  String? get registrationId => _registrationId;
  
  // Getters for verification status
  bool get passportVerified => _passportVerified;
  bool get selfieVerified => _selfieVerified;
  
  // NEW: Getter for passport details
  Map<String, dynamic>? get passportDetails => _passportDetails;

  // NEW: Method to store passport details and update verification status
  void updatePassportDetails(Map<String, dynamic> details) {
    _passportDetails = details;
    _passportVerified = true;
    _passportUploaded = true;
    notifyListeners();
  }

  // NEW: Method to auto-fill basic details from passport
  void autoFillFromPassport() {
    if (_passportDetails != null && _passportDetails!['data'] != null) {
      final data = _passportDetails!['data'];
      
      // Auto-fill available details
      String fullName = '';
      if (data['given_names'] != null && data['surname'] != null) {
        fullName = '${data['given_names']} ${data['surname']}';
      }
      
      _registrationData = _registrationData.copyWith(
        fullName: fullName.isNotEmpty ? fullName : null,
        passport: data['passport_number']?.toString(),
        orgCountry: data['country']?.toString(),
        // Keep existing values for fields not in passport
        mobile: _registrationData.mobile,
        email: _registrationData.email,
        orgAddress: _registrationData.orgAddress,
        orgCity: _registrationData.orgCity,
        orgPin: _registrationData.orgPin,
        orgState: _registrationData.orgState,
      );
      
      notifyListeners();
    }
  }

  // NEW: Method to store KYC data in Supabase
  Future<void> storeKycData(String userEmail) async {
    if (_passportDetails == null || _passportDetails!['data'] == null) {
      return;
    }

    try {
      final supabase = Supabase.instance.client;
      final data = _passportDetails!['data'];
      
      // Parse dates safely
      String? parseDateSafely(String? dateStr) {
        if (dateStr == null || dateStr.isEmpty) return null;
        try {
          // Parse the date and convert it back to ISO string format for Supabase
          final dateTime = DateTime.parse(dateStr);
          return dateTime.toIso8601String().split('T')[0]; // Returns YYYY-MM-DD format
        } catch (e) {
          debugPrint('Error parsing date: $dateStr - $e');
          return null;
        }
      }

      final kycData = {
        'user_email': userEmail,
        'client_id': data['client_id']?.toString(),
        'passport_number': data['passport_number']?.toString(),
        'passport_type': data['passport_type']?.toString(),
        'country': data['country']?.toString(),
        'surname': data['surname']?.toString(),
        'given_names': data['given_names']?.toString(),
        'nationality': data['nationality']?.toString(),
        'nationality_code': data['nationality_code']?.toString(),
        'sex': data['sex']?.toString(),
        'date_of_birth': parseDateSafely(data['date_of_birth']?.toString()),
        'place_of_birth': data['place_of_birth']?.toString(),
        'issuing_authority': data['issuing_authority']?.toString(),
        'issue_date': parseDateSafely(data['issue_date']?.toString()),
        'expiry_date': parseDateSafely(data['expiry_date']?.toString()),
        'mrz_line_1': data['mrz_line_1']?.toString(),
        'mrz_line_2': data['mrz_line_2']?.toString(),
      };

      // Check if KYC record already exists
      final existingRecord = await supabase
          .from('passport_details')
          .select()
          .eq('user_email', userEmail)
          .maybeSingle();

      if (existingRecord != null) {
        // Update existing record
        await supabase
            .from('passport_details')
            .update(kycData)
            .eq('user_email', userEmail);
        debugPrint('[Supabase] Updated KYC data for: $userEmail');
      } else {
        // Insert new record
        await supabase
            .from('passport_details')
            .insert(kycData);
        debugPrint('[Supabase] Inserted KYC data for: $userEmail');
      }

    } catch (e) {
      debugPrint('[Supabase] Error storing KYC data: $e');
      throw Exception('Failed to store KYC data: $e');
    }
  }

  // NEW: Method to fetch KYC data from Supabase
  Future<void> fetchKycData(String userEmail) async {
    try {
      final supabase = Supabase.instance.client;
      
      final response = await supabase
          .from('passport_details')
          .select()
          .eq('user_email', userEmail)
          .maybeSingle();

      if (response != null) {
        // Convert back to passport details format
        _passportDetails = {
          'data': {
            'client_id': response['client_id'],
            'passport_number': response['passport_number'],
            'passport_type': response['passport_type'],
            'country': response['country'],
            'surname': response['surname'],
            'given_names': response['given_names'],
            'nationality': response['nationality'],
            'nationality_code': response['nationality_code'],
            'sex': response['sex'],
            'date_of_birth': response['date_of_birth']?.toString(),
            'place_of_birth': response['place_of_birth'],
            'issuing_authority': response['issuing_authority'],
            'issue_date': response['issue_date']?.toString(),
            'expiry_date': response['expiry_date']?.toString(),
            'mrz_line_1': response['mrz_line_1'],
            'mrz_line_2': response['mrz_line_2'],
          },
          'success': true,
          'message_code': 'success'
        };
        
        _passportVerified = true;
        _passportUploaded = true;
        
        // Auto-fill basic details
        autoFillFromPassport();
        
        debugPrint('[Supabase] Fetched existing KYC data for: $userEmail');
      }
    } catch (e) {
      debugPrint('[Supabase] Error fetching KYC data: $e');
    }
  }

  // NEW: Check if user is from India
  bool get isIndianUser {
    if (_passportDetails != null && _passportDetails!['data'] != null) {
      final country = _passportDetails!['data']['country']?.toString().toUpperCase();
      final nationality = _passportDetails!['data']['nationality']?.toString().toUpperCase();
      return country?.contains('INDIA') == true || nationality?.contains('INDIA') == true;
    }
    return false;
  }

  void updateBasicDetails({
  required String name,
  required String mobile,
  required String email,
  required String passport,
  String? address,          // Make this nullable (optional)
  required String city,
  String? pin,              // Make this nullable (optional)
  required String state,
  required String country,
  String? panCard,          // PAN card field
}) {
  _registrationData = _registrationData.copyWith(
    fullName: name,
    mobile: mobile,
    email: email,
    passport: passport,
    orgAddress: address ?? '',    // Use empty string if address is null
    orgCity: city,
    orgPin: pin ?? '',           // Use empty string if pin is null
    orgState: state,
    orgCountry: country,
  );
  
  // Generate registrationId if not already set
  if (_registrationId == null) {
    _registrationId = const Uuid().v4();
    _saveRegistrationId();
  }
  notifyListeners();
}

  void updateSelfieStatus(bool uploaded) {
    _selfieUploaded = uploaded;
    notifyListeners();
  }

  void updatePassportStatus(bool uploaded) {
    _passportUploaded = uploaded;
    notifyListeners();
  }

  void updatePassportVerification(bool verified) {
    _passportVerified = verified;
    notifyListeners();
  }

  void updateSelfieVerification(bool verified) {
    _selfieVerified = verified;
    notifyListeners();
  }

  void updateAccountNumber(String value) {
    _tempAccountNumber = value;
    notifyListeners();
  }

  void updateIfsc(String value) {
    _tempIfsc = value;
    notifyListeners();
  }

  Future<bool> submitRegistration(BuildContext context) async {
  _setLoading(true);
  _errorMessage = null;
  
  try {
    final supabase = Supabase.instance.client;
    final now = DateTime.now().toIso8601String();

    // Ensure registrationId is set
    _registrationId ??= const Uuid().v4();
    await _saveRegistrationId();

    debugPrint('[RegistrationProvider] Using registrationId: $_registrationId');

    // Validate all required fields
    if (_registrationData.fullName == null || _registrationData.fullName!.isEmpty ||
        _registrationData.mobile == null || _registrationData.mobile!.isEmpty ||
        _registrationData.email == null || _registrationData.email!.isEmpty ||
        _registrationData.passport == null || _registrationData.passport!.isEmpty ||
        // _registrationData.orgAddress == null || _registrationData.orgAddress!.isEmpty ||
        // _registrationData.orgPin == null || _registrationData.orgPin!.isEmpty ||
        _registrationData.orgCity == null || _registrationData.orgCity!.isEmpty ||
        _registrationData.orgState == null || _registrationData.orgState!.isEmpty ||
        _registrationData.orgCountry == null || _registrationData.orgCountry!.isEmpty) {
      
      _setError('Please complete all required fields before submission');
      debugPrint('[RegistrationProvider] Validation failed: Required fields missing');
      return false;
    }

    // Check KYC verification status
    if (!_selfieVerified || !_passportVerified) {
      _setError('Please complete KYC verification before submission');
      debugPrint('[RegistrationProvider] KYC verification not complete');
      return false;
    }

    // Prepare data for Supabase insertion
    final dataToSave = {
      'registration_id': _registrationId,
      'full_name': _registrationData.fullName!.trim(),
      'mobile': _registrationData.mobile!.trim(),
      'email': _registrationData.email!.trim().toLowerCase(),
      'passport_number': _registrationData.passport!.trim(),
      'address': _registrationData.orgAddress!.trim(),
      'city': _registrationData.orgCity!.trim(),
      'pin_code': _registrationData.orgPin!.trim(),
      'state': _registrationData.orgState!.trim(),
      'country': _registrationData.orgCountry!.trim(),
      'account_number': _tempAccountNumber?.trim() ?? 'PENDING',
      'ifsc': _tempIfsc?.trim() ?? 'PENDING',
      'pan_number': 'PENDING', // Will be updated if PAN is provided
      'contact_name': _registrationData.fullName!.trim(),
      'contact_mobile': _registrationData.mobile!.trim(),
      'contact_email': _registrationData.email!.trim().toLowerCase(),
      'created_at': now,
      'updated_at': now,
    };

    debugPrint('[Supabase] Attempting to save data: $dataToSave');

    // Check if record exists
    final existingRecord = await supabase
        .from('pay2remit_registration')
        .select()
        .eq('registration_id', _registrationId!)
        .maybeSingle();

    if (existingRecord != null) {
      // Update existing record
      final updateResult = await supabase
          .from('pay2remit_registration')
          .update({
            ...dataToSave,
            'updated_at': now,
          })
          .eq('registration_id', _registrationId!)
          .select();
      
      debugPrint('[Supabase] Updated pay2remit_registration: $_registrationId - Result: $updateResult');
    } else {
      // Insert new record
      final insertResult = await supabase
          .from('pay2remit_registration')
          .insert(dataToSave)
          .select();
      
      debugPrint('[Supabase] Inserted pay2remit_registration: $_registrationId - Result: $insertResult');
    }

    // Call Pay2Remit API
    debugPrint('[API] Calling Pay2Remit KYC API for registrationId: $_registrationId');
    
    final kycResponse = await http.post(
      Uri.parse('https://sbx.pay2remit.com/api/v1/p-access/updateKycStatus'),
      headers: {
        'Content-Type': 'application/json',
        'p-key': 'credbird-dgw3qffw5',
        'Authorization': 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJfaWQiOiI2ODlkYTliMzhkMzYxODM4ZWQzNzExNTIiLCJlbWFpbCI6InlvdWlAaW5ib3hraXR0ZW4uY29tIiwicGhvbmUiOjkxOTk5OTk5OTkxMiwidHlwZSI6IlVTRVIiLCJ1c2VyVHlwZSI6IlNUVURFTlQiLCJwYXJ0bmVyIjoiZGVtby5jcmVkYmlyZC5jbyIsImlhdCI6MTc1NTE2MzA5NywiZXhwIjoxNzU2NDU5MDk3fQ.QbmIOSzb9g8RWIXTh01xC548U26l7_2ecJSzmjUfNJs',
      },
      body: jsonEncode({
        'registrationId': _registrationId,
        'kycDone': true,
      }),
    );

    debugPrint('[API] KYC status response: ${kycResponse.statusCode}');
    debugPrint('[API] KYC response body: ${kycResponse.body}');

    // ✅ STORE KYC STATUS REGARDLESS OF EXTERNAL API RESULT
    // Get email from AuthViewModel properly
    final authProvider = Provider.of<AuthViewModel>(context, listen: false);
    
    // First try to get userEmail from AuthViewModel
    String? userEmail = authProvider.userEmail?.trim().toLowerCase();
    
    // If userEmail is null or empty, try to fetch it first
    if (userEmail == null || userEmail.isEmpty) {
      debugPrint("[KYC VERIFIED] AuthViewModel email is null, trying to fetch...");
      try {
        await authProvider.fetchUserEmail();
        userEmail = authProvider.userEmail?.trim().toLowerCase();
      } catch (e) {
        debugPrint("[KYC VERIFIED] Failed to fetch email from AuthViewModel: $e");
      }
    }
    
    // If still null, use fallback to registration data email
    if (userEmail == null || userEmail.isEmpty) {
      userEmail = _registrationData.email?.trim().toLowerCase();
      debugPrint("[KYC VERIFIED] Using fallback email from registration data: $userEmail");
    }

    debugPrint("[KYC VERIFIED] Final email to store: $userEmail");

    // Store KYC verified status in database
    if (userEmail != null && userEmail.isNotEmpty) {
      try {
        debugPrint("[KYC VERIFIED] Attempting to store KYC status for: $userEmail");

        // Use upsert to handle both insert and update cases
        final response = await supabase
            .from('kyc_verified')
            .upsert({
              'email': userEmail,
              'status': 'verified',
              'updated_at': now,
            }, onConflict: 'email')
            .select();

        debugPrint("[KYC VERIFIED] ✅ Successfully stored KYC status for: $userEmail");
        debugPrint("[KYC VERIFIED] Response: $response");

      } catch (kycError) {
        debugPrint("[KYC VERIFIED] ❌ Error storing KYC status: $kycError");
        
        // Try alternative method - direct insert with error handling
        try {
          await supabase
              .from('kyc_verified')
              .insert({
                'email': userEmail,
                'status': 'verified',
                'updated_at': now,
              });
          debugPrint("[KYC VERIFIED] ✅ Alternative insert successful for: $userEmail");
        } catch (altError) {
          debugPrint("[KYC VERIFIED] ❌ Alternative insert also failed: $altError");
        }
      }
    } else {
      debugPrint("[KYC VERIFIED] ❌ No valid email found to store KYC status");
    }

    // Handle external API response
    if (kycResponse.statusCode == 200) {
      final kycJson = jsonDecode(kycResponse.body);
      debugPrint('[API] KYC status updated successfully: $_registrationId - Response: $kycJson');
      _errorMessage = null;
      return true;
    } else {
      debugPrint('[API] KYC API failed but data saved to Supabase: ${kycResponse.statusCode} - ${kycResponse.body}');
      // Still return true since registration and KYC verification was successful locally
      _errorMessage = null;
      return true;
    }
    
  } catch (e, stackTrace) {
    _setError('Error saving registration: $e');
    debugPrint('[RegistrationProvider] Error: $e');
    debugPrint('[RegistrationProvider] StackTrace: $stackTrace');
    return false;
  } finally {
    _setLoading(false);
  }
}

  Future<Map<String, dynamic>> verifyBankDetailsAndReturn(
    String accountNumber,
    String ifsc,
  ) async {
    _setLoading(true);
    try {
      final data = await _repository.verifyBankDetails(accountNumber, ifsc);
      return data;
    } catch (e) {
      _setError('Bank verification failed: $e');
      return {'error': e.toString()};
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> submitBankDetail({
    required String accountNumber,
    required String ifsc,
    required String accountName,
    required String verifiedId,
    required bool refundAccount,
    String? id,
  }) async {
    _setLoading(true);
    try {
      final result = await _repository.addOrUpdateBankDetail(
        accountNumber: accountNumber,
        ifsc: ifsc,
        accountName: accountName,
        verifiedId: verifiedId,
        refundAccount: refundAccount,
        id: id,
      );
      if (result) {
        _tempAccountNumber = accountNumber;
        _tempIfsc = ifsc;
        _registrationData.bankDetails = [
          BankDetail(
            accountNumber: accountNumber,
            ifsc: ifsc,
            accountName: accountName,
            verifiedId: verifiedId,
          )
        ];
        notifyListeners();
      }
      return result;
    } catch (e) {
      _setError('Failed to submit bank detail: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> _saveRegistrationId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_registrationId != null) {
        await prefs.setString('registrationId', _registrationId!);
        debugPrint('[SharedPreferences] Saved registrationId: $_registrationId');
      }
    } catch (e) {
      debugPrint('[SharedPreferences] Error saving registrationId: $e');
    }
  }

  void goToStep(int step) {
    _currentStep = step;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }
}
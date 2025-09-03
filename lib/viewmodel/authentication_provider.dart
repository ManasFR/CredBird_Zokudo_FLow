import 'package:credbird/model/auth_models/user_model.dart';
import 'package:credbird/model/user_models/addtional_details.dart';
import 'package:credbird/repositories/auth_repository/auth_repository.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;
import 'package:uuid/uuid.dart';

class AuthViewModel extends ChangeNotifier {
  bool _isLoggedIn = false;
  String? _userName;
  String? _userEmail;
  String? _userId;
  String? _dialCode;
  String? _phone;
  String? _userType;
  bool _rememberMe = false;
  User? _user;
  bool _isLoading = false;
  String? _error;
  final AuthRepository authRepository;
  AdditionalDetailsModel? _additionalDetails;
  String? _contactId;
  Map<String, dynamic>? _userProfile;
  String? _registrationId;
  final supa.SupabaseClient _supabase = supa.Supabase.instance.client;

  bool get isLoggedIn => _isLoggedIn;
  String? get userName {
  // First priority: passport given names
  if (_passportGivenNames != null && _passportGivenNames!.trim().isNotEmpty) {
    return _passportGivenNames;
  }

  // Fallback to original logic
  if (_userName == null || _userName!.trim().isEmpty) {
    return 'User';
  }
  return _userName;
}

  String? _passportGivenNames;
  String? get passportGivenNames => _passportGivenNames;
  String? get userEmail => _userEmail;
  String? get userId => _userId;
  String? get dialCode => _dialCode;
  String? get phone => _phone;
  String? get userType => _userType;
  bool get rememberMe => _rememberMe;
  bool get isLoading => _isLoading;
  String? get error => _error;
  AdditionalDetailsModel? get additionalDetails => _additionalDetails;
  String? get contactId => _contactId;
  Map<String, dynamic>? get userProfile => _userProfile;
  String? get registrationId => _registrationId;
  set registrationId(String? value) => _registrationId = value;

  AuthViewModel(this.authRepository) {
    _loadUserSession();
  }

Future<bool> canShowSendMoneyAbroad() async {
  try {
    String? userEmail = _userEmail?.trim().toLowerCase();
    
    if (userEmail == null || userEmail.isEmpty) {
      debugPrint("[SEND MONEY CHECK] No email found");
      return false;
    }

    debugPrint("[SEND MONEY CHECK] Checking for email: $userEmail");

    // Check if user exists in sign_up table and country is India
    final response = await _supabase
        .from('sign_up')
        .select('email, country')
        .eq('email', userEmail)
        .eq('country', 'India')
        .maybeSingle();

    debugPrint("[SEND MONEY CHECK] Response: $response");

    if (response != null && response['email'] != null) {
      debugPrint("[SEND MONEY CHECK] ✅ User from India - Show Send Money button");
      return true;
    } else {
      debugPrint("[SEND MONEY CHECK] ❌ User not from India or not found");
      return false;
    }
    
  } catch (e) {
    debugPrint("[SEND MONEY CHECK] Error: $e");
    return false;
  }
}
  
// ✅ fetchUserEmail
Future<void> fetchUserEmail() async {
  try {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) return;

    final response = await _supabase
        .from('sign_up')
        .select('email')
        .eq('email', currentUser.email!)
        .maybeSingle();

    if (response != null && response['email'] != null) {
      _userEmail = response['email'] as String;
      notifyListeners();
    }
  } catch (e) {
    _error = e.toString();
    notifyListeners();
  }
}

// Method to fetch given names from passport_details table
Future<void> fetchPassportGivenNames() async {
  
  try {
    String? userEmail = _userEmail?.trim().toLowerCase();

    if (userEmail == null || userEmail.isEmpty) {
      debugPrint("[PASSPORT NAMES] No stored email found");
      return;
    }

    debugPrint("[PASSPORT NAMES] Fetching given names for email: $userEmail");

    // Query the passport_details table using the stored email
    final response = await _supabase
        .from('passport_details')
        .select('given_names, user_email')
        .eq('user_email', userEmail)
        .maybeSingle();

    debugPrint("[PASSPORT NAMES] Query response: $response");

    if (response != null) {
      final givenNames = response['given_names'];
      
      if (givenNames != null && givenNames.toString().trim().isNotEmpty) {
        _passportGivenNames = givenNames.toString().trim();
        debugPrint("[PASSPORT NAMES] ✅ Found given names: '$_passportGivenNames'");
        
        // Save to SharedPreferences for persistence
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('passportGivenNames', _passportGivenNames!);
        debugPrint("[PASSPORT NAMES] Saved to SharedPreferences");
        
        notifyListeners();
      } else {
        debugPrint("[PASSPORT NAMES] ❌ given_names field is null or empty");
      }
    } else {
      debugPrint("[PASSPORT NAMES] ❌ No record found for email: $userEmail");
      
      // Debug: Let's check what emails exist in the table
      final allRecords = await _supabase
          .from('passport_details')
          .select('user_email, given_names')
          .limit(5);
      
      debugPrint("[PASSPORT NAMES] Available emails in passport_details table:");
      for (var record in allRecords) {
        debugPrint("  - Email: '${record['user_email']}', Given Names: '${record['given_names']}'");
      }
    }
  } catch (e) {
    debugPrint("[PASSPORT NAMES] ❌ Error fetching given names: $e");
    _error = e.toString();
    notifyListeners();
  }
}

Future<bool> isUserKycVerified() async {
  try {
    // Since you're using Pay2Remit auth (not Supabase auth), 
    // use the stored userEmail instead of currentUser
    String? userEmail = _userEmail?.trim().toLowerCase();
    
    if (userEmail == null || userEmail.isEmpty) {
      debugPrint("[KYC CHECK] No stored email found");
      return false;
    }

    debugPrint("[KYC CHECK] Checking KYC status for stored email: $userEmail");

    // Query the database using the stored email
    final response = await _supabase
        .from('kyc_verified')
        .select('email, status')
        .eq('email', userEmail)
        .eq('status', 'verified')
        .maybeSingle();

    debugPrint("[KYC CHECK] Query response: $response");

    if (response != null && response['email'] != null) {
      debugPrint("[KYC CHECK] ✅ User is KYC verified!");
      return true;
    } else {
      debugPrint("[KYC CHECK] ❌ User is NOT KYC verified");
      return false;
    }
    
  } catch (e) {
    debugPrint("[KYC CHECK] Error checking KYC status: $e");
    _error = e.toString();
    notifyListeners();
    return false;
  }
}

// Updated debug method:
Future<void> debugKycVerifiedTable() async {
  try {
    String? userEmail = _userEmail?.trim().toLowerCase();
    
    debugPrint("[DEBUG KYC] Stored userEmail: $userEmail");
    
    // Get all records from kyc_verified table
    final allRecords = await _supabase
        .from('kyc_verified')
        .select('email, status, updated_at')
        .limit(10);
    
    debugPrint("[DEBUG KYC] All records in kyc_verified table:");
    for (var record in allRecords) {
      debugPrint("  Email: '${record['email']}', Status: '${record['status']}'");
    }
    
    // Check specific user
    if (userEmail != null) {
      final userRecord = await _supabase
          .from('kyc_verified')
          .select('email, status, updated_at')
          .eq('email', userEmail)
          .maybeSingle();
      
      debugPrint("[DEBUG KYC] User specific record: $userRecord");
    }
    
  } catch (e) {
    debugPrint("[DEBUG KYC] Error: $e");
  }
}


  Future<void> _loadUserSession() async {
  final prefs = await SharedPreferences.getInstance();
  _isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
  _rememberMe = prefs.getBool('rememberMe') ?? false;
  _contactId = prefs.getString('contactId');
  _registrationId = prefs.getString('registrationId');
  
  // Load passport given names from SharedPreferences
  _passportGivenNames = prefs.getString('passportGivenNames');
  debugPrint("[LOAD SESSION] Loaded passport given names: $_passportGivenNames");

  if (_isLoggedIn) {
    _user = User(
      id: prefs.getString('userId') ?? '',
      name: prefs.getString('userName') ?? '',
      email: prefs.getString('userEmail') ?? '',
      phone: prefs.getString('phone') ?? '',
      userType: prefs.getString('userType') ?? 'STUDENT',
      token: prefs.getString('token') ?? '',
      accountVerified: prefs.getBool('accountVerified') ?? false,
      isActive: prefs.getBool('isActive') ?? false,
      walletAmount: prefs.getDouble('walletAmount') ?? 0,
      lastOnline:
          prefs.getString('lastOnline') != null
              ? DateTime.tryParse(prefs.getString('lastOnline')!)
              : null,
    );
    _userId = _user?.id;
    _userName = prefs.getString('userName');
    _userEmail = prefs.getString('userEmail');
    _phone = prefs.getString('phone');
    _userType = prefs.getString('userType');
    
    await fetchUserEmail();
  }
  notifyListeners();
}

  // Utility method to log all SharedPreferences data
  Future<void> logAllSharedPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final allKeys = prefs.getKeys();
    debugPrint('--- SharedPreferences Contents ---');
    for (final key in allKeys) {
      final value = prefs.get(key);
      debugPrint('$key: $value');
    }
    debugPrint('--- End of SharedPreferences ---');
  }

  // Initialize UUID generator once globally
  final Uuid _uuid = Uuid();

  // New method to store signup data in Supabase sign_up table
  Future<void> storeSignupData({
    required String email,
    required String country,
  }) async {
    try {
      debugPrint('[Supabase] Storing signup data - Email: $email, Country: $country');
      
      await _supabase.from('sign_up').insert({
        'email': email,
        'country': country,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });
      
      debugPrint('[Supabase] Signup data stored successfully');
    } catch (e) {
      debugPrint('[Supabase] Error storing signup data: $e');
      throw Exception('Failed to store signup data: $e');
    }
  }

  Future<void> _syncUserToSupabase({
    required String id,
    required String name,
    required String email,
    required String phone,
    required String userType,
  }) async {
    try {
      // Generate a valid UUID if id is empty or invalid
      String userId = id;
      if (userId.isEmpty) {
        userId = _uuid.v4();
        debugPrint('[Supabase] Empty user id received, generated UUID: $userId');
      }

      // Check if user already exists in Supabase
      final existingUser = await _supabase
          .from('users')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (existingUser != null) {
        // Update existing user
        await _supabase.from('users').update({
          'name': name,
          'email': email,
          'phone': phone,
          'user_type': userType,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', userId);
        debugPrint('[Supabase] Updated user: $userId');
      } else {
        // Insert new user
        await _supabase.from('users').insert({
          'id': userId,
          'name': name,
          'email': email,
          'phone': phone,
          'user_type': userType,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        });
        debugPrint('[Supabase] Inserted user: $userId');
      }
    } catch (e) {
      debugPrint('[Supabase] Error syncing user: $e');
    }
  }

  Future<void> login({
    required String username,
    required String password,
    required bool rememberMe,
  }) async {
    if (username.isEmpty || password.isEmpty) {
      throw Exception('Username and password are required');
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final user = await authRepository.login(
        username: username,
        password: password,
        rememberMe: rememberMe,
      );

      await _saveUserData(user, rememberMe);
      _isLoggedIn = true;
      _user = user;
      _rememberMe = rememberMe;
      _userId = user.id;

      // Store login time
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('lastLoginTime', DateTime.now().toIso8601String());

      // Sync to Supabase
      await _syncUserToSupabase(
        id: user.id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        userType: user.userType,
      );

      // Log all SharedPreferences data
      await logAllSharedPreferences();
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> verifyOtp({
    required String username,
    required String otp,
  }) async {
    if (username.isEmpty || otp.isEmpty) {
      throw Exception('Username and OTP are required');
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await authRepository.verifyOtp(
        username: username,
        otp: otp,
      );

      final user = _user?.copyWith(
        token: response['token'],
        userType: response['userType'],
      );

      if (user != null) {
        await _saveUserData(user, _rememberMe);
        _isLoggedIn = true;
        _user = user;
        _userId = user.id;

        // Sync to Supabase
        await _syncUserToSupabase(
          id: user.id,
          name: user.name,
          email: user.email,
          phone: user.phone,
          userType: user.userType,
        );
      }

      return response;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signup({
    required String email,
    required String password,
    required String dialCode,
    required String phone,
    required String userType,
  }) async {
    if (email.isEmpty || password.isEmpty || phone.isEmpty) {
      throw Exception('Email, password and phone are required');
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final user = await authRepository.signup(
        email: email,
        password: password,
        dialCode: dialCode,
        phone: phone,
        userType: userType,
      );

      _user = user;
      _userId = user.id;

      // Sync to Supabase
      await _syncUserToSupabase(
        id: user.id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        userType: user.userType,
      );
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signupwithoutOtp({
    required String email,
    required String password,
    required String dialCode,
    required String phone,
    required String userType,
  }) async {
    if (email.isEmpty || password.isEmpty || phone.isEmpty) {
      throw Exception('Email, password and phone are required');
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final user = await authRepository.signupwithoutOtp(
        email: email,
        password: password,
        dialCode: dialCode,
        phone: phone,
        userType: userType,
      );
      _user = user;
      _userId = user.id;

      // Sync to Supabase
      await _syncUserToSupabase(
        id: user.id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        userType: user.userType,
      );
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveUserData(User user, bool rememberMe) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isLoggedIn', true);
    await prefs.setString('userId', user.id);
    await prefs.setString('userName', user.name);
    await prefs.setString('userEmail', user.email);
    await prefs.setString('phone', user.phone);
    await prefs.setString('userType', user.userType);
    await prefs.setString('token', user.token);
    await prefs.setBool('accountVerified', user.accountVerified);
    await prefs.setBool('isActive', user.isActive);
    await prefs.setDouble('walletAmount', user.walletAmount);
    if (user.lastOnline != null) {
      await prefs.setString('lastOnline', user.lastOnline!.toIso8601String());
    }
    await prefs.setBool('rememberMe', rememberMe);
    if (_registrationId != null) {
      await prefs.setString('registrationId', _registrationId!);
    }
  }

  Future<bool> logout(BuildContext context) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder:
              (context) => AlertDialog(
                title: const Text('Logout'),
                content: const Text('Are you sure you want to logout?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text(
                      'Logout',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
        ) ??
        false;

    if (confirmed) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('isLoggedIn');
      await prefs.remove('userId');
      await prefs.remove('userName');
      await prefs.remove('userEmail');
      await prefs.remove('phone');
      await prefs.remove('userType');
      await prefs.remove('token');
      await prefs.remove('accountVerified');
      await prefs.remove('isActive');
      await prefs.remove('walletAmount');
      await prefs.remove('lastOnline');
      await prefs.remove('rememberMe');
      await prefs.remove('registrationId');
      await prefs.remove('contactId');

      await prefs.setString('lastLogoutTime', DateTime.now().toIso8601String());

      _isLoggedIn = false;
      _userName = null;
      _userEmail = null;
      _userId = null;
      _dialCode = null;
      _phone = null;
      _userType = null;
      _user = null;
      _contactId = null;
      _userProfile = null;
      _registrationId = null;
      _additionalDetails = null;
      _error = null;
      _isLoading = false;

      await logAllSharedPreferences();

      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> updateProfile(
    String name,
    String email,
    String dialCode,
    String phone,
    String userType,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userName', name);
    await prefs.setString('userEmail', email);
    await prefs.setString('dialCode', dialCode);
    await prefs.setString('phone', phone);
    await prefs.setString('userType', userType);

    _userName = name;
    _userEmail = email;
    _dialCode = dialCode;
    _phone = phone;
    _userType = userType;

    if (_userId != null) {
      await _syncUserToSupabase(
        id: _userId!,
        name: name,
        email: email,
        phone: phone,
        userType: userType,
      );
    }

    notifyListeners();
  }

  Future<void> forgotPassword({required String email}) async {
    if (email.isEmpty) {
      throw Exception('Email is required');
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await authRepository.forgotPassword(email: email);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> resetPassword({required String password, String? token}) async {
    if (password.isEmpty) {
      throw Exception('Password is required');
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await authRepository.resetPassword(password: password, token: token);
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchUserDetails() async {
  _isLoading = true;
  notifyListeners();

  try {
    final response = await authRepository.getUserDetails();
    _userProfile = response;

    final userData = response['findUser'];
    final contactData =
        response['findContact']?.isNotEmpty == true
            ? response['findContact'][0]
            : null;

    _userName = userData['name'];
    _userEmail = userData['email'];
    _phone = userData['phone']?.toString();
    _userType = userData['userType'];
    _userId = userData['_id'];

    if (contactData != null) {
      _contactId = contactData['_id'];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('contactId', _contactId!);
    }

    if (contactData != null) {
      _additionalDetails = AdditionalDetailsModel();
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userName', _userName ?? '');
    await prefs.setString('userEmail', _userEmail ?? '');
    await prefs.setString('phone', _phone ?? '');
    await prefs.setString('userType', _userType ?? 'STUDENT');
    await prefs.setString('userId', _userId ?? '');

    if (_userId != null) {
      await _syncUserToSupabase(
        id: _userId!,
        name: _userName ?? '',
        email: _userEmail ?? '',
        phone: _phone ?? '',
        userType: _userType ?? 'STUDENT',
      );
    }

    if (response['findRegistration'] != null) {
      _registrationId = response['findRegistration']['_id']?.toString();
      debugPrint(
        '[fetchUserDetails] registrationId from main response: $_registrationId',
      );

      if (_registrationId != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('registrationId', _registrationId!);
        debugPrint(
          '[fetchUserDetails] Registration ID saved to SharedPreferences: $_registrationId',
        );
      }
    }

    if (_registrationId == null) {
      try {
        final myProfile = await authRepository.getMyProfile();
        _registrationId =
            myProfile['registrationId']?.toString() ??
            myProfile['findRegistration']?['_id']?.toString();
        debugPrint(
          '[fetchUserDetails] registrationId from myProfile: $_registrationId',
        );

        if (_registrationId != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('registrationId', _registrationId!);
          debugPrint(
            '[fetchUserDetails] Registration ID saved to SharedPreferences: $_registrationId',
          );
        }
      } catch (e) {
        debugPrint(
          '[fetchUserDetails] Failed to fetch registrationId from myProfile: ${e.toString()}',
        );
      }
    }

    debugPrint(
      '[fetchUserDetails] User profile stored: ${_userProfile?['data']?['findRegistration']}',
    );

    // 🔥 FETCH PASSPORT NAMES AFTER EMAIL IS AVAILABLE
    if (_userEmail != null && _userEmail!.isNotEmpty) {
      debugPrint("[FETCH USER DETAILS] Now fetching passport names for email: $_userEmail");
      await fetchPassportGivenNames();
    } else {
      debugPrint("[FETCH USER DETAILS] No email available to fetch passport names");
    }

  } catch (e) {
    _error = e.toString();
    rethrow;
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}

  Future<void> updateAdditionalDetails(AdditionalDetailsModel details) async {
    _isLoading = true;
    notifyListeners();

    try {
      await authRepository.updateAdditionalDetails(details);
      _additionalDetails = details;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateContactDetails({
    required String name,
    required String email,
    required String mobile,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      await authRepository.updateContactDetails(
        name: name,
        email: email,
        mobile: mobile,
        id: _contactId!,
      );

      _userName = name;
      _userEmail = email;
      _phone = mobile;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userName', name);
      await prefs.setString('userEmail', email);
      await prefs.setString('phone', mobile);

      if (_user != null) {
        _user = _user!.copyWith(name: name, email: email, phone: mobile);
      }

      if (_userId != null) {
        await _syncUserToSupabase(
          id: _userId!,
          name: name,
          email: email,
          phone: mobile,
          userType: _userType ?? 'STUDENT',
        );
      }
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String? getRegistrationId() {
    try {
      return _userProfile?['findRegistration']?['_id']?.toString();
    } catch (e) {
      debugPrint('Error getting registration ID from profile: $e');
      return null;
    }
  }
}
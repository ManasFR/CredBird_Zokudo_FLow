import 'package:shared_preferences/shared_preferences.dart';

Future<String?> getToken() async {
  final prefs = await SharedPreferences.getInstance();
  
  // First check for temporary token (used during registration)
  final tempToken = prefs.getString('tempToken');
  if (tempToken != null) {
    return tempToken;
  }
  
  // Fall back to regular token
  return prefs.getString('token');
} 
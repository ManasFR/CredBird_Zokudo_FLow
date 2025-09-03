import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'card_load.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';

class AadhaarVerificationForm extends StatefulWidget {
  final String? userHashId; // Made userHashId optional

  const AadhaarVerificationForm({super.key, this.userHashId});

  @override
  State<AadhaarVerificationForm> createState() =>
      _AadhaarVerificationFormState();
}

class _AadhaarVerificationFormState extends State<AadhaarVerificationForm> {
  final TextEditingController cinController = TextEditingController();
  final TextEditingController gstinController = TextEditingController();
  final TextEditingController aadhaarController = TextEditingController();
  final TextEditingController captchaController = TextEditingController();
  final TextEditingController kitNumberController = TextEditingController();
  final TextEditingController businessIdController = TextEditingController();

  String selectedSignatory = 'AKASH KHATRI';
  String selectedCardType = 'VIRTUALGPR';
  String? _userHashId; // To store fetched or passed userHashId

  @override
  void initState() {
    super.initState();
    // Pre-fill some default values
    kitNumberController.text = "858029044";
    businessIdController.text = "CREDBIRDZOKUDO";

    // Fetch userHashId from Supabase if not provided
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchUserHashId();
    });
  }

  Future<void> _fetchUserHashId() async {
    if (widget.userHashId != null) {
      // If userHashId is provided (new user from VerifyContactForm), use it
      setState(() {
        _userHashId = widget.userHashId;
      });
      debugPrint('Using provided userHashId: $_userHashId');
      return;
    }

    // Fetch user email from AuthViewModel
    final authViewModel = Provider.of<AuthViewModel>(context, listen: false);
    final userEmail = authViewModel.userEmail;

    if (userEmail != null && userEmail.isNotEmpty) {
      try {
        // Check if user_email exists in zokudo_customer_reg table and fetch user_hash_id
        final response =
            await Supabase.instance.client
                .from('zokudo_customer_reg')
                .select('user_hash_id')
                .eq('user_email', userEmail.trim().toLowerCase())
                .maybeSingle();

        if (response != null && response['user_hash_id'] != null) {
          setState(() {
            _userHashId = response['user_hash_id'].toString();
          });
          debugPrint('Fetched userHashId from Supabase: $_userHashId');
        } else {
          debugPrint('No user_hash_id found for email: $userEmail');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error: No user hash ID found')),
          );
        }
      } catch (e) {
        debugPrint('Error fetching user_hash_id from Supabase: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching user details: $e')),
        );
      }
    } else {
      debugPrint('No user email found in AuthViewModel');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: No user email found')),
      );
    }
  }

  Future<String?> _fetchAuthToken() async {
    final baseUrl = dotenv.env['BASE_URL'];
    final programUrl = dotenv.env['PROGRAM_URL'];
    final username = dotenv.env['ZOKUDO_USER'];
    final password = dotenv.env['ZOKUDO_PASS'];

    if (baseUrl == null ||
        programUrl == null ||
        username == null ||
        password == null) {
      debugPrint('Error: API configuration missing in .env file');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: API configuration missing in .env file'),
        ),
      );
      return null;
    }

    final tokenUrl = '$baseUrl/product-service/token/createToken';
    final headers = {
      'ProgramUrl': programUrl,
      'Authorization':
          'Basic ${base64Encode(utf8.encode('$username:$password'))}',
    };

    try {
      final response = await http.get(Uri.parse(tokenUrl), headers: headers);

      debugPrint('Token Response - Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final responseBody = jsonDecode(response.body);
        final token = responseBody['authorizationToken']?.toString();
        if (token != null && token.startsWith('Bearer ')) {
          return token.replaceFirst('Bearer ', '');
        }
        return null;
      } else {
        debugPrint('Error fetching token: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('Error fetching token: $e');
      return null;
    }
  }

  Future<void> _createCard() async {
    // Validate required fields
    if (kitNumberController.text.isEmpty ||
        businessIdController.text.isEmpty ||
        _userHashId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please fill Kit Number, Business ID, and ensure user hash ID is available',
          ),
        ),
      );
      return;
    }

    // Fetch auth token
    final token = await _fetchAuthToken();
    if (token == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to get authorization token')),
      );
      return;
    }

    // Load base_url and program_url from .env
    final baseUrl = dotenv.env['BASE_URL'];
    final programUrl = dotenv.env['PROGRAM_URL'];

    if (baseUrl == null || programUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: API configuration missing')),
      );
      return;
    }

    // Prepare request body for Create Card API
    final Map<String, dynamic> requestBody = {
      'kitNumber': kitNumberController.text,
      'cardType': selectedCardType,
      'businessId': businessIdController.text,
    };

    // Create Card API call
    final createCardUrl = '$baseUrl/card-service/$programUrl/api/v1/createCard';
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'User-Hash-Id': _userHashId!, // Use fetched or provided userHashId
    };

    debugPrint('Create Card POST Request -');
    debugPrint('URL: $createCardUrl');
    debugPrint('Headers: ${JsonEncoder.withIndent('  ').convert(headers)}');
    debugPrint(
      'Request body: ${JsonEncoder.withIndent('  ').convert(requestBody)}',
    );

    try {
      final response = await http.post(
        Uri.parse(createCardUrl),
        headers: headers,
        body: jsonEncode(requestBody),
      );

      debugPrint('Create Card Response -');
      debugPrint('Status: ${response.statusCode}');
      debugPrint('Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = jsonDecode(response.body);

        // Store response in Supabase
        try {
          final authViewModel = Provider.of<AuthViewModel>(
            context,
            listen: false,
          );
          final userEmail = authViewModel.userEmail;

          if (userEmail != null && userEmail.isNotEmpty) {
            await Supabase.instance.client.from('create_card_zokudo').insert({
              'user_email': userEmail.trim().toLowerCase(),
              'user_hash_id': _userHashId,
              'card_hash_id': responseBody['body']['cardHashId']?.toString(),
              'proxy_number': responseBody['body']['proxyNumber']?.toString(),
              'total_execution_time':
                  responseBody['body']['totalExecutionTime']?.toString(),
              'success': responseBody['body']['success'],
              'status': responseBody['body']['status']?.toString(),
              'card_cost': responseBody['body']['cardCost']?.toDouble(),
              'program_balance':
                  responseBody['body']['programBalance']?.toDouble(),
            });
            debugPrint(
              'Data stored in create_card_zokudo table for $userEmail',
            );
          } else {
            debugPrint('Error: No user email found for storing in Supabase');
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Error: No user email found')),
            );
          }
        } catch (e) {
          debugPrint('Error storing data in Supabase: $e');
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error storing data: $e')));
        }

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Card created successfully!')));
        // Extract proxyCardNumber from response
        final proxyCardNumber = responseBody['body']['proxyNumber']?.toString();

        if (proxyCardNumber != null) {
          // Redirect to CardLoadForm with userHashId and proxyCardNumber
          Navigator.push(
            context,
            MaterialPageRoute(
              builder:
                  (context) => CardLoadForm(
                    userHashId: _userHashId!,
                    proxyCardNumber: proxyCardNumber,
                  ),
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Card creation failed: ${response.statusCode}'),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error creating card: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error creating card: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Create Card")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 20),
            Text(
              "Create Card",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            _textField("Kit Number", kitNumberController),
            SizedBox(height: 16),
            _dropdownField("Card Type", selectedCardType, [
              "VIRTUALGPR",
              "GPR",
            ]),
            SizedBox(height: 16),
            _textField("Business ID", businessIdController),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: _createCard,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: Text("Create Card", style: TextStyle(color: Colors.white)),
            ),
            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _textField(
    String label,
    TextEditingController controller, {
    String? hint,
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(),
      ),
    );
  }

  Widget _dropdownField(String label, String currentValue, List<String> items) {
    return DropdownButtonFormField<String>(
      value: currentValue,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(),
      ),
      items:
          items.map((String value) {
            return DropdownMenuItem<String>(value: value, child: Text(value));
          }).toList(),
      onChanged: (String? newValue) {
        setState(() {
          selectedCardType = newValue!;
        });
      },
    );
  }
}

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
      backgroundColor: const Color(0xFF1E88E5),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E88E5),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          "My card",
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w500,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: Container(
        margin: const EdgeInsets.only(top: 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Column(
          children: [
            // Header Section
            Container(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Create Card",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Mandatory for all step",
                        style: TextStyle(fontSize: 14, color: Colors.grey),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Form Section
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Card Details",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 20),

                    _modernTextField("Kit Number", kitNumberController),
                    const SizedBox(height: 16),

                    _modernDropdownField("Card Type", selectedCardType, [
                      "VIRTUALGPR",
                      "GPR",
                    ]),
                    const SizedBox(height: 16),

                    _modernTextField("Business ID", businessIdController),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),

            // Submit Button
            Container(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _createCard,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E88E5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    "Create Card",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modernTextField(
    String label,
    TextEditingController controller, {
    String? hint,
    bool isPassword = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      style: const TextStyle(fontSize: 16, color: Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        hintText: hint,
        hintStyle: TextStyle(fontSize: 16, color: Colors.grey.shade400),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF1E88E5), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        fillColor: Colors.white,
        filled: true,
      ),
    );
  }

  Widget _modernDropdownField(
    String label,
    String currentValue,
    List<String> items,
  ) {
    return DropdownButtonFormField<String>(
      value: currentValue,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(fontSize: 14, color: Colors.grey.shade600),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFF1E88E5), width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        fillColor: Colors.white,
        filled: true,
      ),
      items:
          items.map((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(
                value,
                style: const TextStyle(fontSize: 16, color: Colors.black87),
              ),
            );
          }).toList(),
      onChanged: (String? newValue) {
        setState(() {
          selectedCardType = newValue!;
        });
      },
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

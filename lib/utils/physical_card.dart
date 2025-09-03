import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PhysicalCardRequest extends StatefulWidget {
  final String userHashId;
  final String proxyCardNumber;
  final String pocketName;

  const PhysicalCardRequest({
    super.key,
    required this.userHashId,
    required this.proxyCardNumber,
    required this.pocketName,
  });

  @override
  State<PhysicalCardRequest> createState() => _PhysicalCardRequestState();
}

class _PhysicalCardRequestState extends State<PhysicalCardRequest> {
  final TextEditingController mobileController = TextEditingController();
  final TextEditingController address1Controller = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController stateController = TextEditingController();
  final TextEditingController countryController = TextEditingController();
  final TextEditingController pinCodeController = TextEditingController();
  final TextEditingController orderNoController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Pre-fill default values if needed
    mobileController.text = "5211121254"; // Ye Card Load response se liya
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

  Future<void> _requestPhysicalCard() async {
    // Validate required fields
    if (mobileController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill Mobile Number')),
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

    final baseUrl = dotenv.env['BASE_URL'];
    final programUrl = dotenv.env['PROGRAM_URL'];

    if (baseUrl == null || programUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: API configuration missing')),
      );
      return;
    }

    // Prepare request body for Physical Card API
    final Map<String, dynamic> requestBody = {
      'mobile': mobileController.text,
      'customerHashId': widget.userHashId,
      'kitNumber': widget.proxyCardNumber,
      'pocketName': "DEFAULT",
      'orderNo':
          orderNoController.text.isNotEmpty ? orderNoController.text : null,
      'address': {
        'address1':
            address1Controller.text.isNotEmpty ? address1Controller.text : null,
        'city': cityController.text.isNotEmpty ? cityController.text : null,
        'state': stateController.text.isNotEmpty ? stateController.text : null,
        'country':
            countryController.text.isNotEmpty ? countryController.text : null,
        'pinCode':
            pinCodeController.text.isNotEmpty ? pinCodeController.text : null,
      },
    };

    // Remove null values from address if empty
    requestBody['address'].removeWhere((key, value) => value == null);
    if (requestBody['address'].isEmpty) {
      requestBody.remove('address');
    }
    if (requestBody['orderNo'] == null) {
      requestBody.remove('orderNo');
    }

    // Physical Card API call
    final physicalCardUrl =
        '$baseUrl/card-service/$programUrl/api/v1/requestPhysicalCard';
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };

    debugPrint('Physical Card POST Request -');
    debugPrint('URL: $physicalCardUrl');
    debugPrint('Headers: ${JsonEncoder.withIndent('  ').convert(headers)}');
    debugPrint(
      'Request body: ${JsonEncoder.withIndent('  ').convert(requestBody)}',
    );

    try {
      final response = await http.post(
        Uri.parse(physicalCardUrl),
        headers: headers,
        body: jsonEncode(requestBody),
      );

      debugPrint('Physical Card Response -');
      debugPrint('Status: ${response.statusCode}');
      debugPrint('Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Physical card requested successfully!'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Physical card request failed: ${response.statusCode}',
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error requesting physical card: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error requesting physical card: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Request Physical Card")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Container(
            //   padding: const EdgeInsets.all(12),
            //   decoration: BoxDecoration(
            //     color: Colors.blue.shade50,
            //     border: Border.all(color: Colors.blue.shade200),
            //     borderRadius: BorderRadius.circular(8),
            //   ),
            //   child: Column(
            //     crossAxisAlignment: CrossAxisAlignment.start,
            //     children: [
            //       const Text(
            //         "User Hash ID:",
            //         style: TextStyle(fontWeight: FontWeight.bold),
            //       ),
            //       Text(widget.userHashId),
            //       const SizedBox(height: 10),
            //       const Text(
            //         "Proxy Card Number:",
            //         style: TextStyle(fontWeight: FontWeight.bold),
            //       ),
            //       Text(widget.proxyCardNumber),
            //       const SizedBox(height: 10),
            //       const Text(
            //         "Pocket Name:",
            //         style: TextStyle(fontWeight: FontWeight.bold),
            //       ),
            //       Text(widget.pocketName),
            //     ],
            //   ),
            // ),
            const SizedBox(height: 20),
            const Text(
              "Request Physical Card",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _textField(
              "Mobile Number",
              mobileController,
              hint: "e.g. 5211121254",
            ),
            const SizedBox(height: 16),
            _textField(
              "Order Number (Optional)",
              orderNoController,
              hint: "e.g. ORDER123",
            ),
            const SizedBox(height: 16),
            _textField(
              "Address Line 1 (Optional)",
              address1Controller,
              hint: "e.g. 123 Main St",
            ),
            const SizedBox(height: 16),
            _textField("City (Optional)", cityController, hint: "e.g. Mumbai"),
            const SizedBox(height: 16),
            _textField(
              "State (Optional)",
              stateController,
              hint: "e.g. Maharashtra",
            ),
            const SizedBox(height: 16),
            _textField(
              "Country (Optional)",
              countryController,
              hint: "e.g. India",
            ),
            const SizedBox(height: 16),
            _textField(
              "Pin Code (Optional)",
              pinCodeController,
              hint: "e.g. 400001",
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _requestPhysicalCard,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: const Text(
                "Request Physical Card",
                style: TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(height: 40),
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
        border: const OutlineInputBorder(),
      ),
    );
  }
}

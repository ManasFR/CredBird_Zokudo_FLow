import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'create_card.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';
import 'package:hyperkyc_flutter/hyperkyc_config.dart'; // Added
import 'package:hyperkyc_flutter/hyperkyc_result.dart'; // Added
import 'package:hyperkyc_flutter/hyperkyc_flutter.dart'; // Added
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: HypervergeKycForm(
        userHashId: 'initial_hash_id',
      ), // Replace with actual hashId
    );
  }
}

class HypervergeKycForm extends StatefulWidget {
  final String userHashId;
  final String? customerName;
  final String? mobile;

  const HypervergeKycForm({
    super.key,
    required this.userHashId,
    this.customerName,
    this.mobile,
  });

  @override
  State<HypervergeKycForm> createState() => _HypervergeKycFormState();
}

class _HypervergeKycFormState extends State<HypervergeKycForm> {
  final TextEditingController customerNameController = TextEditingController();
  final TextEditingController customerIdentifierController =
      TextEditingController();
  final TextEditingController customerHashIdController =
      TextEditingController();
  final TextEditingController mobileController = TextEditingController();

  @override
  void initState() {
    super.initState();
    customerHashIdController.text = widget.userHashId;
    if (widget.customerName != null) {
      customerNameController.text = widget.customerName!;
    }
    if (widget.mobile != null) {
      mobileController.text = widget.mobile!;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prefillDetails();
    });
  }

  Future<void> _prefillDetails() async {
    final authViewModel = Provider.of<AuthViewModel>(context, listen: false);
    final userEmail = authViewModel.userEmail;

    if (userEmail != null && userEmail.isNotEmpty) {
      customerIdentifierController.text = userEmail;
      try {
        final response =
            await Supabase.instance.client
                .from('passport_details')
                .select('given_names, surname, mobile')
                .eq('user_email', userEmail.trim().toLowerCase())
                .maybeSingle();

        if (response != null) {
          setState(() {
            if (customerNameController.text.isEmpty) {
              customerNameController.text =
                  '${response['given_names'] ?? ''} ${response['surname'] ?? ''}'
                      .trim();
            }
            if (mobileController.text.isEmpty) {
              mobileController.text = response['mobile']?.toString() ?? '';
            }
          });
        }
      } catch (e) {
        debugPrint('Error prefetching details: $e');
      }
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

    debugPrint('Token Request -');
    debugPrint('URL: $tokenUrl');
    debugPrint('Headers: ${JsonEncoder.withIndent('  ').convert(headers)}');

    try {
      final response = await http.get(Uri.parse(tokenUrl), headers: headers);

      debugPrint('Token Response -');
      debugPrint('Status: ${response.statusCode}');
      debugPrint('Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseBody = jsonDecode(response.body);
        final token = responseBody['authorizationToken']?.toString();
        if (token != null && token.startsWith('Bearer ')) {
          return token.replaceFirst('Bearer ', '');
        }
        debugPrint('Error: No valid authorizationToken found in response');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Error: No valid authorizationToken found in response',
            ),
          ),
        );
        return null;
      } else {
        debugPrint(
          'Error fetching token: ${response.statusCode} - ${response.body}',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error fetching token: ${response.statusCode} - ${response.body}',
            ),
          ),
        );
        return null;
      }
    } catch (e) {
      debugPrint('Error fetching token: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error fetching token: $e')));
      return null;
    }
  }

  Future<void> _submitForm() async {
    if (customerNameController.text.isEmpty ||
        customerIdentifierController.text.isEmpty ||
        customerHashIdController.text.isEmpty ||
        mobileController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    final token = await _fetchAuthToken();
    if (token == null) return;

    final baseUrl = dotenv.env['BASE_URL'];
    final programUrl = dotenv.env['PROGRAM_URL'];

    if (baseUrl == null || programUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: API configuration missing in .env file'),
        ),
      );
      return;
    }

    final postUrl =
        '$baseUrl/customer-service/$programUrl/api/v1/generateKycRequest';
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };

    final requestBody = {
      'customerName': customerNameController.text,
      'customerIdentifier': customerIdentifierController.text,
      'customerHashId': customerHashIdController.text,
      'mobile': mobileController.text,
      'requestIssuer': 'hyperVerge',
    };

    debugPrint('KYC Request -');
    debugPrint('URL: $postUrl');
    debugPrint('Headers: ${JsonEncoder.withIndent('  ').convert(headers)}');
    debugPrint('Body: ${JsonEncoder.withIndent('  ').convert(requestBody)}');

    try {
      final response = await http.post(
        Uri.parse(postUrl),
        headers: headers,
        body: jsonEncode(requestBody),
      );

      debugPrint('KYC Response -');
      debugPrint('Status: ${response.statusCode}');
      debugPrint('Body: ${response.body}');

      if (response.statusCode == 200) {
        final responseBody = jsonDecode(response.body);
        final details = responseBody['details'];
        final transactionId = details['transactionId'];
        final workflowId = details['workflowId'];

        final appId = dotenv.env['appId'];
        final appKey = dotenv.env['appKey'];

        if (appId == null || appKey == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error: appId or appKey missing in .env'),
            ),
          );
          return;
        }

        var hyperKycConfig = HyperKycConfig.fromAppIdAppKey(
          appId: appId,
          appKey: appKey,
          workflowId: workflowId,
          transactionId: transactionId,
        );

        debugPrint('SDK Config -');
        debugPrint('appId: $appId');
        debugPrint('appKey: $appKey');
        debugPrint('workflowId: $workflowId');
        debugPrint('transactionId: $transactionId');

        // Check and request camera permission
        var status = await Permission.camera.request();
        if (status.isGranted) {
          HyperKycResult result = await HyperKyc.launch(
            hyperKycConfig: hyperKycConfig,
          );
          debugPrint('Full KYC Result: $result');

          String? statusValue = result.status?.value;
          switch (statusValue) {
            case 'auto_approved':
              debugPrint('KYC Success: Auto Approved');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('KYC Success: Auto Approved')),
              );
              // Redirect to AadhaarVerificationForm
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder:
                      (context) => AadhaarVerificationForm(
                        userHashId: customerHashIdController.text,
                      ),
                ),
              );
              break;
            case 'auto_declined':
              debugPrint('KYC Success: Auto Declined');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('KYC Success: Auto Declined')),
              );
              break;
            case 'needs_review':
              debugPrint('KYC Success: Needs Review');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('KYC Success: Needs Review')),
              );
              break;
            case 'error':
              debugPrint('KYC Failure: Error');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('KYC Failure: Error')),
              );
              break;
            case 'user_cancelled':
              debugPrint('KYC Cancelled by User');
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('KYC Cancelled by User')),
              );
              break;
            default:
              debugPrint(
                'KYC Result: Contact HyperVerge, Status: $statusValue',
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'KYC Result: Contact HyperVerge, Status: $statusValue',
                  ),
                ),
              );
          }
        } else {
          debugPrint('Camera permission denied');
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Camera permission denied')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${response.statusCode} - ${response.body}'),
          ),
        );
      }
    } catch (e) {
      debugPrint('Launch Error: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KYC Form')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Enter details for KYC Request",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),
              _textField("Customer Name", customerNameController),
              const SizedBox(height: 16),
              _textField(
                "Customer Identifier (Email)",
                customerIdentifierController,
              ),
              // const SizedBox(height: 16),
              // _textField("Customer Hash ID", customerHashIdController),
              const SizedBox(height: 16),
              _textField(
                "Mobile Number",
                mobileController,
                hint: "e.g. 9876543210",
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    child: const Text("Previous"),
                  ),
                  ElevatedButton(
                    onPressed: _submitForm,
                    child: const Text("Submit KYC Request"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _textField(
    String label,
    TextEditingController controller, {
    String? hint,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

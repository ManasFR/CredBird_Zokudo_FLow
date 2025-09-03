import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'physical_card.dart';
import 'user_card.dart';
import 'package:credbird/viewmodel/authentication_provider.dart'; // Import AuthViewModel

class CardLoadForm extends StatefulWidget {
  final String userHashId;
  final String proxyCardNumber;

  const CardLoadForm({
    super.key,
    required this.userHashId,
    required this.proxyCardNumber,
  });

  @override
  State<CardLoadForm> createState() => _CardLoadFormState();
}

class _CardLoadFormState extends State<CardLoadForm> {
  final TextEditingController amountController = TextEditingController();
  final TextEditingController pocketNameController = TextEditingController();
  final TextEditingController clientHashIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    pocketNameController.text = "DEFAULT";
    clientHashIdController.text = "test_client_hash";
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

  Future<void> _loadCard() async {
    if (amountController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please fill Amount')));
      return;
    }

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

    final Map<String, dynamic> requestBody = {
      'amount': double.parse(amountController.text),
      'fundingChannel': 'prefund',
      'currencyCode': 'INR',
      'bulkTransactionType': 'SINGLE_LOAD',
      'pocketName': pocketNameController.text,
      'clientHashId': 'c9e38d0f-48c5-4544-9a0d-cbc1b93fc359',
      'proxyCardNumber': widget.proxyCardNumber,
      'customerHashId': widget.userHashId,
      'accountType': 'CARD',
    };

    final loadCardUrl = '$baseUrl/wallet-service/$programUrl/api/v1/loadWallet';
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };

    debugPrint('Card Load POST Request -');
    debugPrint('URL: $loadCardUrl');
    debugPrint('Headers: ${JsonEncoder.withIndent('  ').convert(headers)}');
    debugPrint(
      'Request body: ${JsonEncoder.withIndent('  ').convert(requestBody)}',
    );

    try {
      final response = await http.post(
        Uri.parse(loadCardUrl),
        headers: headers,
        body: jsonEncode(requestBody),
      );
      debugPrint('Card Load Response -');
      debugPrint('Status: ${response.statusCode}');
      debugPrint('Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = jsonDecode(response.body);
        final loadData =
            responseBody[0]; // Response is an array, take first item

        // Store response in Supabase
        try {
          final authViewModel = Provider.of<AuthViewModel>(
            context,
            listen: false,
          );
          final userEmail = authViewModel.userEmail;

          if (userEmail != null && userEmail.isNotEmpty) {
            await Supabase.instance.client.from('card_load_zokudo').insert({
              'user_email': userEmail.trim().toLowerCase(),
              'user_hash_id': widget.userHashId,
              'proxy_card_number': widget.proxyCardNumber,
              'system_reference_number':
                  loadData['systemReferenceNumber']?.toString(),
              'source_amount': loadData['sourceAmount']?.toDouble(),
              'currency_code': loadData['currencyCode']?.toString(),
              'destination_amount': loadData['destinationAmount']?.toDouble(),
              'status': loadData['status']?.toString(),
              'total_execution_time':
                  loadData['totalExecutionTime']?.toString(),
              'name': loadData['name']?.toString(),
              'mobile': loadData['mobile']?.toString(),
              'email': loadData['email']?.toString(),
              'wallet_name': loadData['walletName']?.toString(),
              'amount_loaded': loadData['amountLoaded']?.toDouble(),
              'loading_status': loadData['loadingStatus']?.toString(),
            });
            debugPrint('Data stored in card_load_zokudo table for $userEmail');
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

        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              backgroundColor: Colors.green[50],
              title: const Text(
                'Card Loaded Successfully!',
                style: TextStyle(
                  color: Colors.green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: const Text('Do you want to apply for a physical card?'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) => UserCard(
                              userHashId: widget.userHashId,
                              proxyCardNumber: widget.proxyCardNumber,
                            ),
                      ),
                      (route) => false,
                    );
                  },
                  child: const Text('No', style: TextStyle(color: Colors.red)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) => PhysicalCardRequest(
                              userHashId: widget.userHashId,
                              proxyCardNumber: widget.proxyCardNumber,
                              pocketName: pocketNameController.text,
                            ),
                      ),
                    );
                  },
                  child: const Text(
                    'Yes',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Card load failed: ${response.statusCode}')),
        );
      }
    } catch (e) {
      debugPrint('Error loading card: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading card: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Card Load")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(height: 20),
            Text(
              "Load Card",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 16),
            _textField("Amount", amountController, hint: "e.g. 1000"),
            SizedBox(height: 16),
            _textField("Pocket Name", pocketNameController),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadCard,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              child: Text("Load Card", style: TextStyle(color: Colors.white)),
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
}

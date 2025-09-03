import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'create_card.dart';
import 'hyperge_kyc.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';

class VerifyContactForm extends StatefulWidget {
  final String? userHashId; // Add this parameter

  const VerifyContactForm({super.key, this.userHashId}); // Update constructor

  @override
  State<VerifyContactForm> createState() => _VerifyContactFormState();
}

class _VerifyContactFormState extends State<VerifyContactForm> {
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController preferredNameController = TextEditingController();
  final TextEditingController mobileCountryCodeController =
      TextEditingController();
  final TextEditingController mobileController = TextEditingController();
  final TextEditingController birthdayController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController titleController = TextEditingController();
  final TextEditingController genderController = TextEditingController();
  final TextEditingController idTypeController = TextEditingController();
  final TextEditingController idNumberController = TextEditingController();
  final TextEditingController countryOfIssueController =
      TextEditingController();
  final TextEditingController idExpiryDateController = TextEditingController();
  final TextEditingController address1Controller = TextEditingController();
  final TextEditingController address2Controller = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController stateController = TextEditingController();
  final TextEditingController countryController = TextEditingController();
  final TextEditingController zipCodeController = TextEditingController();
  final TextEditingController clientCodeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _fetchPassportDetails();
    });
  }

  Future<void> _fetchPassportDetails() async {
    final authViewModel = Provider.of<AuthViewModel>(context, listen: false);
    final userEmail = authViewModel.userEmail;

    if (userEmail != null && userEmail.isNotEmpty) {
      try {
        final response =
            await Supabase.instance.client
                .from('passport_details')
                .select(
                  'given_names, surname, date_of_birth, sex, passport_number, country, expiry_date',
                )
                .eq('user_email', userEmail.trim().toLowerCase())
                .maybeSingle();

        if (response != null) {
          setState(() {
            firstNameController.text =
                response['given_names']?.toString() ?? '';
            lastNameController.text = response['surname']?.toString() ?? '';
            birthdayController.text =
                response['date_of_birth']?.toString() ?? '';
            emailController.text = userEmail;
            genderController.text = response['sex']?.toString() ?? '';
            idNumberController.text =
                response['passport_number']?.toString() ?? '';
            countryOfIssueController.text =
                response['country']?.toString() ?? '';
            idExpiryDateController.text =
                response['expiry_date']?.toString() ?? '';
            if (firstNameController.text.isNotEmpty &&
                lastNameController.text.isNotEmpty) {
              preferredNameController.text =
                  '${firstNameController.text} ${lastNameController.text}';
            } else if (firstNameController.text.isNotEmpty) {
              preferredNameController.text = firstNameController.text;
            }
          });
        }
      } catch (e) {
        debugPrint('Error fetching passport details: $e');
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error fetching details: $e')));
      }
    } else {
      debugPrint('No user email found in AuthViewModel');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please verify your email first')),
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
    // Validate required fields
    if (firstNameController.text.isEmpty ||
        lastNameController.text.isEmpty ||
        preferredNameController.text.isEmpty ||
        mobileCountryCodeController.text.isEmpty ||
        mobileController.text.isEmpty ||
        birthdayController.text.isEmpty ||
        emailController.text.isEmpty ||
        titleController.text.isEmpty ||
        genderController.text.isEmpty ||
        idTypeController.text.isEmpty ||
        idNumberController.text.isEmpty ||
        countryOfIssueController.text.isEmpty ||
        address1Controller.text.isEmpty ||
        address2Controller.text.isEmpty ||
        cityController.text.isEmpty ||
        stateController.text.isEmpty ||
        countryController.text.isEmpty ||
        zipCodeController.text.isEmpty) {
      debugPrint('Validation Error: Please fill all required fields');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    // Fetch auth token
    final token = await _fetchAuthToken();
    if (token == null) {
      debugPrint('Token Fetch Failed: Stopping form submission');
      return;
    }

    // Load base_url and program_url from .env
    final baseUrl = dotenv.env['BASE_URL'];
    final programUrl = dotenv.env['PROGRAM_URL'];

    if (baseUrl == null || programUrl == null) {
      debugPrint('Error: API configuration missing in .env file');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: API configuration missing in .env file'),
        ),
      );
      return;
    }

    // Prepare request body
    final Map<String, dynamic> requestBody = {
      'firstName': firstNameController.text,
      'lastName': lastNameController.text,
      'preferredName': preferredNameController.text,
      'mobileCountryCode': mobileCountryCodeController.text,
      'mobile': mobileController.text,
      'birthday': birthdayController.text,
      'email': emailController.text,
      'title': titleController.text,
      'gender': genderController.text,
      'idType': idTypeController.text,
      'idNumber': idNumberController.text,
      'countryOfIssue': countryOfIssueController.text,
      'idExpiryDate': idExpiryDateController.text,
      'address1': address1Controller.text,
      'address2': address2Controller.text,
      'city': cityController.text,
      'state': stateController.text,
      'country': countryController.text,
      'zipCode': zipCodeController.text,
      'clientCode': clientCodeController.text,
    };

    // Print request body to terminal
    final postUrl =
        '$baseUrl/customer-service/$programUrl/api/v1/customerRegistration';
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Loggedinuserhashid': const Uuid().v4(),
    };

    debugPrint('POST Request -');
    debugPrint('URL: $postUrl');
    debugPrint('Headers: ${JsonEncoder.withIndent('  ').convert(headers)}');
    debugPrint('Request body -');
    debugPrint(JsonEncoder.withIndent('  ').convert(requestBody));

    // API call
    try {
      final response = await http.post(
        Uri.parse(postUrl),
        headers: headers,
        body: jsonEncode(requestBody),
      );

      // Print response body to terminal
      debugPrint('POST Response -');
      debugPrint('Status: ${response.statusCode}');
      debugPrint('Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Success: Parse response and extract userHashId
        try {
          final responseBody = jsonDecode(response.body);
          final userHashId = responseBody['userHashId']?.toString();

          // Store response in Supabase
          try {
            final authViewModel = Provider.of<AuthViewModel>(
              context,
              listen: false,
            );
            final userEmail = authViewModel.userEmail;

            if (userEmail != null && userEmail.isNotEmpty) {
              await Supabase.instance.client
                  .from('zokudo_customer_reg')
                  .insert({
                    'user_email': userEmail.trim().toLowerCase(),
                    'user_hash_id': responseBody['userHashId']?.toString(),
                    'wallet_id': responseBody['walletId']?.toString(),
                    'total_execution_time':
                        responseBody['totalExecutionTime']?.toString(),
                    'kyc_status': responseBody['kycStatus']?.toString(),
                    'success': responseBody['success'],
                    'status': responseBody['status']?.toString(),
                  });
              debugPrint(
                'Data stored in zokudo_customer_reg table for $userEmail',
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

          if (userHashId != null && userHashId.isNotEmpty) {
            // Navigate to next screen with the userHashId from API response and prefill data
            Navigator.push(
              context,
              MaterialPageRoute(
                builder:
                    (context) => HypervergeKycForm(
                      userHashId: userHashId,
                      customerName: preferredNameController.text,
                      mobile: mobileController.text,
                    ),
              ),
            );
          } else {
            // Handle the case where userHashId is not in the response
            debugPrint('Error: User hash ID not found in API response');
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Error: User hash ID not found in API response'),
              ),
            );
          }
        } catch (e) {
          debugPrint('Error parsing response: $e');
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error parsing response: $e')));
        }
      } else {
        // Error handling
        debugPrint('Error: ${response.statusCode} - ${response.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${response.statusCode} - ${response.body}'),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error submitting form: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error submitting form: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Enter details for customer registration",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            SizedBox(height: 16),
            // Personal Details
            Text(
              "Personal Details",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            _dropdownField("Title", titleController, [
              "Mr",
              "Mrs",
            ], hint: "Mr/Mrs"),
            SizedBox(height: 16),
            _textField("First Name", firstNameController),
            SizedBox(height: 16),
            _textField("Last Name", lastNameController),
            SizedBox(height: 16),
            _textField("Preferred Name", preferredNameController),
            SizedBox(height: 16),
            _textField("Birthday", birthdayController, hint: "YYYY-MM-DD"),
            SizedBox(height: 16),
            _textField("Gender", genderController, hint: "M/F"),
            SizedBox(height: 16),
            // Contact Details
            Text(
              "Contact Details",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            _textField("Email", emailController),
            SizedBox(height: 16),
            _textField(
              "Mobile Country Code",
              mobileCountryCodeController,
              hint: "e.g. 91",
            ),
            SizedBox(height: 16),
            _textField(
              "Mobile Number",
              mobileController,
              hint: "10-digit number",
            ),
            SizedBox(height: 16),
            // Address Details
            Text(
              "Address Details",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            _textField("Address 1", address1Controller),
            SizedBox(height: 16),
            _textField("Address 2", address2Controller),
            SizedBox(height: 16),
            _textField("City", cityController),
            SizedBox(height: 16),
            _textField("State", stateController),
            SizedBox(height: 16),
            _textField("Country", countryController, hint: "e.g. India"),
            SizedBox(height: 16),
            _textField("Zip Code", zipCodeController),
            SizedBox(height: 16),
            // ID Details
            Text(
              "ID Details",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8),
            _dropdownField("ID Type", idTypeController, [
              "Aadhar",
              "PAN",
              "Passport",
            ], hint: "Aadhar/PAN/Passport"),
            SizedBox(height: 16),
            _textField("ID Number", idNumberController),
            SizedBox(height: 16),
            _textField(
              "Country of Issue",
              countryOfIssueController,
              hint: "e.g. India",
            ),
            SizedBox(height: 16),
            _textField(
              "ID Expiry Date",
              idExpiryDateController,
              hint: "Optional",
            ),
            SizedBox(height: 16),
            _textField("Client Code", clientCodeController, hint: "Optional"),
            SizedBox(height: 40),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: Text("Previous"),
                ),
                ElevatedButton(onPressed: _submitForm, child: Text("Next")),
              ],
            ),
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

  Widget _dropdownField(
    String label,
    TextEditingController controller,
    List<String> items, {
    String? hint,
  }) {
    return DropdownButtonFormField<String>(
      value: controller.text.isNotEmpty ? controller.text : null,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(),
      ),
      items:
          items.map((String value) {
            return DropdownMenuItem<String>(value: value, child: Text(value));
          }).toList(),
      onChanged: (String? newValue) {
        setState(() {
          controller.text = newValue ?? '';
        });
      },
    );
  }
}

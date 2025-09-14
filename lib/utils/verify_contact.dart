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
  final String? userHashId;

  const VerifyContactForm({super.key, this.userHashId});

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

    final token = await _fetchAuthToken();
    if (token == null) {
      debugPrint('Token Fetch Failed: Stopping form submission');
      return;
    }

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

    try {
      final response = await http.post(
        Uri.parse(postUrl),
        headers: headers,
        body: jsonEncode(requestBody),
      );

      debugPrint('POST Response -');
      debugPrint('Status: ${response.statusCode}');
      debugPrint('Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final responseBody = jsonDecode(response.body);
          final userHashId = responseBody['userHashId']?.toString();

          if (userHashId != null && userHashId.isNotEmpty) {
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
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(35)),
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "My Card",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold, // ya FontWeight.w800
                color: Colors.black87,
                letterSpacing: 0.2, // thoda tight feel
              ),
            ),

            SizedBox(height: 24),

            // Personal Details Section
            _buildSectionHeader("Personal Details"),
            SizedBox(height: 20),
            _dropdownField(
              "",
              titleController,
              ["Mr", "Mrs"],
              hint: "Mr/Mrs",
              isRequired: true,
            ),
            SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _textField(
                    "",
                    firstNameController,
                    hint: "First Name",
                    isRequired: true,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: _textField(
                    "",
                    lastNameController,
                    hint: "Last Name",
                    isRequired: true,
                  ),
                ),
              ],
            ),
            SizedBox(height: 20),
            _textField(
              "",
              preferredNameController,
              hint: "Preferred Name",
              isRequired: true,
            ),
            SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _textField(
                    "",
                    birthdayController,
                    hint: "YYYY-MM-DD",
                    isRequired: true,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: _dropdownField(
                    "",
                    genderController,
                    ["M", "F"],
                    hint: "M/F",
                    isRequired: true,
                  ),
                ),
              ],
            ),
            SizedBox(height: 32),

            // Contact Details Section
            _buildSectionHeader("Contact Details"),
            SizedBox(height: 20),
            _textField("", emailController, hint: "Email", isRequired: true),
            SizedBox(height: 20),
            Row(
              children: [
                SizedBox(
                  width: 80,
                  child: _textField(
                    "",
                    mobileCountryCodeController,
                    hint: "91",
                    isRequired: true,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: _textField(
                    "",
                    mobileController,
                    hint: "10-digit number",
                    isRequired: true,
                  ),
                ),
              ],
            ),
            SizedBox(height: 32),

            // Address Details Section
            _buildSectionHeader("Address Details"),
            SizedBox(height: 20),
            _textField(
              "",
              address1Controller,
              hint: "Address 1",
              isRequired: true,
            ),
            SizedBox(height: 20),
            _textField("", address2Controller, hint: "Address 2"),
            SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _textField(
                    "",
                    cityController,
                    hint: "City",
                    isRequired: true,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: _textField(
                    "",
                    stateController,
                    hint: "State",
                    isRequired: true,
                  ),
                ),
              ],
            ),
            SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _textField(
                    "",
                    countryController,
                    hint: "e.g. India",
                    isRequired: true,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: _textField(
                    "",
                    zipCodeController,
                    hint: "Zip Code",
                    isRequired: true,
                  ),
                ),
              ],
            ),
            SizedBox(height: 32),

            // ID Details Section
            _buildSectionHeader("ID Details"),
            SizedBox(height: 20),
            _dropdownField(
              "",
              idTypeController,
              ["Aadhar", "PAN", "Passport"],
              hint: "Aadhar/PAN/Passport",
              isRequired: true,
            ),
            SizedBox(height: 20),
            _textField(
              "",
              idNumberController,
              hint: "ID Number",
              isRequired: true,
            ),
            SizedBox(height: 20),
            _textField(
              "",
              countryOfIssueController,
              hint: "e.g. India",
              isRequired: true,
            ),
            SizedBox(height: 20),
            _textField("", idExpiryDateController, hint: "Optional"),
            SizedBox(height: 20),
            _textField("", clientCodeController, hint: "Optional"),
            SizedBox(height: 40),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(color: Colors.grey[300]!),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      "Previous",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _submitForm,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 55, 161, 255),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: Text(
                      "Next",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 223, 240, 255),
        borderRadius: BorderRadius.circular(0),
        border: Border.all(color: const Color.fromARGB(255, 223, 240, 255)),
      ),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.blue[800],
        ),
      ),
    );
  }

  Widget _textField(
    String label,
    TextEditingController controller, {
    String? hint,
    bool isPassword = false,
    bool isRequired = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8), // Label hatane ke liye space adjust
        TextField(
          controller: controller,
          obscureText: isPassword,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.blue[500]!, width: 2),
            ),
            filled: true,
            fillColor: Colors.grey[50],
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
      ],
    );
  }

  Widget _dropdownField(
    String label,
    TextEditingController controller,
    List<String> items, {
    String? hint,
    bool isRequired = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8), // Label hatane ke liye space adjust
        DropdownButtonFormField<String>(
          value:
              controller.text.isNotEmpty && items.contains(controller.text)
                  ? controller.text
                  : null,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.blue[500]!, width: 2),
            ),
            filled: true,
            fillColor: Colors.grey[50],
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          items:
              items.map((String value) {
                return DropdownMenuItem<String>(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
          onChanged: (String? newValue) {
            setState(() {
              controller.text = newValue ?? '';
            });
          },
          icon: Icon(Icons.keyboard_arrow_down, color: Colors.grey[600]),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';
import 'create_card.dart';
import 'verify_contact.dart';

class BusinessPanForm extends StatefulWidget {
  const BusinessPanForm({super.key});

  @override
  State<BusinessPanForm> createState() => _BusinessPanFormState();
}

class _BusinessPanFormState extends State<BusinessPanForm> {
  final TextEditingController firstNameController = TextEditingController();
  final TextEditingController lastNameController = TextEditingController();
  final TextEditingController preferredNameController = TextEditingController();
  final TextEditingController mobileCountryCodeController =
      TextEditingController(text: '91');
  final TextEditingController mobileController = TextEditingController();
  final TextEditingController birthdayController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController address1Controller = TextEditingController();
  final TextEditingController address2Controller = TextEditingController();
  final TextEditingController cityController = TextEditingController();
  final TextEditingController stateController = TextEditingController();
  final TextEditingController countryController = TextEditingController(
    text: 'India',
  );
  final TextEditingController zipCodeController = TextEditingController();
  final TextEditingController idNumberController = TextEditingController();
  final TextEditingController idExpiryDateController = TextEditingController();
  final TextEditingController clientCodeController = TextEditingController();

  String selectedTitle = 'Mr';
  String selectedGender = 'M';
  String selectedIdType = 'Aadhar';
  String selectedCountryOfIssue = 'India';

  final List<String> titles = ['Mr', 'Mrs'];
  final List<String> genders = ['M', 'F'];
  final List<String> idTypes = ['Aadhar', 'PAN', 'Passport'];

  @override
  void initState() {
    super.initState();
    // Fetch passport details and pre-fill form fields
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
            // Map passport_details to API fields
            firstNameController.text =
                response['given_names']?.toString() ?? '';
            lastNameController.text = response['surname']?.toString() ?? '';
            birthdayController.text =
                response['date_of_birth']?.toString() ?? '';
            emailController.text = userEmail; // From AuthViewModel
            selectedGender = response['sex']?.toString() == 'F' ? 'F' : 'M';
            idNumberController.text =
                response['passport_number']?.toString() ?? '';
            selectedCountryOfIssue = response['country']?.toString() ?? 'India';
            idExpiryDateController.text =
                response['expiry_date']?.toString() ?? '';
            // Set preferredName as combination of firstName and lastName if available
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Customer Registration")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// SECTION 1: PERSONAL DETAILS
            _sectionHeader("1. Personal Details"),
            const SizedBox(height: 16),
            _textField(
              "First Name",
              firstNameController,
              hint: "Enter your first name",
            ),
            const SizedBox(height: 16),
            _textField(
              "Last Name",
              lastNameController,
              hint: "Enter your last name",
            ),
            const SizedBox(height: 16),
            _textField(
              "Preferred Name",
              preferredNameController,
              hint: "Enter your preferred name or nickname",
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedTitle,
              decoration: const InputDecoration(
                labelText: "Title",
                border: OutlineInputBorder(),
              ),
              items:
                  titles.map((title) {
                    return DropdownMenuItem<String>(
                      value: title,
                      child: Text(title),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedTitle = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedGender,
              decoration: const InputDecoration(
                labelText: "Gender",
                border: OutlineInputBorder(),
              ),
              items:
                  genders.map((gender) {
                    return DropdownMenuItem<String>(
                      value: gender,
                      child: Text(gender == 'M' ? 'Male' : 'Female'),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedGender = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            _textField(
              "Birthday (YYYY-MM-DD)",
              birthdayController,
              hint: "e.g., 1981-05-01",
            ),
            const SizedBox(height: 16),
            _textField("Email", emailController, hint: "Enter your email"),
            const SizedBox(height: 32),

            /// SECTION 2: CONTACT DETAILS
            _sectionHeader("2. Contact Details"),
            const SizedBox(height: 16),
            _textField(
              "Mobile Country Code",
              mobileCountryCodeController,
              hint: "e.g., 91",
            ),
            const SizedBox(height: 16),
            _textField(
              "Mobile Number",
              mobileController,
              hint: "Enter 10-digit mobile number",
            ),
            const SizedBox(height: 16),
            _textField(
              "Address Line 1",
              address1Controller,
              hint: "Enter address line 1",
            ),
            const SizedBox(height: 16),
            _textField(
              "Address Line 2",
              address2Controller,
              hint: "Enter address line 2",
            ),
            const SizedBox(height: 16),
            _textField("City", cityController, hint: "Enter your city"),
            const SizedBox(height: 16),
            _textField("State", stateController, hint: "Enter your state"),
            const SizedBox(height: 16),
            _textField("Country", countryController, hint: "e.g., India"),
            const SizedBox(height: 16),
            _textField(
              "Zip Code",
              zipCodeController,
              hint: "Enter your zip code",
            ),
            const SizedBox(height: 32),

            /// SECTION 3: IDENTITY DETAILS
            _sectionHeader("3. Identity Details"),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedIdType,
              decoration: const InputDecoration(
                labelText: "ID Type",
                border: OutlineInputBorder(),
              ),
              items:
                  idTypes.map((idType) {
                    return DropdownMenuItem<String>(
                      value: idType,
                      child: Text(idType),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedIdType = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            _textField(
              "ID Number",
              idNumberController,
              hint: "Enter Aadhar/PAN/Passport number",
            ),
            const SizedBox(height: 16),
            _textField(
              "Country of Issue",
              TextEditingController(text: selectedCountryOfIssue),
              hint: "e.g., India",
            ),
            const SizedBox(height: 16),
            _textField(
              "ID Expiry Date (Optional)",
              idExpiryDateController,
              hint: "e.g., YYYY-MM-DD",
            ),
            const SizedBox(height: 16),
            _textField(
              "Client Code (Optional)",
              clientCodeController,
              hint: "Enter client code",
            ),
            const SizedBox(height: 32),

            /// Navigation Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context); // Go back to VerifyContactForm
                  },
                  child: const Text("Previous"),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AadhaarVerificationForm(),
                      ),
                    );
                  },
                  child: const Text("Next"),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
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

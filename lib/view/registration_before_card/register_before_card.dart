import 'package:flutter/material.dart';
import 'application_process.dart';


class RegisterBeforeCard extends StatefulWidget {
  const RegisterBeforeCard({super.key});

  @override
  State<RegisterBeforeCard> createState() => _RegisterBeforeCardState();
}

class _RegisterBeforeCardState extends State<RegisterBeforeCard> {
  int _currentStep = 0;

  final List<String> _steps = [
    'Basic Details',
    'Additional Information',
    'Residential Information',
    'Submit',
  ];

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _panCardController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _occupationController = TextEditingController();
  final TextEditingController _addressLine1Controller = TextEditingController();
  final TextEditingController _addressLine2Controller = TextEditingController();
  final TextEditingController _postalCodeController = TextEditingController();
  final TextEditingController _cityController = TextEditingController();
  final TextEditingController _stateController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Credibib Customer Registration')),
      backgroundColor: const Color(0xFFF5F5F5),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < _steps.length; i++) _buildStep(i),
              const SizedBox(height: 20),
              _buildNavigationButtons(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep(int index) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              _currentStep >= index ? Icons.check_circle : Icons.radio_button_unchecked,
              color: _currentStep >= index ? Colors.orange : Colors.grey,
            ),
            const SizedBox(width: 8),
            Text(
              _steps[index],
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _currentStep >= index ? Colors.black : Colors.grey,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_currentStep == index)
          Card(
            elevation: 2,
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildFormForStep(index),
            ),
          ),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildFormForStep(int index) {
    switch (index) {
      case 0:
        return Column(
          children: [
            _buildTextField("First Name", _firstNameController),
            _buildTextField("Last Name", _lastNameController),
            _buildTextField("Email", _emailController),
            _buildTextField("Mobile Number", _mobileController),
          ],
        );
      case 1:
        return Column(
          children: [
            _buildTextField("PAN Card", _panCardController),
            _buildTextField("Date of Birth (DD/MM/YYYY)", _dobController),
            _buildTextField("Occupation", _occupationController),
          ],
        );
      case 2:
        return Column(
          children: [
            _buildTextField("Address Line 1", _addressLine1Controller),
            _buildTextField("Address Line 2", _addressLine2Controller),
            _buildTextField("Postal Code", _postalCodeController),
            _buildTextField("City", _cityController),
            _buildTextField("State", _stateController),
          ],
        );
      default:
        return const Center(
          child: Text("All steps completed!", style: TextStyle(fontSize: 16)),
        );
    }
  }

  Widget _buildTextField(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        if (_currentStep > 0)
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () {
              setState(() {
                _currentStep--;
              });
            },
            child: const Text('Back', style: TextStyle(color: Colors.black)),
          ),
        if (_currentStep < _steps.length - 1)
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () {
              setState(() {
                _currentStep++;
              });
            },
            child: const Text('Next', style: TextStyle(color: Colors.black)),
          ),
        if (_currentStep == _steps.length - 1)
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          'Form Submit Alert!',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'After Submitting your details, please follow the KYC verification process',
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
              backgroundColor: Colors.orange,
            ),
            onPressed: () {
  Navigator.of(context).pop();
  Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => const ApplicationProcessScreen()),
  );
},

            child: const Text('Submit', style: TextStyle(color: Colors.black)),
          ),
        ],
      );
    },
  );
},
            child: const Text('Submit', style: TextStyle(color: Colors.black)),
          ),
      ],
    );
  }
}

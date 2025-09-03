import 'package:flutter/material.dart';
import 'create_card.dart';

class CardLoadForm extends StatefulWidget {
  const CardLoadForm({super.key});

  @override
  State<CardLoadForm> createState() => _CardLoadFormState();
}

class _CardLoadFormState extends State<CardLoadForm> {
  final TextEditingController amountController = TextEditingController();
  final TextEditingController clientHashIdController = TextEditingController();
  final TextEditingController proxyCardNumberController =
      TextEditingController();
  final TextEditingController customerHashIdController =
      TextEditingController();
  String selectedFundingChannel = 'prefund';
  String selectedCurrencyCode = 'INR';
  String selectedBulkTransactionType = 'SINGLE_LOAD';
  String selectedPocketName = 'DEFAULT';
  String selectedAccountType = 'CARD';

  final List<String> fundingChannels = ['prefund'];
  final List<String> currencyCodes = ['INR'];
  final List<String> bulkTransactionTypes = ['SINGLE_LOAD'];
  final List<String> pocketNames = ['DEFAULT', 'FOOD', 'TRAVEL'];
  final List<String> accountTypes = ['CARD'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Load Card")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// SECTION 1: CARD LOAD DETAILS
            _sectionHeader("1. Card Load Details"),
            const SizedBox(height: 16),
            _textField(
              "Amount",
              amountController,
              hint: "Enter amount (e.g., 1000)",
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedFundingChannel,
              decoration: const InputDecoration(
                labelText: "Funding Channel",
                border: OutlineInputBorder(),
              ),
              items:
                  fundingChannels.map((channel) {
                    return DropdownMenuItem<String>(
                      value: channel,
                      child: Text(channel),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedFundingChannel = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedCurrencyCode,
              decoration: const InputDecoration(
                labelText: "Currency Code",
                border: OutlineInputBorder(),
              ),
              items:
                  currencyCodes.map((code) {
                    return DropdownMenuItem<String>(
                      value: code,
                      child: Text(code),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedCurrencyCode = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedBulkTransactionType,
              decoration: const InputDecoration(
                labelText: "Transaction Type",
                border: OutlineInputBorder(),
              ),
              items:
                  bulkTransactionTypes.map((type) {
                    return DropdownMenuItem<String>(
                      value: type,
                      child: Text(type),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedBulkTransactionType = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedPocketName,
              decoration: const InputDecoration(
                labelText: "Pocket Name",
                border: OutlineInputBorder(),
              ),
              items:
                  pocketNames.map((pocket) {
                    return DropdownMenuItem<String>(
                      value: pocket,
                      child: Text(pocket),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedPocketName = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            _textField(
              "Client Hash ID",
              clientHashIdController,
              hint: "Enter client hash ID",
            ),
            const SizedBox(height: 16),
            _textField(
              "Proxy Card Number",
              proxyCardNumberController,
              hint: "Enter proxy card number",
            ),
            const SizedBox(height: 16),
            _textField(
              "Customer Hash ID",
              customerHashIdController,
              hint: "Enter customer hash ID",
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedAccountType,
              decoration: const InputDecoration(
                labelText: "Account Type",
                border: OutlineInputBorder(),
              ),
              items:
                  accountTypes.map((type) {
                    return DropdownMenuItem<String>(
                      value: type,
                      child: Text(type),
                    );
                  }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedAccountType = value!;
                });
              },
            ),
            const SizedBox(height: 32),

            /// Navigation Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                OutlinedButton(
                  onPressed: () {
                    Navigator.pop(
                      context,
                    ); // Go back to AadhaarVerificationForm
                  },
                  child: const Text("Previous"),
                ),
                ElevatedButton(
                  onPressed: () {
                    // Placeholder for next screen navigation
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

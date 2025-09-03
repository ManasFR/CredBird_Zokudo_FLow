// ignore_for_file: use_build_context_synchronously

import 'package:credbird/viewmodel/send_page_viewmodels/remitter_provider.dart';
import 'package:credbird/utils/snackbar_utils.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';

class AddRemitterScreen extends StatefulWidget {
  const AddRemitterScreen({super.key});

  @override
  State<AddRemitterScreen> createState() => _AddRemitterScreenState();
}

class _AddRemitterScreenState extends State<AddRemitterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _panController = TextEditingController();
  final _accountController = TextEditingController();
  final _ifscController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _countryController = TextEditingController(); // Default is now empty
  final _pinController = TextEditingController();
  final _remitterTypeController = TextEditingController(text: 'Self');
  final _relationshipController = TextEditingController();
  final _travellerFullNameController = TextEditingController();
  final _passportNoController = TextEditingController();
  final _studentPlaceOfIssueController = TextEditingController();
  final _studentDateOfIssueController = TextEditingController();
  final _studentDateOfExpiryController = TextEditingController();
  final _studentAddressController = TextEditingController();
  final _remitterAddressProofController = TextEditingController();
  final _placeOfIssueController = TextEditingController();
  final _dateOfIssueController = TextEditingController();
  final _dateOfExpiryController = TextEditingController();
  final _nameController = TextEditingController();
  final _accountNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final remitterProvider = Provider.of<RemitterProvider>(context, listen: false);
    remitterProvider.clearState();
  }

  @override
  void dispose() {
    _panController.clear();
    _accountController.clear();
    _ifscController.clear();
    _emailController.clear();
    _mobileController.clear();
    _addressController.clear();
    _cityController.clear();
    _stateController.clear();
    _countryController.clear();
    _pinController.clear();
    _relationshipController.clear();
    _travellerFullNameController.clear();
    _passportNoController.clear();
    _studentPlaceOfIssueController.clear();
    _studentDateOfIssueController.clear();
    _studentDateOfExpiryController.clear();
    _studentAddressController.clear();
    _remitterAddressProofController.clear();
    _placeOfIssueController.clear();
    _dateOfIssueController.clear();
    _dateOfExpiryController.clear();
    _nameController.clear();
    _accountNameController.clear();
    final remitterProvider = Provider.of<RemitterProvider>(context, listen: false);
    remitterProvider.clearState();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final remitterProvider = Provider.of<RemitterProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "Add Remitter",
          style: TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.iconTheme.color),
      ),
      body:
          remitterProvider.isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: ListView(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.primaryColor.withOpacity(0.5), width: 1.5),
                          borderRadius: BorderRadius.circular(12),
                          color: theme.cardColor,
                        ),
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          value: ['Self', 'Guardian'].contains(_remitterTypeController.text) ? _remitterTypeController.text : 'Self',
                          items: ['Self', 'Guardian']
                              .map((String value) => DropdownMenuItem<String>(
                                    value: value,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                                      child: Text(
                                        value,
                                        style: TextStyle(
                                          color: theme.textTheme.bodyLarge?.color,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (newValue) {
                            setState(() {
                              _remitterTypeController.text = newValue!;
                            });
                          },
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            labelText: 'Remitter Type',
                            labelStyle: TextStyle(color: theme.primaryColor),
                            floatingLabelBehavior: FloatingLabelBehavior.always,
                            border: InputBorder.none,
                            filled: true,
                            fillColor: Colors.transparent,
                          ),
                          icon: Icon(Icons.arrow_drop_down, color: theme.primaryColor),
                          dropdownColor: theme.cardColor,
                        ),
                      ),
                      _buildField(
                        "Remitter Name",
                        _nameController,
                        theme,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter remitter name';
                          if (value.length < 3) return 'Name must be at least 3 characters';
                          return null;
                        },
                      ),
                      _buildField(
                        "PAN Number",
                        _panController,
                        theme,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9]')),
                          LengthLimitingTextInputFormatter(10),
                          UpperCaseTextFormatter(),
                        ],
                        validator: (value) {
                          final pan = value?.trim() ?? '';
                          if (pan.isEmpty) return 'Please enter PAN Number';
                          if (pan.length != 10) return 'PAN must be 10 characters';
                          if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]{1}$').hasMatch(pan)) return 'Invalid PAN format';
                          return null;
                        },
                        textCapitalization: TextCapitalization.characters,
                      ),
                      if (remitterProvider.panName != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            "PAN Name: ${remitterProvider.panName}",
                            style: TextStyle(
                              color: theme.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      _buildField(
                        "Email",
                        _emailController,
                        theme,
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter email';
                          if (!value.contains('@')) return 'Invalid email address';
                          return null;
                        },
                      ),
                      _buildField(
                        "Mobile Number",
                        _mobileController,
                        theme,
                        keyboardType: TextInputType.phone,
                        validator: (value) {
                          final mobile = value?.trim() ?? '';
                          if (mobile.isEmpty) return 'Please enter mobile number';
                          if (mobile.length != 10) return 'Mobile number must be 10 digits';
                          if (!RegExp(r'^\d{10}$').hasMatch(mobile)) return 'Mobile number must be 10 digits';
                          return null;
                        },
                      ),
                      _buildField(
                        "Address",
                        _addressController,
                        theme,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter address';
                          return null;
                        },
                      ),
                      _buildField(
                        "City",
                        _cityController,
                        theme,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter city';
                          return null;
                        },
                      ),
                      _buildField(
                        "State",
                        _stateController,
                        theme,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter state';
                          return null;
                        },
                      ),
                      _buildField(
                        "Country",
                        _countryController,
                        theme,
                        inputFormatters: [
                          UpperCaseTextFormatter(),
                        ],
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter country';
                          return null;
                        },
                      ),
                      _buildField(
                        "PIN Code",
                        _pinController,
                        theme,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter PIN code';
                          if (!RegExp(r'^\d{6}$').hasMatch(value)) return 'PIN code must be 6 digits';
                          return null;
                        },
                        ),
                      _buildField(
                        "Account Name",
                        _accountNameController,
                        theme,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter account name';
                          return null;
                        },
                      ),
                      _buildField(
                        "Account Number",
                        _accountController,
                        theme,
                        keyboardType: TextInputType.number,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter account number';
                          if (value.length < 8) return 'Account number must be at least 8 digits';
                          return null;
                        },
                      ),
                      _buildField(
                        "IFSC Code",
                        _ifscController,
                        theme,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter IFSC code';
                          if (value.length != 11) return 'IFSC code must be 11 characters';
                          return null;
                        },
                      ),
                      _buildField(
                        "Passport Number",
                        _passportNoController,
                        theme,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Please enter passport number';
                          if (value.length < 6) return 'Passport number must be at least 6 characters';
                          return null;
                        },
                      ),

                      if (_remitterTypeController.text == 'Self') ...[
                        _buildField(
                          "Place of Issue",
                          _placeOfIssueController,
                          theme,
                        ),
                        _buildDateField(
                          "Date of Issue",
                          _dateOfIssueController,
                          theme,
                        ),
                        _buildDateField(
                          "Date of Expiry",
                          _dateOfExpiryController,
                          theme,
                        ),
                      ] else ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: DropdownButtonFormField<String>(
                            value: _relationshipController.text.isNotEmpty ? _relationshipController.text : null,
                            items: [
                              'MOTHER',
                              'FATHER',
                              'GUARDIAN',
                              'BROTHER',
                              'SISTER',
                              'SPOUSE',
                              'OTHER',
                            ].map((String value) => DropdownMenuItem<String>(
                                  value: value,
                                  child: Text(value),
                                )).toList(),
                            onChanged: (newValue) {
                              setState(() {
                                _relationshipController.text = newValue!;
                              });
                            },
                            decoration: _dropdownDecoration(theme, 'Relationship'),
                            validator: (value) => value == null || value.isEmpty ? 'Please select Relationship' : null,
                          ),
                        ),
                        _buildField(
                          "Traveler Full Name",
                          _travellerFullNameController,
                          theme,
                        ),
                        _buildField(
                          "Student Place of Issue",
                          _studentPlaceOfIssueController,
                          theme,
                        ),
                        _buildDateField(
                          "Student Date of Issue",
                          _studentDateOfIssueController,
                          theme,
                        ),
                        _buildDateField(
                          "Student Date of Expiry",
                          _studentDateOfExpiryController,
                          theme,
                        ),
                        _buildField(
                          "Student Address",
                          _studentAddressController,
                          theme,
                        ),
                        _buildField(
                          "Aadhaar Number",
                          _remitterAddressProofController,
                          theme,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(12),
                          ],
                          validator: (value) {
                            if (value == null || value.isEmpty) return 'Please enter Aadhaar Number';
                            if (value.length != 12) return 'Aadhaar must be 12 digits';
                            return null;
                          },
                        ),
                      ],

                      const SizedBox(height: 24),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.primaryColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          final remitterProvider = Provider.of<RemitterProvider>(context, listen: false);
                          remitterProvider.clearState();
                          if (_formKey.currentState!.validate()) {
                            // If Guardian, passportNo is required
                            if (_remitterTypeController.text == 'Guardian' && _passportNoController.text.trim().isEmpty) {
                              print('[Remitter] Passport number is required for Guardian');
                              SnackBarUtils.showSnackBar(
                                context,
                                message: 'Passport number is required for Guardian',
                                isError: true,
                              );
                              return;
                            }
                            // Set remitterAddressProof automatically
                            String remitterAddressProof;
                            if (_remitterTypeController.text == 'Self') {
                              remitterAddressProof = _passportNoController.text.trim();
                            } else {
                              remitterAddressProof = _remitterAddressProofController.text.trim();
                            }
                            await remitterProvider.createRemitter(
                              remitterType: _remitterTypeController.text,
                              pan: _panController.text.trim(),
                              accountNumber: _accountController.text.trim(),
                              Ifsc: _ifscController.text.trim(),
                              email: _emailController.text.trim(),
                              mobile: _mobileController.text.trim(),
                              address: _addressController.text.trim(),
                              city: _cityController.text.trim(),
                              state: _stateController.text.trim(),
                              country: _countryController.text.trim(),
                              pin: _pinController.text.trim(),
                              remitterAddressProof: remitterAddressProof,
                              placeOfIssue: _placeOfIssueController.text.trim(),
                              dateOfIssue: _dateOfIssueController.text.trim(),
                              dateOfExpiry: _dateOfExpiryController.text.trim(),
                              relationship: _relationshipController.text.trim(),
                              travellerFullName: _travellerFullNameController.text.trim(),
                              passportNo: _passportNoController.text.trim(),
                              studentPlaceOfIssue: _studentPlaceOfIssueController.text.trim(),
                              studentDateOfIssue: _studentDateOfIssueController.text.trim(),
                              studentDateOfExpiry: _studentDateOfExpiryController.text.trim(),
                              studentAddress: _studentAddressController.text.trim(),
                            );

                            if (remitterProvider.error != null) {
                              SnackBarUtils.showSnackBar(
                                context,
                                message: "Error: ${remitterProvider.error}",
                                isError: true,
                              );
                            } else {
                              SnackBarUtils.showSnackBar(
                                context,
                                message: "Remitter added successfully",
                              );
                              Navigator.pop(context);
                            }
                          }
                        },
                        child: const Text(
                          "Submit",
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
    );
  }

  Widget _buildDateField(
    String label,
    TextEditingController controller,
    ThemeData theme,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        readOnly: true,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: theme.primaryColor),
          filled: true,
          fillColor: theme.cardColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
        onTap: () async {
          final DateTime? picked = await showDatePicker(
            context: context,
            initialDate: DateTime.now(),
            firstDate: DateTime(1900),
            lastDate: DateTime(2100),
          );
          if (picked != null) {
            controller.text =
                "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
          }
        },
        validator: (value) {
          if (value == null || value.isEmpty) {
            return 'Please select $label';
          }
          final now = DateTime.now();
          final date = DateTime.tryParse(value);
          if (date == null) return 'Invalid date';
          if (label.contains('Issue') && date.isAfter(now)) {
            return 'Date of Issue cannot be in the future';
          }
          if (label.contains('Expiry') && date.isBefore(now)) {
            return 'Date of Expiry cannot be in the past';
          }
          return null;
        },
      ),
    );
  }

  Widget _buildField(
    String label,
    TextEditingController controller,
    ThemeData theme,
    {List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    TextCapitalization textCapitalization = TextCapitalization.none,
    TextInputType? keyboardType,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: theme.primaryColor.withOpacity(0.5), width: 1.5),
        borderRadius: BorderRadius.circular(12),
        color: theme.cardColor,
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: theme.primaryColor),
          border: InputBorder.none,
          filled: true,
          fillColor: Colors.transparent,
        ),
        inputFormatters: inputFormatters,
        validator: validator,
        textCapitalization: textCapitalization,
      ),
    );
  }

  InputDecoration _dropdownDecoration(ThemeData theme, String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: theme.primaryColor),
      floatingLabelBehavior: label == 'Remitter Type' ? FloatingLabelBehavior.always : FloatingLabelBehavior.auto,
      filled: true,
      fillColor: theme.cardColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }
}

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return TextEditingValue(
      text: newValue.text.toUpperCase(),
      selection: newValue.selection,
    );
  }
}

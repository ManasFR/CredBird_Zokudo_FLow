import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:credbird/viewmodel/profile_providers/registration_provider.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';
import 'package:credbird/viewmodel/theme_provider.dart';
import 'package:flutter/services.dart';
import 'package:credbird/view/initial_views/landing_page_view.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';

class RegistrationView extends StatelessWidget {
  const RegistrationView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).themeConfig;
    return ChangeNotifierProvider(
      create: (_) => RegistrationProvider(),
      child: Scaffold(
        backgroundColor: theme["scaffoldBackground"],
        appBar: AppBar(
          title: const Text("Complete KYC"),
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: theme["textColor"],
        ),
        body: Consumer<RegistrationProvider>(
          builder: (context, provider, _) {
            return const _RegistrationStepper();
          },
        ),
      ),
    );
  }
}

class _RegistrationStepper extends StatefulWidget {
  const _RegistrationStepper();

  @override
  State<_RegistrationStepper> createState() => _RegistrationStepperState();
}

class _RegistrationStepperState extends State<_RegistrationStepper> {
  final _basicDetailsFormKey = GlobalKey<FormState>();

  // Controllers for Basic Details
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _passportController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _pinController = TextEditingController();
  final _stateController = TextEditingController();
  final _countryController = TextEditingController();
  final _panCardController = TextEditingController(); // PAN card controller

  // Image files for KYC
  File? _selfieImage;
  File? _passportImage;

  // NEW: Track form validity for real-time updates
  bool _isFormValid = false;

  @override
  void initState() {
    super.initState();
    _loadExistingKycData(); // Load existing KYC data if available
    
    // Autofill email from AuthViewModel
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final authProvider = Provider.of<AuthViewModel>(context, listen: false);
    if (authProvider.userEmail != null && authProvider.userEmail!.isNotEmpty) {
      _emailController.text = authProvider.userEmail!;
    }
  });
    // Add listeners to all text controllers to check form validity
    _addFormListeners();
  }

  // NEW: Add listeners to track form changes
  void _addFormListeners() {
    final controllers = [
      _nameController,
      _mobileController,
      _emailController,
      _passportController,
      _cityController,
      _stateController,
      _countryController,
    ];
    
    for (var controller in controllers) {
      controller.addListener(_checkFormValidity);
    }
  }

  // NEW: Check form validity and update state
  void _checkFormValidity() {
    if (_basicDetailsFormKey.currentState != null) {
      final isValid = _basicDetailsFormKey.currentState!.validate();
      if (isValid != _isFormValid) {
        setState(() {
          _isFormValid = isValid;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _passportController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _pinController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _panCardController.dispose();
    super.dispose();
  }

  // Load existing KYC data for the logged-in user
  Future<void> _loadExistingKycData() async {
    final authProvider = Provider.of<AuthViewModel>(context, listen: false);
    final registrationProvider = Provider.of<RegistrationProvider>(context, listen: false);
    
    if (authProvider.userEmail != null) {
      await registrationProvider.fetchKycData(authProvider.userEmail!);
      
      // If passport details exist, auto-fill the form
      if (registrationProvider.passportDetails != null) {
        _autoFillFromPassportDetails(registrationProvider.passportDetails!);
      }
    }
  }

  // Auto-fill form fields from passport details
  void _autoFillFromPassportDetails(Map<String, dynamic> passportDetails) {
    if (passportDetails['data'] != null) {
      final data = passportDetails['data'];
      
      setState(() {
        // Auto-fill name
        String fullName = '';
        if (data['given_names'] != null && data['surname'] != null) {
          fullName = '${data['given_names']} ${data['surname']}';
          _nameController.text = fullName;
        }
        
        // Auto-fill passport number
        if (data['passport_number'] != null) {
          _passportController.text = data['passport_number'].toString().trim();
        }
        
        // Auto-fill country
        if (data['country'] != null) {
          _countryController.text = data['country'].toString();
        }
        
        // Auto-fill nationality as state if available
        if (data['nationality'] != null) {
          _stateController.text = data['nationality'].toString();
        }
        
        // Auto-fill place of birth as city if available
        if (data['place_of_birth'] != null) {
          _cityController.text = data['place_of_birth'].toString();
        }
      });
      
      // Check form validity after auto-filling
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkFormValidity();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<RegistrationProvider>(context);
    final theme = Provider.of<ThemeProvider>(context).themeConfig;

    return Stepper(
      currentStep: provider.currentStep,
      onStepContinue: () async {
        final provider = Provider.of<RegistrationProvider>(
          context,
          listen: false,
        );
        final authProvider = Provider.of<AuthViewModel>(context, listen: false);
        
        if (provider.currentStep == 0) {
          // Passport KYC - Check if passport is uploaded AND verified
          if (_passportImage == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Please upload your passport image before continuing")),
            );
            return;
          }
          
          if (!provider.passportVerified) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Please wait for passport verification to complete")),
            );
            return;
          }
          
          // Store KYC data when passport is verified
          if (authProvider.userEmail != null) {
            await provider.storeKycData(authProvider.userEmail!);
          }
          
          // Auto-fill basic details from passport
          provider.autoFillFromPassport();
          _autoFillFromPassportDetails(provider.passportDetails ?? {});
          
          provider.updatePassportStatus(true);
          provider.goToStep(1);
        } else if (provider.currentStep == 1) {
          // Basic Details - validate required fields
          if (_basicDetailsFormKey.currentState!.validate()) {
            provider.updateBasicDetails(
              name: _nameController.text.trim(),
              mobile: _mobileController.text.trim(),
              email: _emailController.text.trim(),
              passport: _passportController.text.trim(),
              address: _addressController.text.trim(),
              city: _cityController.text.trim(),
              pin: _pinController.text.trim(),
              state: _stateController.text.trim(),
              country: _countryController.text.trim(),
              panCard: _panCardController.text.isEmpty ? null : _panCardController.text.trim(),
            );
            provider.goToStep(2);
          }
        } else if (provider.currentStep == 2) {
          // Selfie KYC and Final Submission
          if (_selfieImage == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Please upload your selfie before submitting")),
            );
            return;
          }
          
          if (!provider.selfieVerified) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Please wait for selfie verification to complete")),
            );
            return;
          }
          
          provider.updateSelfieStatus(true);
          
          // Submit registration
          bool success = await provider.submitRegistration(context);
          if (success && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Registration submitted successfully!"),
                backgroundColor: Colors.green,
              ),
            );
            // Navigate to landing page
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const LandingPageView(),
              ),
            );
          } else if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(provider.errorMessage ?? "Submission failed"),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      },
      onStepCancel: () {
        if (provider.currentStep > 0) {
          provider.goToStep(provider.currentStep - 1);
        }
      },
      controlsBuilder: (context, details) {
        bool canProceed = true;
        
        if (provider.currentStep == 0) {
          // Passport step - can proceed only if passport is verified
          canProceed = _passportImage != null && provider.passportVerified;
        } else if (provider.currentStep == 1) {
          // FIXED: Basic details step - use the tracked form validity
          canProceed = _isFormValid && _areAllRequiredFieldsFilled();
        } else if (provider.currentStep == 2) {
          // Selfie step - can submit only if selfie is verified
          canProceed = _selfieImage != null && provider.selfieVerified;
        }
        
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Row(
            children: [
              if (provider.currentStep > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: details.onStepCancel,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: BorderSide(color: theme["textColor"]!),
                    ),
                    child: Text(
                      "BACK",
                      style: TextStyle(color: theme["textColor"]),
                    ),
                  ),
                ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: (provider.isLoading || !canProceed) ? null : details.onStepContinue,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: (provider.isLoading || !canProceed) 
                        ? Colors.grey 
                        : theme["textColor"],
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: provider.isLoading
                      ? CircularProgressIndicator(
                          color: theme["backgroundColor"],
                        )
                      : Text(
                          provider.currentStep == 2 ? "SUBMIT" : "NEXT",
                          style: TextStyle(
                            color: theme["backgroundColor"],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        );
      },
      steps: [
        _passportStep(context), // Passport step is first
        _basicStep(context),    // Basic details is second
        _selfieStep(context),   // Selfie step is third
      ],
    );
  }

  // NEW: Helper method to check if all required fields are filled
  bool _areAllRequiredFieldsFilled() {
    return _nameController.text.trim().isNotEmpty &&
           _mobileController.text.trim().isNotEmpty &&
           _emailController.text.trim().isNotEmpty &&
           _passportController.text.trim().isNotEmpty &&
           _cityController.text.trim().isNotEmpty &&
           _stateController.text.trim().isNotEmpty &&
           _countryController.text.trim().isNotEmpty;
  }

  // Passport KYC Step (first step)
  Step _passportStep(BuildContext context) {
    final provider = Provider.of<RegistrationProvider>(context);
    final theme = Provider.of<ThemeProvider>(context).themeConfig;

    Future<void> _pickPassport() async {
      try {
        final pickedFile = await ImagePicker().pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
        );
        if (pickedFile != null) {
          setState(() {
            _passportImage = File(pickedFile.path);
          });
          provider.updatePassportStatus(true);
          provider.updatePassportVerification(false);
          await _verifyPassport(_passportImage!);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error taking passport photo: $e")),
        );
      }
    }

    Future<void> _uploadPassportFromGallery() async {
      try {
        final pickedFile = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          imageQuality: 80,
        );
        if (pickedFile != null) {
          setState(() {
            _passportImage = File(pickedFile.path);
          });
          provider.updatePassportStatus(true);
          provider.updatePassportVerification(false);
          await _verifyPassport(_passportImage!);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error uploading passport image: $e")),
        );
      }
    }

    return Step(
      title: const Text("Passport KYC"),
      state: provider.currentStep > 0 ? StepState.complete : StepState.indexed,
      content: Column(
        children: [
          const Text("Please upload a clear image of your passport for KYC verification."),
          const SizedBox(height: 10),
          
          if (_passportImage != null) ...[
            Container(
              height: 150,
              width: 200,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  _passportImage!,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 10),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  provider.passportVerified ? Icons.check_circle : Icons.pending,
                  color: provider.passportVerified ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 8),
                Text(
                  provider.passportVerified 
                      ? "✅ Passport verified successfully!" 
                      : "⏳ Verifying passport...",
                  style: TextStyle(
                    color: provider.passportVerified ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          
          ElevatedButton.icon(
            icon: const Icon(Icons.camera_alt),
            label: Text(_passportImage == null ? "Take Passport Photo" : "Retake Photo"),
            onPressed: _pickPassport,
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            icon: const Icon(Icons.upload_file),
            label: Text(_passportImage == null ? "Upload from Gallery" : "Choose Different Image"),
            onPressed: _uploadPassportFromGallery,
          ),
        ],
      ),
    );
  }

  Future<void> _verifyPassport(File passportImage) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://kyc-api.surepass.app/api/v1/ocr/international-passport-v2'),
      );

      request.headers['Authorization'] =
          'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJmcmVzaCI6ZmFsc2UsImlhdCI6MTc1NDk4MTc4MiwianRpIjoiNDUzOTFjYzctOWY1Yi00MDBhLWJjOTQtYjJhNjlmZWM5NDdiIiwidHlwZSI6ImFjY2VzcyIsImlkZW50aXR5IjoiZGV2LmNyZWRiaXJkQHN1cmVwYXNzLmlvIiwibmJmIjoxNzU0OTgxNzgyLCJleHAiOjIzODU3MDE3ODIsImVtYWlsIjoiY3JlZGJpcmRAc3VyZXBhc3MuaW8iLCJ0ZW5hbnRfaWQiOiJtYWluIiwidXNlcl9jbGFpbXMiOnsic2NvcGVzIjpbInVzZXIiXX19.y605MLxnpXdm010hPWoq--PcUcV0E8wRSA7hBl14LVQ';
      
      request.files.add(await http.MultipartFile.fromPath('file', passportImage.path));

      final response = await request.send();
      final respStr = await response.stream.bytesToString();
      final data = json.decode(respStr);

      if (data['message_code'] == 'success') {
        // Store passport details in provider
        final provider = Provider.of<RegistrationProvider>(context, listen: false);
        provider.updatePassportDetails(data);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("✅ Passport verified successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        final provider = Provider.of<RegistrationProvider>(context, listen: false);
        provider.updatePassportVerification(false);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("❌ Please add valid passport image"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      final provider = Provider.of<RegistrationProvider>(context, listen: false);
      provider.updatePassportVerification(false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error verifying passport: $e")),
      );
    }
  }

  // Basic Details Step (second step)
  Step _basicStep(BuildContext context) {
    final provider = Provider.of<RegistrationProvider>(context);

    return Step(
      title: const Text("Basic Details"),
      state: provider.currentStep > 1 ? StepState.complete : StepState.indexed,
      content: Form(
        key: _basicDetailsFormKey,
        child: Column(
          children: [
            _buildTextField(
              context,
              "Full Name",
              _nameController,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Full name is required';
                }
                return null;
              },
            ),
            _buildTextField(
              context,
              "Mobile",
              _mobileController,
              type: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Mobile number is required';
                }
                if (value.trim().length != 10) {
                  return 'Mobile number must be 10 digits';
                }
                return null;
              },
            ),
           _buildTextField(
  context,
  "Email",
  _emailController, // controller already autofilled
  type: TextInputType.emailAddress,
  validator: (value) {
    if (value == null || value.trim().isEmpty) return 'Email required';
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value.trim())) {
      return 'Invalid email';
    }
    return null;
  },
),


            _buildTextField(
              context,
              "Passport Number",
              _passportController,
              maxLength: 9,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9]')),
                LengthLimitingTextInputFormatter(9),
                UpperCaseTextFormatter(),
              ],
              textCapitalization: TextCapitalization.characters,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Passport number is required';
                }
                if (value.trim().length < 8) {
                  return 'Passport number must be at least 8 characters';
                }
                return null;
              },
            ),
            // _buildTextField(
            //   context,
            //   "City",
            //   _addressController,
            //   validator: (value) {
            //     if (value == null || value.trim().isEmpty) return 'City is required';
            //     return null;
            //   },
            // ),
            _buildTextField(
                context,
                "Country",
                _countryController,
                onChanged: (value) {
                  setState(() {}); // Country change pe UI update
                },
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return 'Country is required';
                  return null;
                },
              ),
            _buildTextField(
              context,
              "Nationality",
              _stateController,
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'State is required';
                return null;
              },
            ),
            _buildTextField(
              context,
              "Address",
              _cityController,
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'Address is required';
                return null;
              },
            ),
            // _buildTextField(
            //   context,
            //   "PIN Code/Postal Code",
            //   _pinController,
            //   type: TextInputType.number,
            //   maxLength: 6,
            //   inputFormatters: [
            //     FilteringTextInputFormatter.digitsOnly,
            //     LengthLimitingTextInputFormatter(6),
            //   ],
            //   validator: (value) {
            //     if (value == null || value.trim().isEmpty) return 'PIN code is required';
            //     if (value.trim().length != 6) return 'PIN code must be 6 digits';
            //     return null;
            //   },
            // ),
            
            if (_countryController.text.trim().toUpperCase() == "INDIA")
  Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _buildTextField(
        context,
        "PAN Card Number",
        _panCardController,
        maxLength: 10,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[A-Z0-9]')),
          LengthLimitingTextInputFormatter(10),
          UpperCaseTextFormatter(),
        ],
        textCapitalization: TextCapitalization.characters,
        onChanged: (value) async {
          if (value.length == 10) {
            try {
              final url = Uri.parse('https://kyc-api.surepass.app/api/v1/pan/pan');
              final response = await http.post(
                url,
                headers: {
                  'Content-Type': 'application/json',
                  'Authorization': 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJmcmVzaCI6ZmFsc2UsImlhdCI6MTc1NDk4MTc4MiwianRpIjoiNDUzOTFjYzctOWY1Yi00MDBhLWJjOTQtYjJhNjlmZWM5NDdiIiwidHlwZSI6ImFjY2VzcyIsImlkZW50aXR5IjoiZGV2LmNyZWRiaXJkQHN1cmVwYXNzLmlvIiwibmJmIjoxNzU0OTgxNzgyLCJleHAiOjIzODU3MDE3ODIsImVtYWlsIjoiY3JlZGJpcmRAc3VyZXBhc3MuaW8iLCJ0ZW5hbnRfaWQiOiJtYWluIiwidXNlcl9jbGFpbXMiOnsic2NvcGVzIjpbInVzZXIiXX19.y605MLxnpXdm010hPWoq--PcUcV0E8wRSA7hBl14LVQ'
                },
                body: jsonEncode({'id_number': value}),
              );

              if (response.statusCode == 200) {
                final jsonResponse = jsonDecode(response.body);
                if (jsonResponse['success'] == true) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("PAN card verified successfully")),
                  );
                  // Name show karna
                  showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: Text("PAN Verified"),
                      content: Text("Name: ${jsonResponse['data']['full_name']}"),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text("OK"),
                        )
                      ],
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("PAN verification failed")),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("API error: ${response.statusCode}")),
                );
              }
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Error: $e")),
              );
            }
          }
        },
        validator: (value) {
          if (value == null || value.isEmpty) return 'PAN card is required';
          if (value.length != 10) return 'PAN card must be 10 characters';
          return null;
        },
      ),
    ],
  ),


          ],
        ),
      ),
    );
  }

  // Selfie KYC Step (third step)
  Step _selfieStep(BuildContext context) {
    final provider = Provider.of<RegistrationProvider>(context);
    final theme = Provider.of<ThemeProvider>(context).themeConfig;

    Future<void> _pickSelfie() async {
      try {
        final pickedFile = await ImagePicker().pickImage(
          source: ImageSource.camera,
          preferredCameraDevice: CameraDevice.front,
          imageQuality: 80,
        );
        if (pickedFile != null) {
          setState(() {
            _selfieImage = File(pickedFile.path);
          });
          provider.updateSelfieStatus(true);
          provider.updateSelfieVerification(false);
          await _verifySelfieWithAPI(_selfieImage!);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error taking selfie: $e")),
        );
      }
    }

    Future<void> _uploadSelfieFromGallery() async {
      try {
        final pickedFile = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          imageQuality: 80,
        );
        if (pickedFile != null) {
          setState(() {
            _selfieImage = File(pickedFile.path);
          });
          provider.updateSelfieStatus(true);
          provider.updateSelfieVerification(false);
          await _verifySelfieWithAPI(_selfieImage!);
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error uploading selfie: $e")),
        );
      }
    }

    return Step(
      title: const Text("Selfie KYC"),
      state: provider.currentStep > 2 ? StepState.complete : StepState.indexed,
      content: Column(
        children: [
          const Text("Please upload a selfie for KYC verification."),
          const SizedBox(height: 10),
          
          if (_selfieImage != null) ...[
            Container(
              height: 150,
              width: 150,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  _selfieImage!,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 10),
            
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  provider.selfieVerified ? Icons.check_circle : Icons.pending,
                  color: provider.selfieVerified ? Colors.green : Colors.orange,
                ),
                const SizedBox(width: 8),
                Text(
                  provider.selfieVerified 
                      ? "✅ Selfie verified successfully!" 
                      : "⏳ Verifying selfie...",
                  style: TextStyle(
                    color: provider.selfieVerified ? Colors.green : Colors.orange,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          
          ElevatedButton.icon(
            icon: const Icon(Icons.camera_alt),
            label: Text(_selfieImage == null ? "Take Selfie" : "Retake Selfie"),
            onPressed: _pickSelfie,
          ),
          const SizedBox(height: 10),
          
        ],
      ),
    );
  }

  Future<void> _verifySelfieWithAPI(File imageFile) async {
    try {
      final uri = Uri.parse("https://kyc-api.surepass.app/api/v1/face/face-liveness");

      var request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJmcmVzaCI6ZmFsc2UsImlhdCI6MTc1NDk4MTc4MiwianRpIjoiNDUzOTFjYzctOWY1Yi00MDBhLWJjOTQtYjJhNjlmZWM5NDdiIiwidHlwZSI6ImFjY2VzcyIsImlkZW50aXR5IjoiZGV2LmNyZWRiaXJkQHN1cmVwYXNzLmlvIiwibmJmIjoxNzU0OTgxNzgyLCJleHAiOjIzODU3MDE3ODIsImVtYWlsIjoiY3JlZGJpcmRAc3VyZXBhc3MuaW8iLCJ0ZW5hbnRfaWQiOiJtYWluIiwidXNlcl9jbGFpbXMiOnsic2NvcGVzIjpbInVzZXIiXX19.y605MLxnpXdm010hPWoq--PcUcV0E8wRSA7hBl14LVQ';
      request.files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      var response = await request.send();
      var responseBody = await response.stream.bytesToString();
      var data = jsonDecode(responseBody);

      if (data['success'] == true) {
        if (data['data'] != null && data['data']['live'] == true) {
          final provider = Provider.of<RegistrationProvider>(context, listen: false);
          provider.updateSelfieVerification(true);
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("✅ Selfie verified successfully!"),
              backgroundColor: Colors.green,
            ),
          );
        } else {
          final provider = Provider.of<RegistrationProvider>(context, listen: false);
          provider.updateSelfieVerification(false);
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("❌ Please take a clear live selfie."),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        final provider = Provider.of<RegistrationProvider>(context, listen: false);
        provider.updateSelfieVerification(false);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("❌ Verification failed: ${data['message'] ?? 'Unknown error'}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      final provider = Provider.of<RegistrationProvider>(context, listen: false);
      provider.updateSelfieVerification(false);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error verifying selfie: $e")),
      );
    }
  }

  Widget _buildTextField(
    BuildContext context,
    String label,
    TextEditingController? controller, {
    TextInputType type = TextInputType.text,
    Function(String)? onChanged,
    bool enabled = true,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    final theme = Provider.of<ThemeProvider>(context, listen: false).themeConfig;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(
          color: (theme["textColor"] as Color).withOpacity(0.5),
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(12),
        color: theme["cardBackground"],
      ),
      child: TextFormField(
        controller: controller,
        onChanged: onChanged,
        keyboardType: type,
        enabled: enabled,
        maxLength: maxLength,
        inputFormatters: inputFormatters,
        textCapitalization: textCapitalization,
        validator: validator,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: theme["textColor"]),
          border: InputBorder.none,
          filled: true,
          fillColor: Colors.transparent,
          counterText: '',
        ),
        style: TextStyle(color: theme["textColor"]),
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
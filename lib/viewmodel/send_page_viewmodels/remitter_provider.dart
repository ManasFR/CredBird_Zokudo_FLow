import 'package:credbird/model/remittance/remitter_model.dart';
import 'package:credbird/repositories/user_repository/registration_repository.dart';
import 'package:credbird/repositories/remitence_repository/remittance_repository.dart';
import 'package:flutter/material.dart';

class RemitterProvider extends ChangeNotifier {
  final RemittanceRepository _remitRepo = RemittanceRepository();
  final RegistrationRepository _regRepo = RegistrationRepository();

  bool _isLoading = false;
  String? _error;
  String? _remitterId;
  String? _panName;
  String? _accountHolderName;

  bool get isLoading => _isLoading;
  String? get error => _error;
  String? get remitterId => _remitterId;
  String? get panName => _panName;
  String? get accountHolderName => _accountHolderName;

  void clearState() {
    _panName = null;
    _accountHolderName = null;
    _error = null;
    _remitterId = null;
    notifyListeners();
  }

  Future<void> createRemitter({
    required String remitterType,
    required String pan,
    required String accountNumber,
    required String Ifsc,
    required String email,
    required String mobile,
    required String address,
    required String city,
    required String state,
    required String country,
    required String pin,
    String? relationship,
    String? travellerFullName,
    String? passportNo,
    String? studentPlaceOfIssue,
    String? studentDateOfIssue,
    String? studentDateOfExpiry,
    String? studentAddress,
    String? remitterAddressProof,
    String? placeOfIssue,
    String? dateOfIssue,
    String? dateOfExpiry,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      print('=== REMITTER CREATION START ===');
      print('Input Parameters:');
      print('  remitterType: $remitterType');
      print('  pan: $pan');
      print('  accountNumber: $accountNumber');
      print('  Ifsc: $Ifsc');
      print('  email: $email');
      print('  mobile: $mobile');
      print('  address: $address');
      print('  city: $city');
      print('  state: $state');
      print('  country: $country');
      print('  pin: $pin');
      print('  relationship: $relationship');
      print('  travellerFullName: $travellerFullName');
      print('  passportNo: $passportNo');
      print('  studentPlaceOfIssue: $studentPlaceOfIssue');
      print('  studentDateOfIssue: $studentDateOfIssue');
      print('  studentDateOfExpiry: $studentDateOfExpiry');
      print('  studentAddress: $studentAddress');
      print('  remitterAddressProof: $remitterAddressProof');
      print('  placeOfIssue: $placeOfIssue');
      print('  dateOfIssue: $dateOfIssue');
      print('  dateOfExpiry: $dateOfExpiry');

      final panData = await _regRepo.verifyPan(pan);
      print('PAN Verification Response:');
      print('  full_name: ${panData['full_name']}');
      print('  verifiedId: ${panData['verifiedId']}');
      print('  tcs_rate: ${panData['tcs_rate']}');

      final bankData = await _regRepo.verifyBankDetails(accountNumber, Ifsc);
      print('Bank Verification Response:');
      print('  full_name: ${bankData['full_name']}');
      print('  verifiedId: ${bankData['verifiedId']}');

      _panName = panData['full_name'];
      _accountHolderName = bankData['full_name'];

      final remitter = RemitterModel(
        remitterType: remitterType,
        remitterPan: pan,
        panVerifiedId: panData['verifiedId'],
        remitterName: panData['full_name'],
        tcsRate: panData['tcs_rate']?.toDouble(),
        remitterAddressProofType:
            remitterType == 'Self' ? 'Passport' : 'Aaadhar',
        remitterAddressProof: remitterAddressProof ?? '',

        placeOfIssue: remitterType == 'Self' ? placeOfIssue : null,
        dateOfIssue: remitterType == 'Self' ? dateOfIssue : null,
        dateOfExpiry: remitterType == 'Self' ? dateOfExpiry : null,

        mobile: mobile,
        emailId: email,
        address: address,
        country: country,
        state: state,
        city: city,
        pin: pin,

        relationship: remitterType == 'Guardian' ? relationship : null,
        travellerFullName:
            remitterType == 'Guardian' ? travellerFullName : null,
        passportNo: passportNo, // Always send passportNo
        studentPlaceOfIssue:
            remitterType == 'Guardian' ? studentPlaceOfIssue : null,
        studentDateOfIssue:
            remitterType == 'Guardian' ? studentDateOfIssue : null,
        studentDateOfExpiry:
            remitterType == 'Guardian' ? studentDateOfExpiry : null,
        studentAddress: remitterType == 'Guardian' ? studentAddress : null,

        accountNumber: accountNumber,
        Ifsc: Ifsc,
        accountName: bankData['full_name'],
        accountVerifiedId: bankData['verifiedId'],
      );

      print('RemitterModel created:');
      print('  remitterType: ${remitter.remitterType}');
      print('  remitterPan: ${remitter.remitterPan}');
      print('  panVerifiedId: ${remitter.panVerifiedId}');
      print('  remitterName: ${remitter.remitterName}');
      print('  tcsRate: ${remitter.tcsRate}');
      print('  remitterAddressProofType: ${remitter.remitterAddressProofType}');
      print('  remitterAddressProof: ${remitter.remitterAddressProof}');
      print('  placeOfIssue: ${remitter.placeOfIssue}');
      print('  dateOfIssue: ${remitter.dateOfIssue}');
      print('  dateOfExpiry: ${remitter.dateOfExpiry}');
      print('  mobile: ${remitter.mobile}');
      print('  emailId: ${remitter.emailId}');
      print('  address: ${remitter.address}');
      print('  city: ${remitter.city}');
      print('  state: ${remitter.state}');
      print('  country: ${remitter.country}');
      print('  pin: ${remitter.pin}');
      print('  relationship: ${remitter.relationship}');
      print('  travellerFullName: ${remitter.travellerFullName}');
      print('  passportNo: ${remitter.passportNo}');
      print('  studentPlaceOfIssue: ${remitter.studentPlaceOfIssue}');
      print('  studentDateOfIssue: ${remitter.studentDateOfIssue}');
      print('  studentDateOfExpiry: ${remitter.studentDateOfExpiry}');
      print('  studentAddress: ${remitter.studentAddress}');
      print('  accountNumber: ${remitter.accountNumber}');
      print('  Ifsc: ${remitter.Ifsc}');
      print('  accountName: ${remitter.accountName}');
      print('  accountVerifiedId: ${remitter.accountVerifiedId}');

      final remitterJson = remitter.toJson();
      print('Remitter JSON to be sent:');
      print(remitterJson);

      final response = await _remitRepo.createRemitter(remitter);
      _remitterId = response['_id'];
      print('Remitter created successfully with ID: $_remitterId');
      print('=== REMITTER CREATION END ===');
    } catch (e) {
      print('=== REMITTER CREATION ERROR ===');
      print('Error: $e');
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }


}

import 'package:credbird/repositories/remitence_repository/payment_repository.dart';
import 'package:flutter/material.dart';

class PaymentViewModel extends ChangeNotifier {
  final _repo = PaymentRepository();
  bool isLoading = false;
  bool linkSent = false;

  Future<void> startPayment(String transactionId) async {
    try {
      print('🚀 Starting payment initiation for transaction: $transactionId');
      isLoading = true;
      notifyListeners();

      await _repo.initiatePayment(transactionId: transactionId);
      print('✅ Payment initiation successful for transaction: $transactionId');
      linkSent = true;

      isLoading = false;
      notifyListeners();
    } catch (e) {
      print('❌ Payment initiation failed for transaction: $transactionId');
      print('Error: $e');
      isLoading = false;
      notifyListeners();
      rethrow;
    }
  }
}

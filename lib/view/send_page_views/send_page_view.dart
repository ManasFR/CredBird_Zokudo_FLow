import 'package:credbird/utils/send_page_utils.dart';
import 'package:credbird/view/send_page_views/remittance_view/initate_remittance_views/initate_remittance_flow_view.dart';
import 'package:credbird/view/send_page_views/remittance_view/intermediary_view.dart';
import 'package:credbird/view/send_page_views/remittance_view/invoices_view.dart';
import 'package:credbird/view/send_page_views/remittance_view/add_remitter_view.dart';
import 'package:credbird/view/send_page_views/remittance_view/beneficiary_view.dart';
import 'package:credbird/viewmodel/send_page_viewmodels/send_money_provider.dart';
import 'package:credbird/viewmodel/send_page_viewmodels/beneficiary_provider.dart';
import 'package:credbird/viewmodel/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';
import 'package:credbird/view/registration_views/registration_view.dart';

class SendPageView extends StatefulWidget {
  const SendPageView({super.key});

  @override
  State<SendPageView> createState() => _SendPageViewState();
}

// ✅ Popup function
  void showKycPopup(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text("KYC Required"),
      content: const Text("Please complete your KYC to continue."),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context); // Close the popup
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const RegistrationView(),
              ),
            );
          },
          child: const Text("Complete KYC"),
        ),
      ],
    ),
  );
}

  // ✅ Common navigation handler
  Future<void> handleKycNavigation({
  required BuildContext context,
  required Widget nextPage,
}) async {
  final authViewModel = Provider.of<AuthViewModel>(context, listen: false);
  
  debugPrint("[HANDLE KYC] Starting KYC check...");
  
  // First, call the debug method to see what's in the database
  await authViewModel.debugKycVerifiedTable();
  
  // Check if user is KYC verified
  bool isVerified = await authViewModel.isUserKycVerified();
  
  debugPrint("[HANDLE KYC] KYC verification result: $isVerified");

  if (isVerified) {
    debugPrint("[HANDLE KYC] User is verified, navigating to next page");
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => nextPage),
    );
  } else {
    debugPrint("[HANDLE KYC] User is NOT verified, showing popup");
    showKycPopup(context);
  }
}


class _SendPageViewState extends State<SendPageView> {
  @override
  void initState() {
    super.initState();
    final beneficiaryProvider = Provider.of<BeneficiaryProvider>(
      context,
      listen: false,
    );
    beneficiaryProvider.fetchBeneficiaries();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Provider.of<ThemeProvider>(context).themeConfig;
    final viewModel = Provider.of<SendMoneyViewModel>(context);
    final beneficiaryProvider = Provider.of<BeneficiaryProvider>(context);

    return Scaffold(
      backgroundColor: theme["scaffoldBackground"],
      appBar: AppBar(
        title: Text(
          "Send Money",
          style: TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: theme["textColor"],
        actions: [
          _buildStyledButton(
            context,
            icon: Icons.add,
            label: "Add Beneficary",
            onTap: () {
              handleKycNavigation(
                context: context,
                nextPage: const AddBeneficiaryPage(),
              );
            },
            theme: theme,
          ),

        ],
      ),
      body: Padding(
        padding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
        child: Column(
          children: [
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildStyledButton(
  context,
  icon: Icons.paypal_rounded,
  label: "See Invoices",
  onTap: () {
    handleKycNavigation(
      context: context,
      nextPage: const InvoiceListView(),
    );
  },
  theme: theme,
),
_buildStyledButton(
  context,
  icon: Icons.person_add,
  label: "Add Remitter",
  onTap: () {
    handleKycNavigation(
      context: context,
      nextPage: const AddRemitterScreen(),
    );
  },
  theme: theme,
),
_buildStyledButton(
  context,
  icon: Icons.account_balance,
  label: "Add Intermediary",
  onTap: () {
    handleKycNavigation(
      context: context,
      nextPage: const AddIntermediaryScreen(),
    );
  },
  theme: theme,
),
_buildStyledButton(
  context,
  icon: Icons.send,
  label: "Remit Money",
  onTap: () {
    handleKycNavigation(
      context: context,
      nextPage: const RemittanceFlow(),
    );
  },
  theme: theme,
),

                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildBeneficiarySelector(context, beneficiaryProvider, theme),
                  const SizedBox(height: 12),
                  buildAmountInput(theme, viewModel),
                  const SizedBox(height: 12),
                  buildNumberPad(theme, viewModel),
                  const SizedBox(height: 16),
                  buildConfirmButton(context, theme, viewModel),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStyledButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Map<String, dynamic> theme,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: theme["buttonHighlight"],
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: onTap,
        child: Row(
          children: [
            Icon(icon, color: theme["backgroundColor"]),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: theme["backgroundColor"],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

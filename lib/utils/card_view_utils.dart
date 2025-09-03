import 'package:credbird/viewmodel/card_provider.dart';
import 'package:credbird/viewmodel/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'verify_contact.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';
import 'package:credbird/view/registration_views/registration_view.dart';
import 'create_card.dart';
import 'user_card.dart';

// Popup function
void showKycPopup(BuildContext context) {
  showDialog(
    context: context,
    builder:
        (context) => AlertDialog(
          title: const Text("KYC Required"),
          content: const Text("Please complete your KYC to continue."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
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

// Common navigation handler
Future<void> handleKycNavigation({
  required BuildContext context,
  Widget? nextPage,
  VoidCallback? nextAction,
}) async {
  final authViewModel = Provider.of<AuthViewModel>(context, listen: false);

  debugPrint("[HANDLE KYC] Starting KYC check...");

  bool isVerified = await authViewModel.isUserKycVerified();

  debugPrint("[HANDLE KYC] KYC verification result: $isVerified");

  if (isVerified) {
    debugPrint("[HANDLE KYC] User is verified");
    if (nextPage != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => nextPage),
      );
    } else if (nextAction != null) {
      nextAction();
    }
  } else {
    debugPrint("[HANDLE KYC] User is NOT verified, checking Supabase...");

    final userEmail = authViewModel.userEmail;

    if (userEmail != null && userEmail.isNotEmpty) {
      try {
        final response =
            await Supabase.instance.client
                .from('zokudo_customer_reg')
                .select('user_email')
                .eq('user_email', userEmail.trim().toLowerCase())
                .maybeSingle();

        if (response != null) {
          debugPrint(
            "[HANDLE KYC] Email found in zokudo_customer_reg, redirecting to AadhaarVerificationForm",
          );
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AadhaarVerificationForm(),
            ),
          );
        } else {
          debugPrint(
            "[HANDLE KYC] Email not found in zokudo_customer_reg, showing KYC popup",
          );
          showKycPopup(context);
        }
      } catch (e) {
        debugPrint("[HANDLE KYC] Error checking Supabase: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error checking user details: $e')),
        );
        showKycPopup(context);
      }
    } else {
      debugPrint("[HANDLE KYC] No user email found in AuthViewModel");
      showKycPopup(context);
    }
  }
}

Widget buildCardFront(CardViewModel viewModel, Map<String, dynamic> theme) {
  return Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          (theme["button_highlight"] as Color? ?? const Color(0xFF6200EE))
              .withOpacity(0.8),
          const Color(0xFF03DAC6),
        ],
      ),
      borderRadius: BorderRadius.circular(16),
    ),
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "CredBird",
              style: TextStyle(
                color: theme["scaffold_background"] as Color? ?? Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              "VISA",
              style: TextStyle(
                color: theme["scaffold_background"] as Color? ?? Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              viewModel.cardNumber
                  .replaceAllMapped(
                    RegExp(r'.{4}'),
                    (match) => '${match.group(0)} ',
                  )
                  .trim(),
              style: TextStyle(
                color: theme["scaffold_background"] as Color? ?? Colors.white,
                fontSize: 24,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "CARD HOLDER",
                      style: TextStyle(
                        color: (theme["scaffold_background"] as Color? ??
                                Colors.white)
                            .withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      viewModel.cardHolder,
                      style: TextStyle(
                        color:
                            theme["scaffold_background"] as Color? ??
                            Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "EXPIRES",
                      style: TextStyle(
                        color: (theme["scaffold_background"] as Color? ??
                                Colors.white)
                            .withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      viewModel.expiryDate,
                      style: TextStyle(
                        color:
                            theme["scaffold_background"] as Color? ??
                            Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}

Widget buildCardBack(CardViewModel viewModel, Map<String, dynamic> theme) {
  return Container(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          (theme["button_highlight"] as Color? ?? const Color(0xFF6200EE))
              .withOpacity(0.8),
          const Color(0xFF03DAC6),
        ],
      ),
      borderRadius: BorderRadius.circular(16),
    ),
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 40,
          color: Colors.black,
          margin: const EdgeInsets.only(bottom: 20),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Card Number",
              style: TextStyle(
                color: (theme["scaffold_background"] as Color? ?? Colors.white)
                    .withOpacity(0.7),
                fontSize: 12,
              ),
            ),
            Text(
              viewModel.cardNumber
                  .replaceAllMapped(
                    RegExp(r'.{4}'),
                    (match) => '${match.group(0)} ',
                  )
                  .trim(),
              style: TextStyle(
                color: theme["scaffold_background"] as Color? ?? Colors.white,
                fontSize: 16,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "EXPIRY DATE",
                      style: TextStyle(
                        color: (theme["scaffold_background"] as Color? ??
                                Colors.white)
                            .withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      viewModel.expiryDate,
                      style: TextStyle(
                        color:
                            theme["scaffold_background"] as Color? ??
                            Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "CVV",
                      style: TextStyle(
                        color: (theme["scaffold_background"] as Color? ??
                                Colors.white)
                            .withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      viewModel.cvv,
                      style: TextStyle(
                        color:
                            theme["scaffold_background"] as Color? ??
                            Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        const Spacer(),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            "VISA",
            style: TextStyle(
              color: theme["scaffold_background"] as Color? ?? Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget buildCardAction(
  IconData icon,
  String text,
  Map<String, dynamic> theme, {
  required VoidCallback onPressed,
}) {
  return Column(
    children: [
      IconButton(
        icon: FaIcon(icon),
        color: theme["button_highlight"] as Color? ?? const Color(0xFF6200EE),
        iconSize: 24,
        onPressed: onPressed,
      ),
      const SizedBox(height: 8),
      Text(
        text,
        style: TextStyle(color: theme["text_color"] as Color? ?? Colors.black),
      ),
    ],
  );
}

void showWalletOptions(BuildContext context, CardViewModel viewModel) {
  showModalBottomSheet(
    context: context,
    backgroundColor:
        Provider.of<ThemeProvider>(
              context,
              listen: false,
            ).themeConfig["card_background"]
            as Color? ??
        Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder:
        (context) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const FaIcon(FontAwesomeIcons.apple),
                title: const Text("Add to Apple Pay"),
                onTap: () {
                  viewModel.addToApplePay(context);
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const FaIcon(FontAwesomeIcons.google),
                title: const Text("Add to Google Pay"),
                onTap: () {
                  viewModel.addToGooglePay(context);
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
  );
}

Widget buildCardCarousel(
  BuildContext context,
  CardViewModel viewModel,
  Map<String, dynamic> theme,
) {
  final List<Map<String, dynamic>> cardOptions = [
    {
      'name': 'Card 1',
      'card_widget': PageView(
        onPageChanged: (index) => viewModel.toggleCardSide(),
        children: [
          buildCardFront(viewModel, theme),
          buildCardBack(viewModel, theme),
        ],
      ),
    },
  ];

  final ValueNotifier<Map<String, dynamic>> selectedCard = ValueNotifier(
    cardOptions[0],
  );
  final ValueNotifier<String> selectedUserType = ValueNotifier("Corporate");
  final ValueNotifier<bool> showForm = ValueNotifier(false);

  return ValueListenableBuilder<bool>(
    valueListenable: showForm,
    builder: (context, isFormVisible, _) {
      if (isFormVisible) {
        return const VerifyContactForm();
      }

      return SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            SizedBox(
              height: 220,
              child: ValueListenableBuilder<Map<String, dynamic>>(
                valueListenable: selectedCard,
                builder: (context, value, _) {
                  return value['card_widget'];
                },
              ),
            ),
            const SizedBox(height: 30),
            const SizedBox(height: 30),
            FutureBuilder<Map<String, dynamic>?>(
              future: _checkUserCard(context),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const CircularProgressIndicator();
                }
                if (snapshot.hasError) {
                  debugPrint(
                    "[CARD CAROUSEL] Error in FutureBuilder: ${snapshot.error}",
                  );
                  return const Text("Error loading user data");
                }
                final userCard = snapshot.data;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        // Back action
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.purple,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 20,
                        ),
                      ),
                      child: const Icon(Icons.arrow_back, color: Colors.white),
                    ),
                    ElevatedButton(
                      onPressed: () async {
                        final authViewModel = Provider.of<AuthViewModel>(
                          context,
                          listen: false,
                        );
                        final userEmail = authViewModel.userEmail;

                        if (userEmail != null && userEmail.isNotEmpty) {
                          try {
                            final response =
                                await Supabase.instance.client
                                    .from('zokudo_customer_reg')
                                    .select('user_email')
                                    .eq(
                                      'user_email',
                                      userEmail.trim().toLowerCase(),
                                    )
                                    .maybeSingle();

                            if (response != null && userCard != null) {
                              debugPrint(
                                "[CARD CAROUSEL] Existing user, redirecting to UserCard",
                              );
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder:
                                      (context) => UserCard(
                                        userHashId:
                                            userCard['user_hash_id'] ?? '',
                                        proxyCardNumber:
                                            userCard['proxy_card_number'] ?? '',
                                      ),
                                ),
                              );
                            } else {
                              debugPrint(
                                "[CARD CAROUSEL] New user, showing VerifyContactForm",
                              );
                              showForm.value = true;
                            }
                          } catch (e) {
                            debugPrint(
                              "[CARD CAROUSEL] Error checking zokudo_customer_reg: $e",
                            );
                            showForm.value = true;
                          }
                        } else {
                          debugPrint(
                            "[CARD CAROUSEL] No user email found in AuthViewModel",
                          );
                          showForm.value = true;
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        side: const BorderSide(color: Colors.black),
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 20,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.arrow_forward, color: Colors.black),
                          const SizedBox(width: 6),
                          Text(
                            userCard != null ? 'VIEW CARD' : 'NEXT',
                            style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      );
    },
  );
}

Future<Map<String, dynamic>?> _checkUserCard(BuildContext context) async {
  final authViewModel = Provider.of<AuthViewModel>(context, listen: false);
  final userEmail = authViewModel.userEmail;

  if (userEmail != null && userEmail.isNotEmpty) {
    try {
      final response =
          await Supabase.instance.client
              .from('user_card')
              .select('user_hash_id, proxy_card_number')
              .eq('user_email', userEmail.trim().toLowerCase())
              .maybeSingle();

      if (response != null) {
        debugPrint("[CHECK USER CARD] User found in user_card table");
        return response;
      }
    } catch (e) {
      debugPrint("[CHECK USER CARD] Error checking user_card: $e");
    }
  }
  debugPrint("[CHECK USER CARD] No user found in user_card table");
  return null;
}

Widget buildQuickActionsRow(
  BuildContext context,
  CardViewModel viewModel,
  Map<String, dynamic> theme,
) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceAround,
    children: [
      _buildActionButton(
        icon:
            viewModel.isCardActive
                ? FontAwesomeIcons.lock
                : FontAwesomeIcons.lockOpen,
        label: viewModel.isCardActive ? "Freeze" : "Unfreeze",
        theme: theme,
        onPressed: viewModel.toggleCardActivation,
      ),
      _buildActionButton(
        icon: FontAwesomeIcons.qrcode,
        label: "Pay",
        theme: theme,
        onPressed: () => _showPaymentOptions(context),
      ),
      _buildActionButton(
        icon: FontAwesomeIcons.wallet,
        label: "Wallet",
        theme: theme,
        onPressed: () => showWalletOptions(context, viewModel),
      ),
    ],
  );
}

Widget _buildActionButton({
  required IconData icon,
  required String label,
  required Map<String, dynamic> theme,
  required VoidCallback onPressed,
}) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        icon: FaIcon(icon),
        color: theme["button_highlight"] as Color? ?? const Color(0xFF6200EE),
        onPressed: onPressed,
        iconSize: 24,
      ),
      const SizedBox(height: 4),
      Text(
        label,
        style: TextStyle(
          color: theme["text_color"] as Color? ?? Colors.black,
          fontSize: 12,
        ),
      ),
    ],
  );
}

Widget buildCardStatusTile(
  CardViewModel viewModel,
  Map<String, dynamic> theme,
) {
  return ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(
        color: theme["card_border"] as Color? ?? Colors.grey.shade300,
      ),
    ),
    leading: Icon(
      viewModel.isCardActive ? Icons.check_circle : Icons.remove_circle,
      color:
          viewModel.isCardActive
              ? (theme["positive_amount"] as Color? ?? Colors.green)
              : (theme["negative_amount"] as Color? ?? Colors.red),
    ),
    title: Text(
      viewModel.isCardActive ? "Card is active" : "Card is frozen",
      style: TextStyle(
        color: theme["text_color"] as Color? ?? Colors.black,
        fontWeight: FontWeight.w500,
      ),
    ),
    trailing: TextButton(
      onPressed: viewModel.toggleCardActivation,
      child: Text(
        viewModel.isCardActive ? "FREEZE CARD" : "ACTIVATE CARD",
        style: TextStyle(
          color: theme["button_highlight"] as Color? ?? const Color(0xFF6200EE),
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
  );
}

void showCountrySelectionDialog(BuildContext context) {
  final viewModel = Provider.of<CardViewModel>(context, listen: false);
  final countries = ['USA', 'UK', 'Canada', 'Australia', 'Germany', 'France'];

  showDialog(
    context: context,
    builder:
        (context) => AlertDialog(
          title: const Text('Select Country for Card Options'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: countries.length,
              itemBuilder: (context, index) {
                return ListTile(
                  title: Text(countries[index]),
                  onTap: () {
                    viewModel.selectCountry(countries[index]);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Card Options for ${countries[index]} generated',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
  );
}

void _showPaymentOptions(BuildContext context) {
  showModalBottomSheet(
    context: context,
    builder:
        (context) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.qr_code),
                title: const Text('Show QR Code'),
                onTap: () {
                  Navigator.pop(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.copy),
                title: const Text('Copy Card Details'),
                onTap: () {
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
  );
}

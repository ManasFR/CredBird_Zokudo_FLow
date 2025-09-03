import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:credbird/viewmodel/authentication_provider.dart';
import 'physical_card.dart'; // Import PhysicalCardRequest

class UserCard extends StatefulWidget {
  final String userHashId;
  final String proxyCardNumber;

  const UserCard({
    super.key,
    required this.userHashId,
    required this.proxyCardNumber,
  });

  @override
  State<UserCard> createState() => _UserCardState();
}

class _UserCardState extends State<UserCard> with TickerProviderStateMixin {
  List<dynamic> cards = [];
  bool isLoading = true;
  String errorMessage = '';
  Map<String, dynamic> theme = {
    "button_highlight": const Color(0xFF6200EE),
    "scaffold_background": Colors.white,
    "text_color": Colors.black,
    "card_border": Colors.grey.shade300,
    "positive_amount": Colors.green,
    "negative_amount": Colors.red,
  };
  bool isFrontSide = true;
  late AnimationController _controller;
  late Animation<double> _animation;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          isFrontSide = false;
        });
      } else if (status == AnimationStatus.dismissed) {
        setState(() {
          isFrontSide = true;
        });
      }
    });
    _animation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);
    _tabController = TabController(length: 2, vsync: this);
    _fetchCardList();
  }

  @override
  void dispose() {
    _controller.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchCardList() async {
    final authViewModel = Provider.of<AuthViewModel>(context, listen: false);
    final userEmail = authViewModel.userEmail;

    if (userEmail != null && userEmail.isNotEmpty) {
      try {
        final response = await Supabase.instance.client
            .from('user_card')
            .select()
            .eq('user_email', userEmail.trim().toLowerCase())
            .eq('user_hash_id', widget.userHashId)
            .eq('proxy_card_number', widget.proxyCardNumber);

        if (response.isNotEmpty) {
          List<dynamic> enrichedCards = [];
          for (var card in response) {
            final proxyCardNumber = card['proxy_card_number'] ?? '';
            String amount = card['balance']?.toString() ?? '50.0';

            // Check card_load_zokudo for matching proxy_number
            try {
              final loadResponse =
                  await Supabase.instance.client
                      .from('card_load_zokudo')
                      .select('source_amount')
                      .eq('proxy_card_number', proxyCardNumber)
                      .maybeSingle();

              if (loadResponse != null &&
                  loadResponse['source_amount'] != null) {
                amount = loadResponse['source_amount'].toString();
                debugPrint(
                  "[FETCH CARD LIST] Found source_amount: $amount for proxy_card_number: $proxyCardNumber",
                );
              } else {
                debugPrint(
                  "[FETCH CARD LIST] No source_amount found for proxy_card_number: $proxyCardNumber",
                );
              }
            } catch (e) {
              debugPrint("[FETCH CARD LIST] Error fetching source_amount: $e");
            }

            enrichedCards.add({...card, 'amount': amount});
          }

          setState(() {
            cards = enrichedCards;
            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
            errorMessage = 'No cards found in database';
          });
        }
      } catch (e) {
        debugPrint('Error fetching cards from Supabase: $e');
        setState(() {
          isLoading = false;
          errorMessage = 'Error fetching cards';
        });
      }
    } else {
      await _fetchCardListFromApi();
    }
  }

  Future<void> _fetchCardListFromApi() async {
    final token = await _fetchAuthToken();
    if (token == null) {
      setState(() {
        isLoading = false;
        errorMessage = 'Failed to get token';
      });
      return;
    }

    final baseUrl = dotenv.env['BASE_URL'];
    final programUrl = dotenv.env['PROGRAM_URL'];

    if (baseUrl == null || programUrl == null) {
      setState(() {
        isLoading = false;
        errorMessage = 'API config missing';
      });
      return;
    }

    final url =
        '$baseUrl/card-service/$programUrl/api/v1/getCardListBasedOnfilter';
    final headers = {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };

    final today = DateTime.now();
    final lastMonth = today.subtract(const Duration(days: 30));
    final dateFormat = DateFormat('dd/MM/yyyy');
    final dateRange =
        '${dateFormat.format(lastMonth)} - ${dateFormat.format(today)}';

    final requestBody = {
      'page': 0,
      'size': 100000,
      'kit_no': widget.proxyCardNumber,
      'card_type': '',
      'card_status': 'ACTIVE',
      'date_range': dateRange,
    };

    debugPrint('Card List Request: ${jsonEncode(requestBody)}');

    try {
      final response = await http.post(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(requestBody),
      );
      debugPrint(
        'Card List Response: ${response.statusCode} - ${response.body}',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final allCards = data['cards_list']['content'] as List<dynamic>;
        final filteredCards =
            allCards
                .where((card) => card['customer_hash_id'] == widget.userHashId)
                .toList();
        setState(() {
          cards = filteredCards;
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
          errorMessage = 'Failed: ${response.statusCode}';
        });
      }
    } catch (e) {
      debugPrint('Error: $e');
      setState(() {
        isLoading = false;
        errorMessage = 'Error fetching cards';
      });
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
      return null;
    }

    final tokenUrl = '$baseUrl/product-service/token/createToken';
    final headers = {
      'ProgramUrl': programUrl,
      'Authorization':
          'Basic ${base64Encode(utf8.encode('$username:$password'))}',
    };

    try {
      final response = await http.get(Uri.parse(tokenUrl), headers: headers);
      if (response.statusCode == 200) {
        final responseBody = jsonDecode(response.body);
        final token = responseBody['authorization_token']?.toString();
        return token?.replaceFirst('Bearer ', '');
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching token: $e');
      return null;
    }
  }

  void _flipCard() {
    if (_controller.isCompleted) {
      _controller.reverse();
    } else {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Cards'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor:
              theme["button_highlight"] as Color? ?? const Color(0xFF6200EE),
          labelColor: theme["text_color"] as Color? ?? Colors.black,
          unselectedLabelColor: (theme["text_color"] as Color? ?? Colors.black)
              .withOpacity(0.6),
          tabs: const [Tab(text: 'Virtual Card'), Tab(text: 'Physical Card')],
        ),
      ),
      body:
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : errorMessage.isNotEmpty
              ? Center(
                child: Text(
                  errorMessage,
                  style: const TextStyle(color: Colors.red),
                ),
              )
              : TabBarView(
                controller: _tabController,
                children: [
                  // Virtual Card Tab
                  cards.isEmpty
                      ? const Center(child: Text('No virtual cards found'))
                      : ListView.builder(
                        itemCount: cards.length,
                        itemBuilder: (context, index) {
                          final card = cards[index];
                          final maskCardNumber =
                              card['mask_card_number'] ?? 'N/A';
                          final kitNumber = card['proxy_card_number'] ?? 'N/A';
                          final expiryDate = card['expiry_date'] ?? 'N/A';
                          final amount = card['amount'] ?? '50.0';

                          return GestureDetector(
                            onHorizontalDragEnd: (details) => _flipCard(),
                            child: Card(
                              margin: const EdgeInsets.all(8),
                              child: AnimatedBuilder(
                                animation: _animation,
                                builder: (context, child) {
                                  return Transform(
                                    transform: Matrix4.rotationY(
                                      _animation.value * 3.14159,
                                    ),
                                    alignment: Alignment.center,
                                    child:
                                        isFrontSide
                                            ? buildCardFront(
                                              CardViewModel2(
                                                cardNumber:
                                                    'XXXX XXXX XXXX $maskCardNumber',
                                                cardHolder: 'John Doe',
                                                expiryDate:
                                                    expiryDate.length == 4
                                                        ? '${expiryDate.substring(0, 2)}/${expiryDate.substring(2)}'
                                                        : expiryDate,
                                                cvv: amount,
                                              ),
                                              theme,
                                            )
                                            : buildCardBack(
                                              CardViewModel2(
                                                cardNumber:
                                                    'XXXX XXXX XXXX $maskCardNumber',
                                                cardHolder: kitNumber,
                                                expiryDate:
                                                    expiryDate.length == 4
                                                        ? '${expiryDate.substring(0, 2)}/${expiryDate.substring(2)}'
                                                        : expiryDate,
                                                cvv: amount,
                                              ),
                                              theme,
                                            ),
                                  );
                                },
                              ),
                            ),
                          );
                        },
                      ),
                  // Physical Card Tab
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'No Physical Card Available',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder:
                                    (context) => PhysicalCardRequest(
                                      userHashId: widget.userHashId,
                                      proxyCardNumber: widget.proxyCardNumber,
                                      pocketName:
                                          'Default Pocket', // Update later if needed
                                    ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                theme["button_highlight"] as Color? ??
                                const Color(0xFF6200EE),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 20,
                            ),
                          ),
                          child: const Text(
                            'Apply for Physical Card',
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
    );
  }

  Widget buildCardFront(CardViewModel2 viewModel, Map<String, dynamic> theme) {
    return Container(
      height: 250,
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
                "RuPay",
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
                viewModel.cardNumber,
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
              const SizedBox(height: 16),
              Text(
                "Amount: ₹${viewModel.cvv}",
                style: TextStyle(
                  color: theme["scaffold_background"] as Color? ?? Colors.white,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildCardBack(CardViewModel2 viewModel, Map<String, dynamic> theme) {
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.rotationY(3.14159),
      child: Container(
        height: 250,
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
                  "Kit Number",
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
                        theme["scaffold_background"] as Color? ?? Colors.white,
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
                          "AMOUNT",
                          style: TextStyle(
                            color: (theme["scaffold_background"] as Color? ??
                                    Colors.white)
                                .withOpacity(0.7),
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          "₹${viewModel.cvv}",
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
                "RuPay",
                style: TextStyle(
                  color: theme["scaffold_background"] as Color? ?? Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CardViewModel2 {
  final String cardNumber;
  final String cardHolder;
  final String expiryDate;
  final String cvv;

  CardViewModel2({
    required this.cardNumber,
    required this.cardHolder,
    required this.expiryDate,
    required this.cvv,
  });
}

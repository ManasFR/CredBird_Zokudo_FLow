// ignore_for_file: unused_local_variable

import 'package:credbird/viewmodel/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:credbird/viewmodel/send_page_viewmodels/send_money_provider.dart';
import 'package:credbird/viewmodel/home_page_viewmodels/forex_rates_provider.dart';

class LRSInformationStep extends StatefulWidget {
  final VoidCallback onContinue;
  final VoidCallback onBack;

  const LRSInformationStep({
    super.key,
    required this.onContinue,
    required this.onBack,
  });

  @override
  State<LRSInformationStep> createState() => _LRSInformationStepState();
}

class _LRSInformationStepState extends State<LRSInformationStep> {
  final List<Map<String, dynamic>> _lrsData = [];
  final TextEditingController _amountInrController = TextEditingController();
  final TextEditingController _amountUsdController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _datesController = TextEditingController();
  String _selectedInfoType = 'Transaction Done outside the Pay2Remit in 24-25';

  @override
  void initState() {
    super.initState();
    _amountInrController.addListener(_onInrAmountChanged);
  }

  @override
  void dispose() {
    _amountInrController.removeListener(_onInrAmountChanged);
    _amountInrController.dispose();
    _amountUsdController.dispose();
    _addressController.dispose();
    _datesController.dispose();
    super.dispose();
  }

  void _onInrAmountChanged() async {
    if (_selectedInfoType == 'Transaction Done outside the Pay2Remit in 24-25') {
      final inrText = _amountInrController.text;
      if (inrText.isNotEmpty) {
        final inrAmount = double.tryParse(inrText);
        if (inrAmount != null && inrAmount > 0) {
          final forexProvider = Provider.of<ForexRatesViewModel>(context, listen: false);
          if (forexProvider.forexRates.isEmpty) {
            await forexProvider.fetchForexRates();
          }
          final usdRate = forexProvider.getExchangeRateFor('USD');
          if (usdRate > 0) {
            final usdAmount = inrAmount * usdRate;
            _amountUsdController.text = usdAmount.toStringAsFixed(2);
          }
        }
      } else {
        _amountUsdController.clear();
      }
    }
  }

  Future<double> _calculateUsdAmount(double totalAmount) async {
    if (totalAmount > 0) {
      final forexProvider = Provider.of<ForexRatesViewModel>(context, listen: false);
      if (forexProvider.forexRates.isEmpty) {
        await forexProvider.fetchForexRates();
      }
      final usdRate = forexProvider.getExchangeRateFor('USD');
      return usdRate > 0 ? (totalAmount * usdRate) : 0.0;
    }
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = Provider.of<SendMoneyViewModel>(context);
    final theme = Provider.of<ThemeProvider>(context).themeConfig;

    // Get selected remitter's PAN
    final selectedRemitter = viewModel.remitters.firstWhere(
      (r) => r['_id'] == viewModel.selectedRemitterId,
      orElse: () => <String, dynamic>{},
    );
    final pan = selectedRemitter['remitterPan'];

    // If user selects 'Transaction Done from the Pay2Remit', fetch and show API data
    final isPay2RemitSelected = _selectedInfoType == 'Transaction Done from the Pay2Remit in 24-25';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "LRS Data",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            "Note: USD equivalent amount is to calculate the LRS limit.",
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
          const SizedBox(height: 16),

          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    value: _selectedInfoType,
                    decoration: const InputDecoration(
                      labelText: "Transaction Type",
                    ),
                    items: const [
                      DropdownMenuItem(
                        value:
                            'Transaction Done outside the Pay2Remit in 24-25',
                        child: Text('Transaction Done outside the Pay2Remit'),
                      ),
                      DropdownMenuItem(
                        value: 'Transaction Done from the Pay2Remit in 24-25',
                        child: Text('Transaction Done from the Pay2Remit'),
                      ),
                    ],
                    onChanged: (value) async {
                      setState(() {
                        _selectedInfoType = value!;
                      });
                      if (value == 'Transaction Done from the Pay2Remit in 24-25') {
                        // Fetch LRS data from API (requires PAN)
                        print('[LRS UI] User selected Pay2Remit LRS. PAN: '
                          + (pan?.toString() ?? 'null'));
                        if (pan != null) {
                          await viewModel.fetchPay2RemitLrsData(pan);
                          print('[LRS UI] API LRS data: '
                            + viewModel.pay2RemitLrsData.toString());
                          if (viewModel.pay2RemitLrsError != null) {
                            print('[LRS UI] API LRS error: '
                              + viewModel.pay2RemitLrsError!);
                          }
                          // Add fetched LRS data to lrsList if present
                          if (viewModel.pay2RemitLrsData != null) {
                            // Calculate USD amount from total amount
                            double usdAmount = 0;
                            final totalAmount = (viewModel.pay2RemitLrsData!['totalAmount'] ?? 0).toDouble();
                            if (totalAmount > 0) {
                              final forexProvider = Provider.of<ForexRatesViewModel>(context, listen: false);
                              if (forexProvider.forexRates.isEmpty) {
                                await forexProvider.fetchForexRates();
                              }
                              final usdRate = forexProvider.getExchangeRateFor('USD');
                              usdAmount = usdRate > 0 ? (totalAmount * usdRate) : 0;
                            }
                            
                            final lrs = {
                              'info': 'Transaction Done from the Pay2Remit in 24-25',
                              'amount': viewModel.pay2RemitLrsData!['totalAmount']?.toString() ?? '',
                              'usdAmount': usdAmount,
                              'address': viewModel.pay2RemitLrsData!['address'] ?? '',
                              'dates': viewModel.pay2RemitLrsData!['outsideDate'] ?? '',
                              'addressPlaceHolder': '',
                              'datesPlaceHolder': '',
                              'disabled': true,
                            };
                            print('[LRS UI] outsideDate value: ${viewModel.pay2RemitLrsData!['outsideDate']}');
                            print('[LRS UI] dates field value: ${lrs['dates']}');
                            viewModel.addLRSInfo(lrs);
                            print('[LRS UI] Added Pay2Remit LRS to lrsList: ' + lrs.toString());
                          }
                        }
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  if (isPay2RemitSelected) ...[
                    if (viewModel.isFetchingPay2RemitLrs)
                      const Center(child: CircularProgressIndicator()),
                    if (viewModel.pay2RemitLrsError != null)
                      Text('Error: ${viewModel.pay2RemitLrsError}', style: const TextStyle(color: Colors.red)),
                    if (viewModel.pay2RemitLrsData != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total Amount (INR): ${viewModel.pay2RemitLrsData!['totalAmount'] ?? '-'}'),
                          Text('Amount A (INR): ${viewModel.pay2RemitLrsData!['amountA'] ?? '-'}'),
                          Text('Amount B (INR): ${viewModel.pay2RemitLrsData!['amountB'] ?? '-'}'),
                          FutureBuilder<double>(
                            future: _calculateUsdAmount((viewModel.pay2RemitLrsData!['totalAmount'] ?? 0).toDouble()),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState == ConnectionState.waiting) {
                                return Text('Calculating USD Amount...');
                              }
                              return Text('USD Amount: \$${snapshot.data?.toStringAsFixed(2) ?? '0.00'}');
                            },
                          ),
                          Text('Address: ${viewModel.pay2RemitLrsData!['address'] ?? '-'}'),
                          Text('Outside Date: ${viewModel.pay2RemitLrsData!['outsideDate'] ?? '-'}'),
                        ],
                      ),
                  ] else ...[
                  TextFormField(
                    controller: _amountInrController,
                    decoration: const InputDecoration(
                      labelText: "Amount in INR ",
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _amountUsdController,
                    decoration: const InputDecoration(
                        labelText: "Amount in USD ( 24) equivalent",
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: "Name and Address",
                      hintText:
                          "Enter comma separated Name and address of transactions done outside platform",
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _datesController,
                          decoration: const InputDecoration(
                            labelText: "Dates [DD/MM/YYYY]",
                            hintText: "Enter comma separated dates",
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.calendar_today),
                        onPressed: () async {
                          final DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            final dateStr =
                                "${picked.day}/${picked.month}/${picked.year}";
                            if (_datesController.text.isEmpty) {
                              _datesController.text = dateStr;
                            } else {
                              _datesController.text =
                                  "${_datesController.text}, $dateStr";
                            }
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme["buttonHighlight"],
                      padding: const EdgeInsets.symmetric(
                        horizontal: 26,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () async {
                      if (_amountInrController.text.isNotEmpty) {
                        double usdAmount = 0;
                        if (_selectedInfoType == 'Transaction Done outside the Pay2Remit in 24-25') {
                          final forexProvider = Provider.of<ForexRatesViewModel>(context, listen: false);
                          if (forexProvider.forexRates.isEmpty) {
                            await forexProvider.fetchForexRates();
                          }
                          final inrAmount = double.tryParse(_amountInrController.text) ?? 0;
                          final usdRate = forexProvider.getExchangeRateFor('USD');
                          usdAmount = usdRate > 0 ? (inrAmount * usdRate) : 0;
                        } else {
                          usdAmount = _amountUsdController.text.isEmpty
                              ? 0
                              : double.tryParse(_amountUsdController.text) ?? 0;
                        }
                        viewModel.addLRSInfo({
                          'info': _selectedInfoType,
                          'amount': _amountInrController.text,
                          'usdAmount': usdAmount,
                          'address': _addressController.text,
                          'dates': _datesController.text,
                          'addressPlaceHolder': "Enter comma separated Name and address of transactions done outside platform",
                          'datesPlaceHolder': "Enter comma separated dates of transactions done outside",
                          'disabled': false,
                        });
                        setState(() {
                          _lrsData.add({
                            'info': _selectedInfoType,
                            'amount': _amountInrController.text,
                            'usdAmount': usdAmount,
                            'address': _addressController.text,
                            'dates': _datesController.text,
                            'addressPlaceHolder': "Enter comma separated Name and address of transactions done outside platform",
                            'datesPlaceHolder': "Enter comma separated dates of transactions done outside",
                            'disabled': false,
                          });
                          _amountInrController.clear();
                          _amountUsdController.clear();
                          _addressController.clear();
                          _datesController.clear();
                        });
                      }
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.playlist_add, color: Colors.white),
                        const SizedBox(width: 8),
                        Text(
                          "Add LRS Entry",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: theme["backgroundColor"],
                          ),
                        ),
                      ],
                    ),
                  ),
                  ],
                ],
              ),
            ),
          ),

          if (_lrsData.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              "Added LRS Entries:",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            ..._lrsData.map(
              (entry) => ListTile(
                title: Text(entry['info']),
                subtitle: Text(
                  "Amount: ${entry['amount']} INR (${entry['usdAmount']} USD)",
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: () {
                    setState(() {
                      _lrsData.remove(entry);
                    });
                  },
                ),
              ),
            ),
          ],

          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme["buttonHighlight"],
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: widget.onBack,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Back",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: theme["backgroundColor"],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme["buttonHighlight"],
                    padding: const EdgeInsets.symmetric(
                      horizontal: 26,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: widget.onContinue,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Next",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: theme["backgroundColor"],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

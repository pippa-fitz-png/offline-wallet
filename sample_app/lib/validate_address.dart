import 'package:flutter/material.dart';
import 'wallet_ffi.dart';

class ValidateAddressPage extends StatefulWidget {
  const ValidateAddressPage({super.key});

  @override
  State<ValidateAddressPage> createState() => _ValidateAddressPageState();
}

class _ValidateAddressPageState extends State<ValidateAddressPage> {
  final _addressController = TextEditingController();

  bool _isLoading = false;

  Map<String, dynamic>? _result;

  void _validate() async {
    final address = _addressController.text.trim();

    if (address.isEmpty) {
      _showError('Please enter an address.');
      return;
    }

    setState(() {
      _isLoading = true;
      _result = null;
    });

    await Future.delayed(const Duration(milliseconds: 400));

    try {
      final result = WalletFfi().validateAddress(address);

      setState(() {
        _isLoading = false;
        _result = result;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Validation failed: $e');
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isValid = _result?['valid'] ?? false;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Validate Address',
            style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _buildTextField(),
            const SizedBox(height: 20),
            _buildButton(),
            const SizedBox(height: 20),

            if (_result != null) _buildResultCard(isValid),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField() {
    return TextField(
      controller: _addressController,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'Enter wallet address',
        hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
        filled: true,
        fillColor: Colors.white.withOpacity(0.05),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  Widget _buildButton() {
    return ElevatedButton(
      onPressed: _isLoading ? null : _validate,
      child: _isLoading
          ? const CircularProgressIndicator(color: Colors.white)
          : const Text('Validate'),
    );
  }

  Widget _buildResultCard(bool isValid) {
    final color = isValid ? Colors.greenAccent : Colors.redAccent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isValid ? '✅ Valid Address' : '❌ Invalid Address',
            style: TextStyle(color: color, fontSize: 16),
          ),
          const SizedBox(height: 10),

          _buildRow('Type', _result?['type']),
          _buildRow('Network', _result?['network']),

          if (isValid) ...[
            const Divider(color: Colors.white24),

           _buildRow('Public Spend Key', _result?['spend_pub']),
           _buildRow('Public View Key', _result?['view_pub']),
          ]
        ],
      ),
    );
  }

  Widget _buildRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(
        '$label: ${value ?? "N/A"}',
        style: const TextStyle(color: Colors.white70, fontSize: 13),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';

class CustomTokenInspectionScreen extends StatefulWidget {
  const CustomTokenInspectionScreen({super.key});

  @override
  State<CustomTokenInspectionScreen> createState() => _CustomTokenInspectionScreenState();
}

class _CustomTokenInspectionScreenState extends State<CustomTokenInspectionScreen> {
  final TextEditingController _contractController = TextEditingController();
  final TextEditingController _walletController = TextEditingController();
  final TextEditingController _txIdController = TextEditingController();
  Map<String, dynamic>? _txResult;
  bool _txLoading = false;
  String _network = 'mainnet';
  Map<String, dynamic>? _result;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _contractController.dispose();
    _walletController.dispose();
    _txIdController.dispose();
    super.dispose();
  }

  Future<void> _inspect() async {
    if (_contractController.text.trim().isEmpty) {
      setState(() => _error = 'Enter a custom TRON token contract address.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final api = Provider.of<authprovider>(context, listen: false);
      final result = await api.inspectCustomToken(
        contractAddress: _contractController.text,
        walletAddress: _walletController.text,
        network: _network,
      );
      if (!mounted) return;
      setState(() => _result = result);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }


  Future<void> _verifyTransaction() async {
    if (_txIdController.text.trim().isEmpty) {
      setState(() => _error = 'Enter a TRON transaction ID.');
      return;
    }
    setState(() {
      _txLoading = true;
      _error = null;
      _txResult = null;
    });
    try {
      final api = Provider.of<authprovider>(context, listen: false);
      final result = await api.verifyTronTransaction(
        txId: _txIdController.text,
        network: _network,
      );
      if (!mounted) return;
      setState(() => _txResult = result);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _txLoading = false);
    }
  }

  Widget _input(String label, TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white),
      autocorrect: false,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: const Color(0xFF25105E),
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 3),
          SelectableText(value, style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF110336),
      appBar: AppBar(
        title: const Text('Custom token inspection'),
        backgroundColor: const Color(0xFF1C055C),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF4A3100),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Read-only TRON contract inspection. This tool reads public token metadata and balances; it does not mint, transfer, approve, change token prices, or alter wallet balances. A token name or symbol does not establish that it is issued by Tether or worth USD 1.',
              style: TextStyle(color: Colors.white),
            ),
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            value: _network,
            dropdownColor: const Color(0xFF25105E),
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Network',
              labelStyle: TextStyle(color: Colors.white70),
              filled: true,
              fillColor: Color(0xFF25105E),
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'mainnet', child: Text('TRON Mainnet')),
              DropdownMenuItem(value: 'testnet', child: Text('TRON Nile Testnet')),
            ],
            onChanged: (value) => setState(() {
              _network = value ?? 'mainnet';
              _result = null;
              _error = null;
            }),
          ),
          const SizedBox(height: 14),
          _input('Custom TRC-20 contract address', _contractController, 'Enter contract address beginning with T...'),
          const SizedBox(height: 14),
          _input('Wallet address (optional)', _walletController, 'Enter wallet address to read balance'),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _loading ? null : _inspect,
            icon: const Icon(Icons.search),
            label: Text(_loading ? 'Reading contract…' : 'Inspect custom token on-chain'),
          ),
          const SizedBox(height: 28),
          const Divider(color: Colors.white24),
          const SizedBox(height: 12),
          const Text('Verify a TRON transaction', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text('Checks the selected network for a transaction receipt. A transaction hash alone is not proof of success.', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 10),
          _input('Transaction ID (64 hexadecimal characters)', _txIdController, 'Transaction hash'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _txLoading ? null : _verifyTransaction,
            icon: const Icon(Icons.verified_outlined),
            label: Text(_txLoading ? 'Checking receipt…' : 'Verify transaction on-chain'),
          ),
          if (_txResult != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFF25105E), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white24)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_txResult!['status']?.toString() ?? 'Unknown', style: const TextStyle(color: Colors.lightGreenAccent, fontWeight: FontWeight.bold)),
                _detail('Transaction ID', _txResult!['txId']?.toString() ?? ''),
                _detail('Network', _txResult!['network']?.toString() ?? _network),
                _detail('Execution result', _txResult!['executionResult']?.toString() ?? 'Not yet available'),
                _detail('Block number', _txResult!['blockNumber']?.toString() ?? 'Pending'),
                _detail('Confirmations', _txResult!['confirmations']?.toString() ?? 'Not confirmed'),
                _detail('Fee (SUN)', _txResult!['feeSun']?.toString() ?? 'Not available'),
                const SizedBox(height: 8),
                Text(_txResult!['message']?.toString() ?? '', style: const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          if (_result != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF25105E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('CUSTOM TRC-20 CONTRACT', style: TextStyle(color: Colors.lightGreenAccent, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Text(
                    '${_result!['walletBalance'] ?? 'Balance not requested'} ${_result!['symbol'] ?? ''}',
                    style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  _detail('Token name', _result!['name']?.toString() ?? 'Not provided'),
                  _detail('Symbol', _result!['symbol']?.toString() ?? 'Not provided'),
                  _detail('Decimals', _result!['decimals']?.toString() ?? 'Not provided'),
                  _detail('Total supply', _result!['totalSupply']?.toString() ?? 'Not available'),
                  _detail('Network', _result!['network']?.toString() ?? _network),
                  _detail('Contract', _result!['contractAddress']?.toString() ?? ''),
                  if (_result!['walletAddress'] != null)
                    _detail('Wallet', _result!['walletAddress'].toString()),
                  _detail('Read status', _result!['readFromChain'] == true ? 'Read from blockchain RPC' : 'Not verified'),
                  _detail('Source-code verification', _result!['contractSourceVerified'] == true ? 'Verified' : 'Not established by this check'),
                  _detail('Market price', 'Not supplied by this endpoint'),
                  const SizedBox(height: 12),
                  Text(
                    _result!['warning']?.toString() ?? 'Token metadata is not proof of issuer identity or market value.',
                    style: const TextStyle(color: Colors.orangeAccent, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

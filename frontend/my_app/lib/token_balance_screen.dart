import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';

class TokenBalanceScreen extends StatefulWidget {
  const TokenBalanceScreen({super.key});

  @override
  State<TokenBalanceScreen> createState() => _TokenBalanceScreenState();
}

class _TokenBalanceScreenState extends State<TokenBalanceScreen> {
  final TextEditingController _addressController = TextEditingController();
  String _network = 'mainnet';
  Map<String, dynamic>? _result;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });
    try {
      final api = Provider.of<authprovider>(context, listen: false);
      final result = await api.getTokenBalance(
        _addressController.text,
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

  @override
  Widget build(BuildContext context) {
    final isTestnet = _network == 'testnet';
    return Scaffold(
      backgroundColor: const Color(0xFF110336),
      appBar: AppBar(
        title: const Text('Verified token balance'),
        backgroundColor: const Color(0xFF1C055C),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF25105E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white24),
            ),
            child: Text(
              'Read-only blockchain verification. This screen never mints tokens or changes a wallet balance. Testnet tokens have no mainnet value.',
              style: const TextStyle(color: Colors.white70),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Network', style: TextStyle(color: Colors.white)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _network,
            dropdownColor: const Color(0xFF25105E),
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              filled: true,
              fillColor: Color(0xFF25105E),
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'mainnet', child: Text('TRON Mainnet • genuine USDT')),
              DropdownMenuItem(value: 'testnet', child: Text('TRON Nile Testnet • test token')),
            ],
            onChanged: (value) {
              if (value != null) setState(() { _network = value; _result = null; });
            },
          ),
          const SizedBox(height: 16),
          const Text('TRON wallet address', style: TextStyle(color: Colors.white)),
          const SizedBox(height: 8),
          TextField(
            controller: _addressController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Enter a T... address',
              hintStyle: TextStyle(color: Colors.white54),
              filled: true,
              fillColor: Color(0xFF25105E),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : _verify,
            child: Text(_loading ? 'Checking blockchain…' : 'Verify on-chain balance'),
          ),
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
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(isTestnet ? 'TESTNET TOKEN BALANCE' : 'VERIFIED MAINNET BALANCE',
                    style: TextStyle(color: isTestnet ? Colors.orangeAccent : Colors.greenAccent, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Text('${_result!['balance']} ${_result!['asset']}',
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Network: ${_result!['network']}', style: const TextStyle(color: Colors.white70)),
                  SelectableText('Contract: ${_result!['contractAddress']}', style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 8),
                  Text(isTestnet ? 'Test token only • no mainnet value' : 'Read from TRON Mainnet • not an app-created credit',
                    style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

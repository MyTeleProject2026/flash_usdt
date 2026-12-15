import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';

class SimulationRecipientVerificationScreen extends StatefulWidget {
  const SimulationRecipientVerificationScreen({super.key});

  @override
  State<SimulationRecipientVerificationScreen> createState() => _SimulationRecipientVerificationScreenState();
}

class _SimulationRecipientVerificationScreenState extends State<SimulationRecipientVerificationScreen> {
  final _claimCode = TextEditingController();
  Map<String, dynamic>? _record;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _claimCode.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _claimCode.text.trim();
    if (code.length < 32 || code.length > 100) {
      setState(() {
        _error = 'Enter the complete recipient verification code.';
        _record = null;
      });
      return;
    }
    setState(() { _loading = true; _error = null; _record = null; });
    try {
      final record = await context.read<authprovider>().getSimulationCredit(code);
      if (!mounted) return;
      setState(() => _record = record);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _resultCard(Map<String, dynamic> data) {
    final expired = data['status']?.toString().startsWith('EXPIRED') ?? false;
    return Card(
      color: const Color(0xFF25105E),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            expired ? 'SIMULATION EXPIRED' : 'SIMULATION RECORD VERIFIED',
            style: TextStyle(color: expired ? Colors.orangeAccent : Colors.lightGreenAccent, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text('${data['amount']} ${data['displaySymbol'] ?? data['asset']}', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Recipient address: ${data['address']}', style: const TextStyle(color: Colors.white)),
          Text('Network context: ${data['network']}', style: const TextStyle(color: Colors.white70)),
          Text('Status: ${data['status']}', style: const TextStyle(color: Colors.white70)),
          Text('Expires: ${data['expiresAt']}', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 12),
          const Text(
            'This is an application-only demonstration record. It is not a TRON transaction, does not change any wallet balance, is not genuine USDT, and cannot be spent or transferred.',
            style: TextStyle(color: Colors.orangeAccent),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF110336),
      appBar: AppBar(
        title: const Text('Recipient verification'),
        backgroundColor: const Color(0xFF1C055C),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Verify a simulation without creating an account', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Text(
            'Paste the private verification code supplied by the sender. A matching record confirms only that a demonstration entry exists in FLASH USDT.',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _claimCode,
            minLines: 2,
            maxLines: 4,
            autocorrect: false,
            enableSuggestions: false,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Recipient verification code',
              labelStyle: TextStyle(color: Colors.white70),
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Color(0xFF25105E),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _loading ? null : _verify,
            child: Text(_loading ? 'Checking…' : 'Verify demonstration record'),
          ),
          if (_error != null) Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ),
          if (_record != null) _resultCard(_record!),
        ],
      ),
    );
  }
}

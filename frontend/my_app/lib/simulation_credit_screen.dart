import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';

class SimulationCreditScreen extends StatefulWidget {
  const SimulationCreditScreen({super.key});

  @override
  State<SimulationCreditScreen> createState() => _SimulationCreditScreenState();
}

class _SimulationCreditScreenState extends State<SimulationCreditScreen> {
  final _address = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _claim = TextEditingController();
  Map<String, dynamic>? _created;
  Map<String, dynamic>? _verified;
  List<Map<String, dynamic>> _history = [];
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _address.dispose();
    _amount.dispose();
    _note.dispose();
    _claim.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() { _busy = true; _error = null; _created = null; });
    try {
      final api = context.read<authprovider>();
      final result = await api.createSimulationCredit(
        address: _address.text,
        amount: _amount.text,
        note: _note.text,
      );
      if (mounted) setState(() => _created = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadHistory() async {
    setState(() { _busy = true; _error = null; });
    try {
      final items = await context.read<authprovider>().getMySimulationCredits();
      if (mounted) setState(() => _history = items);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    setState(() { _busy = true; _error = null; _verified = null; });
    try {
      final result = await context.read<authprovider>().getSimulationCredit(_claim.text);
      if (mounted) setState(() => _verified = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(String label, TextEditingController controller, String hint) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: const TextStyle(color: Colors.white70),
          hintStyle: const TextStyle(color: Colors.white38),
          filled: true,
          fillColor: const Color(0xFF25105E),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _creditCard(Map<String, dynamic> data, {bool includeClaim = false}) {
    final claim = data['claimCode']?.toString();
    return Card(
      color: const Color(0xFF25105E),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('SIMULATED CREDIT • NOT REAL USDT', style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('${data['amount']} ${data['displaySymbol'] ?? data['asset']}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          Text('Recipient: ${data['address']}', style: const TextStyle(color: Colors.white70)),
          Text('Network: ${data['network']}', style: const TextStyle(color: Colors.white70)),
          Text('Status: ${data['status']}', style: const TextStyle(color: Colors.orangeAccent)),
          Text('Spendable: ${data['spendable']} • On-chain: ${data['isOnChain']}', style: const TextStyle(color: Colors.white70)),
          Text('Expires: ${data['expiresAt'] ?? 'Not specified'}', style: const TextStyle(color: Colors.white70)),
          if (includeClaim && claim != null) ...[
            const Divider(color: Colors.white24),
            const Text('One-time recipient verification code', style: TextStyle(color: Colors.white70)),
            SelectableText(claim, style: const TextStyle(color: Colors.white)),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: claim));
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Claim code copied. Share it only with the intended recipient.')));
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy claim code'),
            ),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF110336),
      appBar: AppBar(
        title: const Text('Simulation credits'),
        backgroundColor: const Color(0xFF1C055C),
        foregroundColor: Colors.white,
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFF4A3100), borderRadius: BorderRadius.circular(12)),
          child: const Text(
            'DEMO LEDGER ONLY. These FUSDT-SIM records are not USDT, are not blockchain deposits, cannot be spent or transferred, and will not appear as token balances in external wallets. “Mainnet” refers only to the address format/context, not an on-chain transaction.',
            style: TextStyle(color: Colors.white),
          ),
        ),
        const SizedBox(height: 18),
        const Text('Create recipient simulation', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        _field('External TRON recipient address', _address, 'T...'),
        _field('Simulated amount', _amount, 'e.g. 100'),
        _field('Note (optional)', _note, 'Testing only'),
        const SizedBox(height: 12),
        FilledButton(onPressed: _busy ? null : _create, child: Text(_busy ? 'Please wait…' : 'Create non-spendable simulation')),
        if (_created != null) _creditCard(_created!, includeClaim: true),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy ? null : _loadHistory,
          icon: const Icon(Icons.history),
          label: const Text('Load my sent simulation records'),
        ),
        if (_history.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('Your recent recipient records', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ..._history.map((item) => _creditCard(item)),
        ],
        const Divider(color: Colors.white24, height: 32),
        const Text('Recipient verification', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const Text('Recipients can enter the claim code you shared to view the simulation record without signing in.', style: TextStyle(color: Colors.white70)),
        _field('Recipient claim code', _claim, 'Paste claim code'),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: _busy ? null : _verify, child: const Text('Verify simulation record')),
        if (_verified != null) _creditCard(_verified!),
        if (_error != null) Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(_error!, style: const TextStyle(color: Colors.redAccent)),
        ),
      ]),
    );
  }
}

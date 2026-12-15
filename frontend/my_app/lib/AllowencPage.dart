import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';
import 'package:my_app/tron_wallet_bridge.dart';

class AllowancePage extends StatefulWidget {
  const AllowancePage({super.key});
  @override
  State<AllowancePage> createState() => _AllowancePageState();
}

class _AllowancePageState extends State<AllowancePage> {
  final _owner = TextEditingController();
  final _spender = TextEditingController();
  final _contract = TextEditingController();
  final _amount = TextEditingController(text: '0');
  final _wallet = TronWalletBridge();
  String _network = 'testnet';
  Map<String, dynamic>? _allowance;
  Map<String, dynamic>? _prepared;
  Map<String, dynamic>? _broadcast;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _owner.dispose(); _spender.dispose(); _contract.dispose(); _amount.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() { _busy = true; _error = null; });
    try {
      final result = await _wallet.connect(network: _network);
      if (mounted) setState(() => _owner.text = result['address'] as String);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _read() async {
    setState(() { _busy = true; _error = null; _allowance = null; });
    try {
      final result = await context.read<authprovider>().getTokenAllowance(
        owner: _owner.text, spender: _spender.text,
        contractAddress: _contract.text, network: _network);
      if (mounted) setState(() => _allowance = result);
    } catch (e) { if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _prepareApproval() async {
    setState(() { _busy = true; _error = null; _prepared = null; _broadcast = null; });
    try {
      final result = await context.read<authprovider>().prepareTokenApproval(
        owner: _owner.text, spender: _spender.text,
        contractAddress: _contract.text, amount: _amount.text, network: _network);
      if (mounted) setState(() => _prepared = result);
    } catch (e) { if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _sign() async {
    final tx = _prepared?['transaction'];
    if (tx is! Map) return;
    setState(() { _busy = true; _error = null; });
    try {
      final result = await _wallet.signAndBroadcast(
        transaction: Map<String, dynamic>.from(tx),
        expectedSender: _owner.text.trim(), network: _network);
      if (mounted) setState(() { _broadcast = result; _prepared = null; });
    } catch (e) { if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', '')); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Widget _field(String label, TextEditingController controller, {String? hint}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(controller: controller, style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(labelText: label, hintText: hint,
        labelStyle: const TextStyle(color: Colors.white70), hintStyle: const TextStyle(color: Colors.white38),
        filled: true, fillColor: const Color(0xFF25105E), border: const OutlineInputBorder())));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF110336),
    appBar: AppBar(title: const Text('TRC-20 Allowance'), backgroundColor: const Color(0xFF1C055C), foregroundColor: Colors.white),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('Read and manage the actual allowance recorded by the selected token contract.',
        style: TextStyle(color: Colors.white70)),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(value: _network, dropdownColor: const Color(0xFF25105E),
        decoration: const InputDecoration(labelText: 'Network', labelStyle: TextStyle(color: Colors.white70)),
        style: const TextStyle(color: Colors.white),
        items: const [DropdownMenuItem(value: 'testnet', child: Text('Nile Testnet')), DropdownMenuItem(value: 'mainnet', child: Text('TRON Mainnet'))],
        onChanged: _busy ? null : (v) => setState(() { _network = v ?? 'testnet'; _allowance = null; _prepared = null; })),
      const SizedBox(height: 12),
      _field('Owner wallet address', _owner),
      OutlinedButton.icon(onPressed: _busy ? null : _connect, icon: const Icon(Icons.account_balance_wallet), label: const Text('Connect TronLink wallet')),
      _field('Spender contract address', _spender),
      _field('TRC-20 token contract address', _contract),
      FilledButton(onPressed: _busy ? null : _read, child: const Text('Read on-chain allowance')),
      if (_allowance != null) Card(color: const Color(0xFF25105E), child: Padding(padding: const EdgeInsets.all(14),
        child: Text('${_allowance!['allowance']} ${_allowance!['symbol']}\nNetwork: ${_allowance!['network']}\nVerified on-chain: ${_allowance!['verifiedOnChain']}',
          style: const TextStyle(color: Colors.white)))),
      const Divider(color: Colors.white24, height: 28),
      _field('New allowance amount (use 0 to revoke)', _amount),
      FilledButton.tonal(onPressed: _busy ? null : _prepareApproval, child: const Text('Prepare wallet-signed approval')),
      if (_prepared != null) Card(color: const Color(0xFF4A3100), child: Padding(padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Review spender: ${_prepared!['spender']}', style: const TextStyle(color: Colors.white)),
          const SizedBox(height: 8),
          const Text('Your wallet will show the transaction for review. Only sign if the token contract, spender, amount and network are correct.', style: TextStyle(color: Colors.white)),
          const SizedBox(height: 8),
          FilledButton(onPressed: _busy ? null : _sign, child: const Text('Sign and broadcast in TronLink')),
        ]))),
      if (_broadcast != null) Card(color: const Color(0xFF173D2A), child: Padding(padding: const EdgeInsets.all(14),
        child: SelectableText('Broadcast: ${_broadcast!['broadcastAccepted']}\nTransaction: ${_broadcast!['txId']}\nExecution: ${_broadcast!['executionResult']}',
          style: const TextStyle(color: Colors.white)))),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Colors.redAccent))),
      if (_busy) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
      const SizedBox(height: 12),
      const Text('Approvals can authorize a spender to move your tokens. Verify the spender carefully. This screen never receives your private key.', style: TextStyle(color: Colors.white54, fontSize: 12)),
    ]),
  );
}

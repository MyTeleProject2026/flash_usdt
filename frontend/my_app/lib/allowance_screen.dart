import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';
import 'package:my_app/tron_wallet_bridge.dart';

class AllowanceScreen extends StatefulWidget {
  const AllowanceScreen({super.key});
  @override
  State<AllowanceScreen> createState() => _AllowanceScreenState();
}

class _AllowanceScreenState extends State<AllowanceScreen> {
  final _owner = TextEditingController();
  final _spender = TextEditingController();
  final _contract = TextEditingController();
  final _amount = TextEditingController(text: '0');
  final _wallet = TronWalletBridge();
  String _network = 'mainnet';
  Map<String, dynamic>? _allowance;
  Map<String, dynamic>? _prepared;
  Map<String, dynamic>? _broadcast;
  String? _error;
  bool _busy = false;
  bool _connecting = false;

  @override
  void dispose() {
    _owner.dispose(); _spender.dispose(); _contract.dispose(); _amount.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() { _connecting = true; _error = null; });
    try {
      final result = await _wallet.connect(network: _network);
      if (!mounted) return;
      setState(() { _owner.text = result['address'] as String; _error = null; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connected ${result['provider']} on ${result['network']}')),
      );
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _connecting = false); }
  }

  Future<void> _read() async {
    setState(() { _busy = true; _error = null; _allowance = null; });
    try {
      final result = await context.read<authprovider>().getTokenAllowance(
        owner: _owner.text, spender: _spender.text,
        contractAddress: _contract.text, network: _network,
      );
      if (mounted) setState(() => _allowance = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _prepare() async {
    setState(() { _busy = true; _error = null; _prepared = null; _broadcast = null; });
    try {
      final result = await context.read<authprovider>().prepareTokenApproval(
        owner: _owner.text, spender: _spender.text,
        contractAddress: _contract.text, amount: _amount.text, network: _network,
      );
      if (mounted) setState(() => _prepared = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _sign() async {
    final tx = _prepared?['transaction'];
    if (tx is! Map) return;
    setState(() { _busy = true; _error = null; _broadcast = null; });
    try {
      final result = await _wallet.signAndBroadcast(
        transaction: Map<String, dynamic>.from(tx),
        expectedSender: _owner.text.trim(), network: _network,
      );
      if (mounted) setState(() => _broadcast = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Widget _field(String label, TextEditingController controller, String hint) =>
    Padding(padding: const EdgeInsets.only(top: 12), child: TextField(
      controller: controller, style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(labelText: label, hintText: hint,
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38), filled: true,
        fillColor: const Color(0xFF25105E), border: const OutlineInputBorder()),
    ));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF110336),
    appBar: AppBar(title: const Text('TRC-20 Allowance'),
      backgroundColor: const Color(0xFF1C055C), foregroundColor: Colors.white),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      Container(padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: const Color(0xFF4A3100), borderRadius: BorderRadius.circular(12)),
        child: const Text('Reads the real on-chain allowance and prepares a wallet-signed TRC-20 approval. Set amount to 0 to revoke an existing allowance. Verify the token contract and spender before signing. The app never receives your private key.',
          style: TextStyle(color: Colors.white))),
      const SizedBox(height: 14),
      DropdownButtonFormField<String>(value: _network,
        dropdownColor: const Color(0xFF25105E), style: const TextStyle(color: Colors.white),
        decoration: const InputDecoration(labelText: 'Network', labelStyle: TextStyle(color: Colors.white70),
          filled: true, fillColor: Color(0xFF25105E), border: OutlineInputBorder()),
        items: const [
          DropdownMenuItem(value: 'mainnet', child: Text('TRON Mainnet')),
          DropdownMenuItem(value: 'testnet', child: Text('TRON Nile Testnet')),
        ],
        onChanged: (v) => setState(() { _network = v ?? 'mainnet'; _allowance = null; _prepared = null; _broadcast = null; _owner.clear(); })),
      const SizedBox(height: 10),
      OutlinedButton.icon(onPressed: _connecting || _busy ? null : _connect,
        icon: const Icon(Icons.account_balance_wallet), label: Text(_connecting ? 'Connecting…' : 'Connect wallet')),
      _field('Owner wallet address', _owner, 'T...'),
      _field('Spender contract / address', _spender, 'T...'),
      _field('TRC-20 token contract address', _contract, 'T...'),
      const SizedBox(height: 14),
      FilledButton(onPressed: _busy ? null : _read, child: Text(_busy ? 'Please wait…' : 'Read on-chain allowance')),
      if (_allowance != null) Card(color: const Color(0xFF25105E), child: Padding(
        padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('VERIFIED ON-CHAIN ALLOWANCE', style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('${_allowance!['allowance']} ${_allowance!['symbol']}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
          Text('Owner: ${_allowance!['owner']}', style: const TextStyle(color: Colors.white70)),
          Text('Spender: ${_allowance!['spender']}', style: const TextStyle(color: Colors.white70)),
          Text('Token: ${_allowance!['contractAddress']}', style: const TextStyle(color: Colors.white70)),
        ]))),
      const Divider(color: Colors.white24, height: 30),
      const Text('Set or revoke allowance', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
      _field('Approval amount (0 revokes)', _amount, '0'),
      const SizedBox(height: 12),
      FilledButton(onPressed: _busy ? null : _prepare, child: const Text('Prepare approval transaction')),
      if (_prepared != null) ...[
        const SizedBox(height: 12),
        const Text('Review carefully before signing', style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
        Text('Approve ${_prepared!['amount']} tokens for spender ${_prepared!['spender']}', style: const TextStyle(color: Colors.white)),
        const Text('This is an unsigned transaction. Nothing has been broadcast yet.', style: TextStyle(color: Colors.white70)),
        FilledButton.icon(onPressed: _busy ? null : _sign, icon: const Icon(Icons.verified_user), label: const Text('Review and sign in wallet')),
      ],
      if (_broadcast != null) Card(color: const Color(0xFF25105E), child: Padding(
        padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_broadcast!['confirmedOnChain'] == true ? 'Confirmed: ${_broadcast!['executionResult']}' : 'Broadcast accepted; confirmation pending',
            style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
          if (_broadcast!['txId'] != null) SelectableText('Transaction ID: ${_broadcast!['txId']}', style: const TextStyle(color: Colors.white)),
          const Text('Refresh the allowance read after confirmation to verify the new on-chain value.', style: TextStyle(color: Colors.white70)),
        ]))),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 12),
        child: Text(_error!, style: const TextStyle(color: Colors.redAccent))),
    ]),
  );
}

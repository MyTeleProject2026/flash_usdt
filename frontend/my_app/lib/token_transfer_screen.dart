import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';
import 'package:my_app/tron_wallet_bridge.dart';

class TokenTransferScreen extends StatefulWidget {
  const TokenTransferScreen({super.key});

  @override
  State<TokenTransferScreen> createState() => _TokenTransferScreenState();
}

class _TokenTransferScreenState extends State<TokenTransferScreen> {
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _amount = TextEditingController();
  final _wallet = TronWalletBridge();
  String _network = 'testnet';
  Map<String, dynamic>? _prepared;
  Map<String, dynamic>? _broadcast;
  String? _error;
  bool _loading = false;
  bool _connecting = false;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _connectWallet() async {
    setState(() { _connecting = true; _error = null; });
    try {
      final result = await _wallet.connect(network: _network);
      if (!mounted) return;
      setState(() {
        _from.text = result['address'] as String;
        _error = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connected ${result['address']} on ${result['network']}')),
      );
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _prepare() async {
    setState(() { _loading = true; _error = null; _prepared = null; _broadcast = null; });
    try {
      final api = Provider.of<authprovider>(context, listen: false);
      final result = await api.prepareTokenTransfer(
        from: _from.text,
        to: _to.text,
        amount: _amount.text,
        network: _network,
      );
      if (mounted) setState(() => _prepared = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signAndBroadcast() async {
    final prepared = _prepared;
    if (prepared == null || prepared['transaction'] is! Map) return;
    setState(() { _loading = true; _error = null; _broadcast = null; });
    try {
      final result = await _wallet.signAndBroadcast(
        transaction: Map<String, dynamic>.from(prepared['transaction'] as Map),
        expectedSender: _from.text.trim(),
        network: _network,
      );
      if (mounted) setState(() => _broadcast = result);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field(String label, TextEditingController controller, String hint) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF110336),
      appBar: AppBar(
        title: const Text('TRON token transfer'),
        backgroundColor: const Color(0xFF1C055C),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF4A3100),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Real on-chain transfers only. Mainnet sends genuine USDT from your own wallet. Testnet uses a separately configured test token. Review the recipient, amount, token contract, network and fee in TronLink before signing. Never share your recovery phrase or private key.',
              style: TextStyle(color: Colors.white),
            ),
          ),
          const SizedBox(height: 16),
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
              DropdownMenuItem(value: 'testnet', child: Text('TRON Nile Testnet • test token only')),
              DropdownMenuItem(value: 'mainnet', child: Text('TRON Mainnet • genuine USDT')),
            ],
            onChanged: (v) => setState(() {
              _network = v ?? 'testnet';
              _prepared = null;
              _broadcast = null;
              _from.clear();
            }),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _connecting || _loading ? null : _connectWallet,
            icon: const Icon(Icons.account_balance_wallet),
            label: Text(_connecting ? 'Connecting wallet…' : 'Connect TronLink wallet'),
          ),
          _field('Sender wallet address (from connected wallet)', _from, 'T...'),
          _field('Recipient wallet address', _to, 'T...'),
          _field('Amount', _amount, 'e.g. 1.25'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : _prepare,
            child: Text(_loading ? 'Preparing…' : 'Prepare transfer'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          if (_prepared != null) ...[
            const SizedBox(height: 18),
            const Text('Review before signing', style: TextStyle(color: Colors.orangeAccent, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('${_prepared!['amount']} ${_prepared!['asset']} • ${_prepared!['network']}', style: const TextStyle(color: Colors.white)),
            Text('From: ${_prepared!['from']}', style: const TextStyle(color: Colors.white70)),
            Text('To: ${_prepared!['to']}', style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 6),
            const Text('Status: unsigned • Not yet broadcast', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 10),
            SelectableText(const JsonEncoder.withIndent('  ').convert(_prepared!['transaction']), style: const TextStyle(color: Colors.white70, fontSize: 11)),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _loading ? null : _signAndBroadcast,
              icon: const Icon(Icons.verified_user),
              label: Text(_loading ? 'Waiting for wallet…' : 'Review and sign in TronLink'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert(_prepared!['transaction'])));
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unsigned transaction JSON copied.')));
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy unsigned transaction JSON'),
            ),
          ],
          if (_broadcast != null) ...[
            const SizedBox(height: 18),
            Text(
              _broadcast!['confirmedOnChain'] == true
                  ? (_broadcast!['executionResult'] == 'SUCCESS' ? 'Confirmed on TRON' : 'Confirmed, but execution failed')
                  : 'Broadcast accepted • confirmation pending',
              style: TextStyle(
                color: _broadcast!['confirmedOnChain'] == true && _broadcast!['executionResult'] == 'SUCCESS'
                    ? Colors.lightGreenAccent : Colors.orangeAccent,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _broadcast!['confirmedOnChain'] == true && _broadcast!['executionResult'] == 'SUCCESS'
                  ? 'The transaction was confirmed by the TRON node. Verify the recipient token balance and transaction details in a trusted explorer.'
                  : 'The node accepted the broadcast, but final confirmation is not verified yet. Check the transaction in a trusted TRON explorer before treating the transfer as complete.',
              style: const TextStyle(color: Colors.white),
            ),
            if (_broadcast!['txId'] != null)
              SelectableText('Transaction ID: ${_broadcast!['txId']}', style: const TextStyle(color: Colors.white70)),
            SelectableText(const JsonEncoder.withIndent('  ').convert(_broadcast), style: const TextStyle(color: Colors.white70, fontSize: 11)),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: _broadcast!['txId']?.toString() ?? ''));
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaction ID copied.')));
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy transaction ID'),
            ),
          ],
        ],
      ),
    );
  }
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';

class TokenTransferScreen extends StatefulWidget {
  const TokenTransferScreen({super.key});

  @override
  State<TokenTransferScreen> createState() => _TokenTransferScreenState();
}

class _TokenTransferScreenState extends State<TokenTransferScreen> {
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _amount = TextEditingController();
  String _network = 'testnet';
  Map<String, dynamic>? _prepared;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    setState(() { _loading = true; _error = null; _prepared = null; });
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
        title: const Text('Prepare token transfer'),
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
              'This prepares an unsigned transaction only. It does not send tokens. The sender must review and sign it in their own TRON wallet. Never share a recovery phrase or private key.',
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
              DropdownMenuItem(value: 'testnet', child: Text('TRON Nile Testnet')),
              DropdownMenuItem(value: 'mainnet', child: Text('TRON Mainnet • genuine USDT')),
            ],
            onChanged: (v) => setState(() { _network = v ?? 'testnet'; _prepared = null; }),
          ),
          _field('Sender wallet address', _from, 'T...'),
          _field('Recipient wallet address', _to, 'T...'),
          _field('Amount', _amount, 'e.g. 1.25'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : _prepare,
            child: Text(_loading ? 'Preparing…' : 'Prepare unsigned transaction'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          if (_prepared != null) ...[
            const SizedBox(height: 18),
            const Text('Unsigned transaction prepared', style: TextStyle(color: Colors.orangeAccent, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('${_prepared!['amount']} ${_prepared!['asset']} • ${_prepared!['network']}', style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 6),
            const Text('Broadcast: NO • Wallet signature required', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 10),
            SelectableText(const JsonEncoder.withIndent('  ').convert(_prepared!['transaction']), style: const TextStyle(color: Colors.white70, fontSize: 11)),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert(_prepared!['transaction'])));
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unsigned transaction JSON copied.')));
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy unsigned transaction JSON'),
            ),
          ],
        ],
      ),
    );
  }
}

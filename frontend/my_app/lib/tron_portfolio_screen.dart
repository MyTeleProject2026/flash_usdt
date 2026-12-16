import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';
import 'package:my_app/tron_wallet_bridge.dart';

class TronPortfolioScreen extends StatefulWidget {
  const TronPortfolioScreen({super.key});

  @override
  State<TronPortfolioScreen> createState() => _TronPortfolioScreenState();
}

class _TronPortfolioScreenState extends State<TronPortfolioScreen> {
  final _wallet = TronWalletBridge();
  final _contracts = TextEditingController();
  String? _address;
  String? _providerLabel;
  Map<String, dynamic>? _portfolio;
  String? _error;
  bool _connecting = false;
  bool _loading = false;

  @override
  void dispose() {
    _contracts.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() { _connecting = true; _error = null; });
    try {
      final result = await _wallet.connect(network: 'mainnet');
      if (!mounted) return;
      setState(() {
        _address = result['address']?.toString();
        _providerLabel = result['provider']?.toString() ?? 'Injected TRON wallet';
        _portfolio = null;
      });
      await _loadPortfolio();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _loadPortfolio() async {
    final address = _address;
    if (address == null || address.isEmpty) {
      setState(() => _error = 'Connect a TRON wallet first.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final contracts = _contracts.text
          .split(RegExp(r'[,\\s]+'))
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toList();
      if (contracts.length > 8) throw Exception('Enter no more than 8 custom token contracts.');
      final result = await context.read<authprovider>().getTronPortfolio(
        walletAddress: address,
        customContracts: contracts,
      );
      if (!mounted) return;
      setState(() => _portfolio = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _assetCard(Map<String, dynamic> asset) {
    final isCustom = asset['assetType'] == 'CUSTOM_TRC20';
    return Card(
      color: const Color(0xFF25105E),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${asset['name'] ?? asset['symbol'] ?? 'Custom token'} • ${asset['symbol'] ?? '—'}',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Text('${asset['balance'] ?? 'Unavailable'} ${asset['symbol'] ?? ''}',
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
          Text('Asset type: ${isCustom ? 'Custom TRC-20' : 'Native TRX'} • Decimals: ${asset['decimals'] ?? '—'}',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          if (asset['contractAddress'] != null)
            SelectableText('Contract: ${asset['contractAddress']}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          if (asset['readStatus'] != null)
            Text('Read status: ${asset['readStatus']}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
          if (asset['warning'] != null)
            Padding(padding: const EdgeInsets.only(top: 8),
              child: Text(asset['warning'].toString(), style: const TextStyle(color: Colors.orangeAccent, fontSize: 12))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final assets = _portfolio?['assets'];
    return Scaffold(
      backgroundColor: const Color(0xFF110336),
      appBar: AppBar(title: const Text('TRON portfolio'), backgroundColor: const Color(0xFF1C055C), foregroundColor: Colors.white,
        actions: [IconButton(onPressed: _loading || _address == null ? null : _loadPortfolio, icon: const Icon(Icons.refresh), tooltip: 'Refresh')]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('READ-ONLY ON-CHAIN SNAPSHOT. Balances are fetched from TRON Mainnet. Custom token names do not prove issuer identity. No token price or USD portfolio value is invented.',
          style: TextStyle(color: Colors.orangeAccent)),
        const SizedBox(height: 14),
        FilledButton.icon(onPressed: _connecting || _loading ? null : _connect,
          icon: const Icon(Icons.account_balance_wallet_outlined),
          label: Text(_connecting ? 'Connecting…' : 'Connect TronLink / Trust Wallet')),
        if (_address != null) ...[
          const SizedBox(height: 10),
          Text('Connected: $_providerLabel', style: const TextStyle(color: Colors.lightGreenAccent)),
          SelectableText(_address!, style: const TextStyle(color: Colors.white)),
        ],
        const SizedBox(height: 18),
        const Text('Optional custom TRC-20 contract addresses (up to 8)', style: TextStyle(color: Colors.white)),
        const SizedBox(height: 6),
        TextField(controller: _contracts, minLines: 2, maxLines: 4,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'Paste contract addresses, separated by commas or lines',
            hintStyle: TextStyle(color: Colors.white54), filled: true, fillColor: Color(0xFF25105E), border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton(onPressed: _loading || _address == null ? null : _loadPortfolio,
          child: Text(_loading ? 'Reading chain…' : 'Load portfolio')),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 12),
          child: Text(_error!, style: const TextStyle(color: Colors.redAccent))),
        if (_portfolio != null) ...[
          const SizedBox(height: 16),
          Text('Snapshot: ${_portfolio!['snapshotAt'] ?? '—'}', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          ...(assets is List ? assets.whereType<Map>().map((item) => _assetCard(Map<String, dynamic>.from(item))) : <Widget>[]),
          const SizedBox(height: 8),
          const Text('USD valuation: not calculated — no verified market-price source is connected.',
            style: TextStyle(color: Colors.orangeAccent)),
        ],
      ]),
    );
  }
}

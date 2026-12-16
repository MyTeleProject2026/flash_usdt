import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';
import 'package:my_app/trust_wallet_read_bridge.dart';

class TronPortfolioScreen extends StatefulWidget {
  const TronPortfolioScreen({super.key});

  @override
  State<TronPortfolioScreen> createState() => _TronPortfolioScreenState();
}

class _TronPortfolioScreenState extends State<TronPortfolioScreen> {
  final _wallet = TrustWalletReadBridge();
  final _contracts = TextEditingController(
    text: 'THWAzkxfswcpU8UxKQWFvV5mCv1HWF3Ljd, TMXSE2ZbULdPk7bZ2aBjz9HLxCR2doYCEc',
  );
  String? _address;
  String? _connectionLabel;
  Map<String, dynamic>? _portfolio;
  String? _error;
  bool _connecting = false;
  bool _loading = false;

  @override
  void dispose() {
    _contracts.dispose();
    super.dispose();
  }

  Future<void> _connectTrustWallet() async {
    setState(() { _connecting = true; _error = null; });
    try {
      final result = await _wallet.connectMainnet();
      if (!mounted) return;
      setState(() {
        _address = result['address']?.toString();
        _connectionLabel = '${result['provider']} • ${result['network']}';
        _portfolio = null;
      });
      await _loadPortfolio();
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _loadPortfolio() async {
    final address = _address;
    if (address == null || address.isEmpty) {
      setState(() => _error = 'Connect Trust Wallet first.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final contracts = _contracts.text
          .split(RegExp(r'[,\s]+'))
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toList();
      if (contracts.length > 8) {
        throw Exception('Enter no more than 8 custom contract addresses.');
      }
      final result = await context.read<authprovider>().getTronPortfolio(
        walletAddress: address,
        customContracts: contracts,
      );
      if (!mounted) return;
      setState(() => _portfolio = result);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _assetCard(Map<String, dynamic> asset) {
    final isCustom = asset['assetType'] == 'CUSTOM_TRC20';
    final status = asset['readStatus']?.toString();
    final balance = asset['balance']?.toString() ?? 'Unavailable';
    return Card(
      color: const Color(0xFF25105E),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${asset['name'] ?? asset['symbol'] ?? 'Custom token'} • ${asset['symbol'] ?? '—'}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                if (isCustom)
                  const Chip(
                    label: Text('CUSTOM TOKEN'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('$balance ${asset['symbol'] ?? ''}',
                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('Decimals: ${asset['decimals'] ?? '—'}',
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            if (asset['contractAddress'] != null)
              SelectableText('Contract: ${asset['contractAddress']}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            if (status != null)
              Text('Read status: $status',
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            if (asset['warning'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(asset['warning'].toString(),
                    style: const TextStyle(color: Colors.orangeAccent, fontSize: 12)),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final assets = _portfolio?['assets'];
    return Scaffold(
      backgroundColor: const Color(0xFF110336),
      appBar: AppBar(
        title: const Text('TRON Mainnet portfolio'),
        backgroundColor: const Color(0xFF1C055C),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh portfolio',
            onPressed: _loading || _address == null ? null : _loadPortfolio,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF4A3100),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'READ-ONLY CUSTOM-TOKEN EXPERIMENT. This page reads TRON Mainnet TRX and the custom contracts you enter. Official Tether USDT is deliberately excluded. It does not send, approve, mint, burn, or change any wallet balance. Custom tokens are shown separately by contract address; no USD total is invented.',
              style: TextStyle(color: Colors.white),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _connecting || _loading ? null : _connectTrustWallet,
            icon: const Icon(Icons.account_balance_wallet_outlined),
            label: Text(_connecting ? 'Connecting Trust Wallet…' : 'Connect Trust Wallet'),
          ),
          if (_address != null) ...[
            const SizedBox(height: 12),
            Text(_connectionLabel ?? 'Trust Wallet connected',
                style: const TextStyle(color: Colors.lightGreenAccent)),
            SelectableText(_address!, style: const TextStyle(color: Colors.white)),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: _address!));
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Wallet address copied.')),
                    );
                  }
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy address'),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Text('Custom TRC-20 contracts (comma or line separated)',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(
            controller: _contracts,
            minLines: 2,
            maxLines: 4,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Paste a token contract address beginning with T…',
              hintStyle: TextStyle(color: Colors.white38),
              filled: true,
              fillColor: Color(0xFF25105E),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _loading || _address == null ? null : _loadPortfolio,
            icon: const Icon(Icons.manage_search),
            label: const Text('Read Mainnet portfolio'),
          ),
          if (_loading) const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          if (_portfolio != null) ...[
            const SizedBox(height: 18),
            const Text('On-chain assets',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (assets is List)
              ...assets.whereType<Map>().map((item) => _assetCard(Map<String, dynamic>.from(item))),
            const SizedBox(height: 12),
            Card(
              color: const Color(0xFF25105E),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Portfolio valuation',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    const Text('USD total: Not calculated',
                        style: TextStyle(color: Colors.white, fontSize: 20)),
                    Text(
                      _portfolio?['valuation']?['message']?.toString() ??
                          'No verified market-price source is configured.',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            Text('Snapshot: ${_portfolio?['snapshotAt'] ?? '—'}',
                style: const TextStyle(color: Colors.white54, fontSize: 11)),
          ],
          const SizedBox(height: 18),
          const Text(
            'For mobile, open the deployed app directly in Trust Wallet’s in-app browser. An external mobile browser does not receive Trust Wallet’s injected TRON provider.',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

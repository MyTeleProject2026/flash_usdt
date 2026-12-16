import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onNavigate});
  final ValueChanged<int> onNavigate;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loading = true;
  String? _error;
  int _simulationCount = 0;
  List<Map<String, dynamic>> _recent = [];

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  Future<void> _loadOverview() async {
    setState(() { _loading = true; _error = null; });
    try {
      final items = await context.read<authprovider>().getMySimulationCredits();
      if (!mounted) return;
      setState(() {
        _recent = items.take(3).toList();
        _simulationCount = items.length;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<authprovider>();
    return Scaffold(
      backgroundColor: const Color(0xFF110336),
      appBar: AppBar(
        title: const Text('FLASH USDT • Dashboard'),
        backgroundColor: const Color(0xFF1C055C),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Refresh dashboard',
            onPressed: _loading ? null : _loadOverview,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => auth.logout(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadOverview,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF315BCB), Color(0xFF183A83)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Welcome back', style: TextStyle(color: Colors.white70)),
                  SizedBox(height: 8),
                  Text('Your wallet workspace', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
                  SizedBox(height: 10),
                  Text('No app-created balance is represented as real USDT. Use on-chain verification to read genuine token balances.', style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text('Connected services', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            Card(
              color: const Color(0xFF25105E),
              child: ListTile(
                leading: Icon(_error == null && !_loading ? Icons.cloud_done : Icons.cloud_off,
                    color: _error == null && !_loading ? Colors.greenAccent : Colors.orangeAccent),
                title: const Text('FLASH API', style: TextStyle(color: Colors.white)),
                subtitle: Text(
                  _loading ? 'Checking authenticated simulation history…' :
                  _error == null ? 'Authenticated API request succeeded' : 'API request failed: $_error',
                  style: const TextStyle(color: Colors.white70),
                ),
                trailing: IconButton(onPressed: _loadOverview, icon: const Icon(Icons.refresh, color: Colors.white)),
              ),
            ),
            Card(
              color: const Color(0xFF25105E),
              child: ListTile(
                leading: const Icon(Icons.science_outlined, color: Colors.orangeAccent),
                title: const Text('Simulation records', style: TextStyle(color: Colors.white)),
                subtitle: const Text('Demo ledger only • not spendable • not on-chain', style: TextStyle(color: Colors.white70)),
                trailing: Text(_loading ? '…' : '$_simulationCount', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 18),
            const Text('Available actions', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _action(Icons.pie_chart_outline, 'TRON Mainnet portfolio', 'Connect Trust Wallet and read on-chain balances', 1),
            _action(Icons.account_balance_wallet_outlined, 'Verify token balance', 'Read genuine TRON token balances', 2),
            _action(Icons.send_outlined, 'Send tokens', 'Prepare and sign a genuine wallet transfer', 3),
            _action(Icons.science_outlined, 'Simulation credits', 'Create and verify clearly labelled demo records', 4),
            _action(Icons.swap_horiz, 'Swap / Mint & Burn', 'Not connected: no live swap or mint contract configured', null, enabled: false),
            _action(Icons.verified_user_outlined, 'Allowance', 'Not connected: approval transaction workflow is not implemented', null, enabled: false),
            const SizedBox(height: 18),
            const Text('Recent simulation records', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (_loading) const Center(child: Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator()))
            else if (_recent.isEmpty)
              const Card(color: Color(0xFF25105E), child: Padding(padding: EdgeInsets.all(16), child: Text('No simulation records yet.', style: TextStyle(color: Colors.white70))))
            else
              ..._recent.map((item) => Card(
                color: const Color(0xFF25105E),
                child: ListTile(
                  leading: const Icon(Icons.receipt_long, color: Colors.orangeAccent),
                  title: Text('${item['amount'] ?? '—'} FUSDT-SIM', style: const TextStyle(color: Colors.white)),
                  subtitle: Text('${item['address'] ?? 'Recipient unavailable'}\nSIMULATION ONLY • ${item['status'] ?? 'unknown'}', style: const TextStyle(color: Colors.white70)),
                  isThreeLine: true,
                ),
              )),
            const SizedBox(height: 12),
            const Text('Security reminder: never enter a recovery phrase or private key into this application. Review network, token contract, recipient and fees in your wallet before signing any real transfer.', style: TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _action(IconData icon, String title, String detail, int? index, {bool enabled = true}) {
    return Card(
      color: const Color(0xFF25105E),
      child: ListTile(
        enabled: enabled,
        leading: Icon(icon, color: enabled ? Colors.lightBlueAccent : Colors.white38),
        title: Text(title, style: TextStyle(color: enabled ? Colors.white : Colors.white54)),
        subtitle: Text(detail, style: const TextStyle(color: Colors.white70)),
        trailing: Icon(enabled ? Icons.chevron_right : Icons.lock_outline, color: Colors.white54),
        onTap: enabled && index != null ? () => widget.onNavigate(index) : null,
      ),
    );
  }
}

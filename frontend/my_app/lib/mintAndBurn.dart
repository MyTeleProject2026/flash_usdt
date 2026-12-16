import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';

class SwapScreen extends StatefulWidget {
  const SwapScreen({super.key});
  @override
  State<SwapScreen> createState() => _SwapScreenState();
}

class _SwapScreenState extends State<SwapScreen> {
  final _contract = TextEditingController();
  final _caller = TextEditingController();
  final _recipient = TextEditingController();
  final _amount = TextEditingController(text: '1');
  String _network = 'mainnet';
  Map<String, dynamic>? _inspection;
  Map<String, dynamic>? _simulation;
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _contract.dispose(); _caller.dispose(); _recipient.dispose(); _amount.dispose();
    super.dispose();
  }

  Future<void> _inspect() async {
    setState(() { _loading = true; _error = null; _inspection = null; _simulation = null; });
    try {
      final api = Provider.of<authprovider>(context, listen: false);
      final result = await api.inspectTronContract(contractAddress: _contract.text, network: _network);
      if (mounted) setState(() => _inspection = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _loading = false); }
  }

  Future<void> _simulate() async {
    setState(() { _loading = true; _error = null; _simulation = null; });
    try {
      final api = Provider.of<authprovider>(context, listen: false);
      final result = await api.simulateTronMint(contractAddress: _contract.text, caller: _caller.text, recipient: _recipient.text, amount: _amount.text, network: _network);
      if (mounted) setState(() => _simulation = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally { if (mounted) setState(() => _loading = false); }
  }

  InputDecoration _decoration(String label, String hint) => InputDecoration(
    labelText: label, hintText: hint,
    labelStyle: const TextStyle(color: Colors.white70), hintStyle: const TextStyle(color: Colors.white38),
    filled: true, fillColor: const Color(0xFF25105E), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  Widget _field(TextEditingController c, String label, String hint) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(controller: c, style: const TextStyle(color: Colors.white), decoration: _decoration(label, hint)),
  );

  Widget _info(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SelectableText('$label: $value', style: const TextStyle(color: Colors.white70)),
  );

  Widget _panel(String title, List<Widget> children) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: const Color(0xFF25105E), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white24)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12), ...children,
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final mint = _inspection?['mintFunction'];
    final token = _inspection?['token'] as Map<String, dynamic>?;
    return Scaffold(
      backgroundColor: const Color(0xFF110336),
      appBar: AppBar(title: const Text('Mint & Burn • Contract Inspector'), backgroundColor: const Color(0xFF1C055C), foregroundColor: Colors.white),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: const Color(0xFF4A1717), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.orangeAccent)),
          child: const Text('SAFETY MODE — READ ONLY. The repository source has an unrestricted public mint() function. This page reads deployed contract metadata and simulates mint execution only. It never signs, broadcasts, or changes token balances.', style: TextStyle(color: Colors.white, height: 1.45)),
        ),
        const SizedBox(height: 20),
        DropdownButtonFormField<String>(
          value: _network, dropdownColor: const Color(0xFF25105E), style: const TextStyle(color: Colors.white),
          decoration: _decoration('Network', 'Select network'),
          items: const [DropdownMenuItem(value: 'mainnet', child: Text('TRON Mainnet')), DropdownMenuItem(value: 'testnet', child: Text('TRON Nile Testnet'))],
          onChanged: _loading ? null : (v) { if (v != null) setState(() { _network = v; _inspection = null; _simulation = null; }); },
        ),
        const SizedBox(height: 14),
        _field(_contract, 'Deployed contract address', 'Enter the deployed FlashUSDT address'),
        FilledButton(onPressed: _loading ? null : _inspect, child: Text(_loading ? 'Inspecting…' : 'Inspect deployed contract')),
        if (_inspection != null) ...[
          const SizedBox(height: 20),
          _panel('ON-CHAIN CONTRACT INSPECTION', [
            _info('Network', '${_inspection!['network']}'),
            _info('Contract', '${_inspection!['contractAddress']}'),
            _info('Contract name', '${_inspection!['contractName'] ?? 'Not provided'}'),
            _info('Deployer', '${_inspection!['originAddress'] ?? 'Not provided'}'),
            _info('Code hash', '${_inspection!['codeHash'] ?? 'Not provided'}'),
            _info('Token name', '${token?['name'] ?? 'Not exposed'}'),
            _info('Symbol', '${token?['symbol'] ?? 'Not exposed'}'),
            _info('Decimals', '${token?['decimals'] ?? 'Not exposed'}'),
            _info('Total supply (raw)', '${token?['totalSupplyRaw'] ?? 'Not exposed'}'),
            _info('mint(address,uint256)', mint == null ? 'NOT FOUND' : 'FOUND'),
            _info('Mint ABI mutability', '${mint?['stateMutability'] ?? 'Unknown'}'),
            const Text('Source comparison: repository Solidity declares mint(address,uint256) public without an owner/role modifier. The deployed ABI confirms the exposed signature, but ABI metadata alone cannot establish source equivalence or access-control checks. The caller simulation tests deployed behavior at the current chain state.', style: TextStyle(color: Colors.orangeAccent, height: 1.4)),
          ]),
          const SizedBox(height: 20),
          const Text('Non-broadcast mint simulation', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _field(_caller, 'Caller address', 'Test this address as msg.sender'),
          _field(_recipient, 'Recipient address', 'Address passed to mint()'),
          _field(_amount, 'Amount', 'Example: 1 or 12.5'),
          FilledButton.tonal(onPressed: _loading || mint == null ? null : _simulate, child: Text(_loading ? 'Simulating…' : 'Simulate mint (no broadcast)')),
        ],
        if (_simulation != null) ...[
          const SizedBox(height: 18),
          _panel('SIMULATION RESULT', [
            _info('Status', '${_simulation!['simulationStatus']}'),
            _info('Caller', '${_simulation!['caller']}'),
            _info('Recipient', '${_simulation!['recipient']}'),
            _info('Amount', '${_simulation!['amount']}'),
            _info('Estimated Energy', '${_simulation!['energyUsed'] ?? 'Not reported'}'),
            _info('Contract result', '${_simulation!['contractRet'] ?? 'Not reported'}'),
            _info('State changes committed', '${_simulation!['stateChangesCommitted']}'),
            _info('Broadcast', '${_simulation!['broadcast']}'),
            Text('${_simulation!['explanation'] ?? ''}', style: const TextStyle(color: Colors.greenAccent, height: 1.4)),
          ]),
        ],
        if (_error != null) ...[const SizedBox(height: 16), Text(_error!, style: const TextStyle(color: Colors.redAccent))],
        const SizedBox(height: 24),
        const Text('A successful simulation is not a mint. It runs in a temporary TVM context only. No transaction is submitted, no wallet signature is requested, and no on-chain state is changed.', style: TextStyle(color: Colors.white54, height: 1.4)),
      ]),
    );
  }
}

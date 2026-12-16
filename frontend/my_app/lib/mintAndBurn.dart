import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:my_app/provider/authprovider.dart';

const String _officialTronUsdt = 'TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t';

class SwapScreen extends StatefulWidget {
  const SwapScreen({super.key});

  @override
  State<SwapScreen> createState() => _SwapScreenState();
}

class _SwapScreenState extends State<SwapScreen> {
  final _contract = TextEditingController(text: _officialTronUsdt);
  final _caller = TextEditingController();
  final _recipient = TextEditingController();
  final _amount = TextEditingController(text: '1');
  Map<String, dynamic>? _inspection;
  Map<String, dynamic>? _simulation;
  String? _error;
  bool _loading = false;
  bool _officialUsdtSelected = true;

  @override
  void dispose() {
    _contract.dispose();
    _caller.dispose();
    _recipient.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _selectOfficialUsdt() {
    setState(() {
      _officialUsdtSelected = true;
      _contract.text = _officialTronUsdt;
      _inspection = null;
      _simulation = null;
      _error = null;
    });
  }

  void _selectCustomContract() {
    setState(() {
      _officialUsdtSelected = false;
      _contract.clear();
      _inspection = null;
      _simulation = null;
      _error = null;
    });
  }

  Future<void> _inspect() async {
    final address = _contract.text.trim();
    if (address.isEmpty) {
      setState(() => _error = 'Enter a deployed TRON contract address.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _inspection = null;
      _simulation = null;
    });
    try {
      final api = Provider.of<authprovider>(context, listen: false);
      final result = await api.inspectTronContract(
        contractAddress: address,
        network: 'mainnet',
      );
      if (mounted) setState(() => _inspection = result);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _simulate() async {
    if (_inspection?['mintFunction'] == null) return;
    setState(() {
      _loading = true;
      _error = null;
      _simulation = null;
    });
    try {
      final api = Provider.of<authprovider>(context, listen: false);
      final result = await api.simulateTronMint(
        contractAddress: _contract.text.trim(),
        caller: _caller.text.trim(),
        recipient: _recipient.text.trim(),
        amount: _amount.text.trim(),
        network: 'mainnet',
      );
      if (mounted) setState(() => _simulation = result);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  InputDecoration _decoration(String label, String hint) => InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: const Color(0xFF25105E),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

  Widget _field(TextEditingController controller, String label, String hint) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: _decoration(label, hint),
        ),
      );

  Widget _info(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: SelectableText(
          '$label: $value',
          style: const TextStyle(color: Colors.white70),
        ),
      );

  Widget _panel(String title, List<Widget> children) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF25105E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final mint = _inspection?['mintFunction'];
    final token = _inspection?['token'] as Map<String, dynamic>?;
    final functions = _inspection?['functions'] as List<dynamic>? ?? const [];
    final sensitiveFunctions = functions.where((item) {
      if (item is! Map) return false;
      final name = (item['name'] ?? '').toString().toLowerCase();
      return name.contains('mint') ||
          name.contains('issue') ||
          name.contains('burn') ||
          name.contains('owner') ||
          name.contains('admin') ||
          name.contains('minter') ||
          name.contains('role') ||
          name.contains('pause') ||
          name.contains('blacklist');
    }).toList();
    return Scaffold(
      backgroundColor: const Color(0xFF110336),
      appBar: AppBar(
        title: const Text('TRON Mainnet Contract Lab'),
        backgroundColor: const Color(0xFF1C055C),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF4A1717),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.orangeAccent),
            ),
            child: const Text(
              'READ-ONLY / NON-BROADCAST MODE. This lab inspects deployed Mainnet metadata and can run a constant-call mint simulation. It never signs, broadcasts, submits a state-changing transaction, or changes balances.',
              style: TextStyle(color: Colors.white, height: 1.45),
            ),
          ),
          const SizedBox(height: 18),
          const Text('Choose inspection target',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ChoiceChip(
                label: const Text('Official TRON USDT'),
                selected: _officialUsdtSelected,
                onSelected: _loading ? null : (_) => _selectOfficialUsdt(),
              ),
              ChoiceChip(
                label: const Text('My / permitted custom token'),
                selected: !_officialUsdtSelected,
                onSelected: _loading ? null : (_) => _selectCustomContract(),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _field(
            _contract,
            'TRON Mainnet contract address',
            'Paste the deployed contract address',
          ),
          FilledButton(
            onPressed: _loading ? null : _inspect,
            child: Text(_loading ? 'Inspecting…' : 'Inspect on TRON Mainnet'),
          ),
          if (_inspection != null) ...[
            const SizedBox(height: 20),
            _panel('ON-CHAIN CONTRACT INSPECTION', [
              _info('Network', '${_inspection!['network']}'),
              _info('Target',
                  _officialUsdtSelected ? 'Official TRON USDT' : 'Custom token'),
              _info('Contract', '${_inspection!['contractAddress']}'),
              _info('Deployer', '${_inspection!['originAddress'] ?? 'Not returned'}'),
              _info('Code hash', '${_inspection!['codeHash'] ?? 'Not returned'}'),
              _info('Code hash source', '${_inspection!['codeHashSource'] ?? 'Unknown'}'),
              _info('Token name', '${token?['name'] ?? 'Not exposed'}'),
              _info('Symbol', '${token?['symbol'] ?? 'Not exposed'}'),
              _info('Decimals', '${token?['decimals'] ?? 'Not exposed'}'),
              _info('Total supply (raw)', '${token?['totalSupplyRaw'] ?? 'Not exposed'}'),
              _info('ABI function count', '${functions.length}'),
              _info('mint(address,uint256)',
                  mint == null ? 'NOT FOUND' : 'FOUND'),
              _info('Mint mutability', '${mint?['stateMutability'] ?? 'Unknown'}'),
              _info('Runtime bytecode available',
                  (_inspection!['runtimeBytecode'] ?? '').toString().isNotEmpty ? 'Yes' : 'Not returned'),
              _info('Repository source match', 'NOT VERIFIED — compiler metadata/build inputs required'),
              const SizedBox(height: 8),
              const Text('Supply / administration ABI surface',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              if (sensitiveFunctions.isEmpty)
                const Text('No matching mint, issue, burn, owner, admin, minter, role, pause or blacklist methods were found in the ABI.',
                    style: TextStyle(color: Colors.white70))
              else
                ...sensitiveFunctions.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: SelectableText(
                        '${item['signature']} — ${item['stateMutability'] ?? 'mutability unknown'}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    )),
              const Text(

                'Important: an ABI entry only shows that a function is exposed. It does not prove who is authorized to call it or that repository Solidity matches deployed bytecode. A successful constant-call simulation is not a transaction.',
                style: TextStyle(color: Colors.orangeAccent, height: 1.4),
              ),
            ]),
            if (mint != null) ...[
              const SizedBox(height: 20),
              const Text(
                'Mint caller simulation — no broadcast',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              _field(_caller, 'Caller address (simulated msg.sender)',
                  'Your public TRON address'),
              _field(_recipient, 'Recipient address', 'Simulation argument only'),
              _field(_amount, 'Amount', 'Example: 1 or 12.5'),
              FilledButton.tonal(
                onPressed: _loading ? null : _simulate,
                child: Text(_loading
                    ? 'Simulating…'
                    : 'Run Mainnet caller simulation'),
              ),
            ],
          ],
          if (_simulation != null) ...[
            const SizedBox(height: 18),
            _panel('SIMULATION RESULT', [
              _info('Status', '${_simulation!['simulationStatus']}'),
              _info('Caller', '${_simulation!['caller']}'),
              _info('Recipient', '${_simulation!['recipient']}'),
              _info('Amount', '${_simulation!['amount']}'),
              _info('Estimated energy', '${_simulation!['energyUsed'] ?? 'Not reported'}'),
              _info('Contract result', '${_simulation!['contractRet'] ?? 'Not reported'}'),
              _info('State changes committed',
                  '${_simulation!['stateChangesCommitted']}'),
              _info('Broadcast', '${_simulation!['broadcast']}'),
              Text(
                '${_simulation!['explanation'] ?? ''}',
                style: const TextStyle(color: Colors.greenAccent, height: 1.4),
              ),
            ]),
          ],
          if (_error != null) ...[
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
          ],
          const SizedBox(height: 24),
          const Text(
            'Official USDT inspection is read-only. Custom-token testing is limited to contracts you own or are authorized to test. No private key is requested or stored by this screen.',
            style: TextStyle(color: Colors.white54, height: 1.4),
          ),
        ],
      ),
    );
  }
}

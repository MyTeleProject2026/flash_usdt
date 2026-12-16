import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Browser bridge for injected TRON wallets. Private keys remain in the wallet.
class TronWalletBridge {
  JSAny? _global(String name) => globalContext.getProperty<JSAny?>(name.toJS);
  JSObject? _object(JSAny? value) => value != null && value.isA<JSObject>() ? value as JSObject : null;
  JSAny? _property(JSAny? target, String name) => _object(target)?.getProperty<JSAny?>(name.toJS);
  JSAny? _call(JSAny? target, String method, List<JSAny?> args) {
    final object = _object(target);
    if (object == null) throw Exception('The wallet returned an invalid provider.');
    return object.callMethodVarArgs<JSAny?>(method.toJS, args);
  }
  Future<JSAny?> _awaitPromise(JSAny? value) {
    if (value == null || !value.isA<JSPromise<JSAny?>>()) throw Exception('The wallet returned an invalid asynchronous response.');
    return (value as JSPromise<JSAny?>).toDart;
  }
  String? _string(JSAny? value) => value?.dartify()?.toString();
  bool _isFalse(JSAny? value) => value != null && value.isA<JSBoolean>() && !(value as JSBoolean).toDart;

  JSAny? _provider() {
    final trust = _global('trustwallet');
    return _global('tronLink') ?? _property(trust, 'tron') ?? _property(trust, 'tronLink');
  }
  String _providerName() {
    final trust = _global('trustwallet');
    return _property(trust, 'tron') != null || _property(trust, 'tronLink') != null ? 'Trust Wallet' : 'TronLink';
  }
  JSAny? _tronWeb(JSAny? provider) => _global('tronWeb') ?? _global('tron') ?? _property(provider, 'tronWeb');
  String _host(JSAny? tronWeb) => (_string(_property(_property(tronWeb, 'fullNode'), 'host')) ?? '').toLowerCase();
  void _assertNetwork(String network, String host) {
    final nile = host.contains('nile');
    final shasta = host.contains('shasta');
    if (network == 'testnet' && !nile) throw Exception('Wallet is not connected to Nile Testnet.');
    if (network == 'mainnet' && (nile || shasta)) throw Exception('Wallet is on a test network; switch to TRON Mainnet.');
    if (network != 'mainnet' && network != 'testnet') throw Exception('Unsupported TRON network.');
  }

  Future<Map<String, dynamic>> connect({required String network}) async {
    final provider = _provider();
    if (provider == null || _isFalse(provider)) throw Exception('No injected TRON wallet detected. Open this app in TronLink or Trust Wallet browser.');
    await _awaitPromise(_call(provider, 'request', [<String, Object?>{'method': 'tron_requestAccounts'}.jsify()!]));
    final tronWeb = _tronWeb(provider);
    if (tronWeb == null || _isFalse(tronWeb)) throw Exception('Wallet did not provide an authorized TRON connection.');
    final address = _string(_property(_property(tronWeb, 'defaultAddress'), 'base58'));
    if (address == null || address.isEmpty) throw Exception('Wallet returned no active account. Unlock and reconnect.');
    final host = _host(tronWeb);
    _assertNetwork(network, host);
    return {'address': address, 'network': network, 'node': host, 'provider': _providerName()};
  }

  Future<Map<String, dynamic>> signAndBroadcast({required Map<String, dynamic> transaction,
    required String expectedSender, required String network}) async {
    final provider = _provider();
    if (provider == null || _isFalse(provider)) throw Exception('No compatible injected TRON wallet is available. Reconnect.');
    final tronWeb = _tronWeb(provider);
    if (tronWeb == null || _isFalse(tronWeb)) throw Exception('Wallet is not authorized. Reconnect.');
    final activeAddress = _string(_property(_property(tronWeb, 'defaultAddress'), 'base58'));
    if (activeAddress == null || activeAddress != expectedSender) throw Exception('Active wallet does not match transaction owner.');
    _assertNetwork(network, _host(tronWeb));
    final trx = _property(tronWeb, 'trx');
    final signed = await _awaitPromise(_call(trx, 'sign', [transaction.jsify()!]));
    final response = await _awaitPromise(_call(trx, 'sendRawTransaction', [signed!]));
    final raw = response?.dartify();
    if (raw is! Map) throw Exception('Unrecognized transaction broadcast response.');
    final receipt = Map<String, dynamic>.from(raw);
    if (receipt['result'] != true) throw Exception('Wallet broadcast rejected: ${receipt['message'] ?? receipt['code'] ?? 'unknown error'}');
    final txId = receipt['txid'] ?? (receipt['transaction'] is Map ? receipt['transaction']['txID'] : null) ?? _string(_property(signed, 'txID'));
    var confirmed = false;
    var execution = 'PENDING';
    Map<String, dynamic>? info;
    if (txId != null) {
      for (var i = 0; i < 12; i++) {
        await Future.delayed(const Duration(seconds: 5));
        try {
          final value = await _awaitPromise(_call(trx, 'getTransactionInfo', [txId.toString().toJS]));
          final decoded = value?.dartify();
          if (decoded is Map && decoded.isNotEmpty) {
            info = Map<String, dynamic>.from(decoded);
            final receiptInfo = decoded['receipt'];
            final result = receiptInfo is Map ? receiptInfo['result']?.toString() : null;
            if (result == 'SUCCESS') { confirmed = true; execution = 'SUCCESS'; break; }
            if (result == 'FAILED' || result == 'REVERT' || decoded['result'] == 'FAILED') {
              confirmed = true; execution = result ?? decoded['result'].toString(); break;
            }
          }
        } catch (_) { /* wait for node indexing; never rebroadcast */ }
      }
    }
    return {'broadcastAccepted': true, 'txId': txId?.toString(), 'network': network,
      'sender': activeAddress, 'receipt': receipt, 'transactionInfo': info,
      'confirmedOnChain': confirmed, 'executionResult': execution,
      'note': confirmed ? (execution == 'SUCCESS' ? 'Transaction confirmed successfully.' : 'Transaction confirmed but execution failed.')
        : 'Broadcast accepted; confirmation pending. Verify in a trusted TRON explorer.'};
  }
}
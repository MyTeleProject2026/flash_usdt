import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Browser bridge for injected TRON wallets (TronLink and compatible
/// Trust Wallet browser providers). It never handles private keys.
class TronWalletBridge {
  JSAny? _global(String name) => globalContext.getProperty<JSAny?>(name.toJS);

  JSAny? _provider() {
    final trustWallet = _global('trustwallet');
    return _global('tronLink') ??
        _property(trustWallet, 'tron') ??
        _property(trustWallet, 'tronLink');
  }

  String _providerName() {
    final trustWallet = _global('trustwallet');
    if (_property(trustWallet, 'tron') != null ||
        _property(trustWallet, 'tronLink') != null) {
      return 'Trust Wallet';
    }
    return 'TronLink';
  }

  JSObject? _object(JSAny? value) =>
      value != null && value.isA<JSObject>() ? value as JSObject : null;

  JSAny? _property(JSAny? target, String name) =>
      _object(target)?.getProperty<JSAny?>(name.toJS);

  JSAny? _call(JSAny? target, String method, List<JSAny?> args) {
    final object = _object(target);
    if (object == null) {
      throw Exception('The connected wallet returned an invalid provider object.');
    }
    return object.callMethodVarArgs<JSAny?>(method.toJS, args);
  }

  Future<JSAny?> _awaitPromise(JSAny? value) {
    if (value == null || !value.isA<JSPromise<JSAny?>>()) {
      throw Exception('The wallet provider returned an invalid asynchronous response.');
    }
    return (value as JSPromise<JSAny?>).toDart;
  }

  String? _string(JSAny? value) => value?.dartify()?.toString();

  bool _isFalse(JSAny? value) =>
      value != null && value.isA<JSBoolean>() && !(value as JSBoolean).toDart;

  JSAny? _tronWeb(JSAny? provider) =>
      _global('tronWeb') ?? _global('tron') ?? _property(provider, 'tronWeb');

  String _networkHost(JSAny? tronWeb) {
    final fullNode = _property(tronWeb, 'fullNode');
    return (_string(_property(fullNode, 'host')) ?? '').toLowerCase();
  }

  void _assertNetwork(String network, String host) {
    final isNile = host.contains('nile');
    final isShasta = host.contains('shasta');
    if (network == 'testnet' && !isNile) {
      throw Exception('The connected wallet is not on Nile Testnet. Switch networks and reconnect.');
    }
    if (network == 'mainnet' && (isNile || isShasta)) {
      throw Exception('The connected wallet is on a test network. Switch to TRON Mainnet and reconnect.');
    }
    if (network != 'mainnet' && network != 'testnet') {
      throw Exception('Unsupported TRON network: $network');
    }
  }

  Future<Map<String, dynamic>> connect({required String network}) async {
    final provider = _provider();
    if (provider == null || _isFalse(provider)) {
      throw Exception('No compatible injected TRON wallet was detected. Open this app in TronLink or Trust Wallet browser.');
    }

    await _awaitPromise(_call(provider, 'request', [
      <String, Object?>{'method': 'tron_requestAccounts'}.jsify()!,
    ]));

    final tronWeb = _tronWeb(provider);
    if (tronWeb == null || _isFalse(tronWeb)) {
      throw Exception('The wallet did not provide an authorized TRON connection.');
    }

    final defaultAddress = _property(tronWeb, 'defaultAddress');
    final address = _string(_property(defaultAddress, 'base58'));
    if (address == null || address.isEmpty) {
      throw Exception('The wallet returned no active account. Unlock it and reconnect.');
    }

    final host = _networkHost(tronWeb);
    _assertNetwork(network, host);
    return {'address': address, 'network': network, 'node': host, 'provider': _providerName()};
  }

  Future<Map<String, dynamic>> signAndBroadcast({
    required Map<String, dynamic> transaction,
    required String expectedSender,
    required String network,
  }) async {
    final provider = _global('tronLink');
    if (provider == null || _isFalse(provider)) {
      throw Exception('No compatible injected TRON wallet is available. Reconnect your wallet.');
    }
    final tronWeb = _tronWeb(provider);
    if (tronWeb == null || _isFalse(tronWeb)) {
      throw Exception('The wallet is not authorized. Reconnect your wallet.');
    }

    final defaultAddress = _property(tronWeb, 'defaultAddress');
    final activeAddress = _string(_property(defaultAddress, 'base58'));
    if (activeAddress == null || activeAddress != expectedSender) {
      throw Exception('The active wallet account does not match the transaction sender. Reconnect the correct account.');
    }

    final host = _networkHost(tronWeb);
    _assertNetwork(network, host);

    final trx = _property(tronWeb, 'trx');
    final signed = await _awaitPromise(_call(trx, 'sign', [
      transaction.jsify()!,
    ]));
    final receiptValue = await _awaitPromise(_call(trx, 'sendRawTransaction', [signed!]));
    final receipt = receiptValue?.dartify();
    if (receipt is! Map) {
      throw Exception('The network returned an unrecognized broadcast response.');
    }
    final normalized = Map<String, dynamic>.from(receipt);
    if (normalized['result'] != true) {
      throw Exception('The network rejected the broadcast: ${normalized['message'] ?? normalized['code'] ?? 'unknown error'}');
    }

    final txId = normalized['txid'] ??
        (normalized['transaction'] is Map ? normalized['transaction']['txID'] : null) ??
        _string(_property(signed, 'txID'));

    var confirmedOnChain = false;
    var executionResult = 'PENDING';
    Map<String, dynamic>? transactionInfo;
    if (txId != null && txId.toString().isNotEmpty) {
      for (var attempt = 0; attempt < 12; attempt++) {
        await Future.delayed(const Duration(seconds: 5));
        try {
          final infoValue = await _awaitPromise(_call(trx, 'getTransactionInfo', [
            txId.toString().toJS,
          ]));
          final info = infoValue?.dartify();
          if (info is Map && info.isNotEmpty) {
            transactionInfo = Map<String, dynamic>.from(info);
            final receiptInfo = info['receipt'];
            final resultCode = receiptInfo is Map ? receiptInfo['result']?.toString() : null;
            if (resultCode == 'SUCCESS') {
              confirmedOnChain = true;
              executionResult = 'SUCCESS';
              break;
            }
            if (resultCode == 'FAILED' || resultCode == 'REVERT' || info['result'] == 'FAILED') {
              confirmedOnChain = true;
              executionResult = resultCode ?? info['result'].toString();
              break;
            }
          }
        } catch (_) {
          // The node may not have indexed the transaction yet. Never rebroadcast.
        }
      }
    }

    return {
      'broadcastAccepted': true,
      'txId': txId?.toString(),
      'network': network,
      'sender': activeAddress,
      'receipt': normalized,
      'transactionInfo': transactionInfo,
      'confirmedOnChain': confirmedOnChain,
      'executionResult': executionResult,
      'note': confirmedOnChain
          ? (executionResult == 'SUCCESS'
              ? 'Transaction confirmed on-chain successfully.'
              : 'Transaction was confirmed on-chain but execution failed.')
          : 'Broadcast was accepted, but confirmation is still pending. Verify the transaction on a trusted TRON explorer.',
    };
  }
}

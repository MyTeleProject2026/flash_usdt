import 'dart:js_util' as js;

class TronWalletBridge {
  Future<Map<String, dynamic>> connect({required String network}) async {
    final provider = js.getProperty(js.globalThis, 'tron') ?? js.getProperty(js.globalThis, 'tronLink');
    if (provider == null) {
      throw Exception('TronLink was not detected. Install or unlock the TronLink browser extension.');
    }

    await js.promiseToFuture(js.callMethod(provider, 'request', [
      js.jsify({'method': 'eth_requestAccounts'})
    ]));

    final tronWeb = js.getProperty(provider, 'tronWeb') ?? js.getProperty(js.globalThis, 'tronWeb');
    if (tronWeb == null || tronWeb == false) {
      throw Exception('TronLink did not provide an authorized TRON connection.');
    }

    final defaultAddress = js.getProperty(tronWeb, 'defaultAddress');
    final address = js.getProperty(defaultAddress, 'base58')?.toString();
    if (address == null || address.isEmpty) {
      throw Exception('TronLink returned no active wallet address.');
    }

    final fullNode = js.getProperty(tronWeb, 'fullNode');
    final host = js.getProperty(fullNode, 'host')?.toString().toLowerCase() ?? '';
    final isNile = host.contains('nile');
    if (network == 'testnet' && !isNile) {
      throw Exception('Your TronLink wallet is not connected to Nile Testnet. Switch networks in TronLink and reconnect.');
    }
    if (network == 'mainnet' && (isNile || host.contains('shasta'))) {
      throw Exception('Your TronLink wallet is on a test network. Switch to TRON Mainnet and reconnect.');
    }

    return {'address': address, 'network': network, 'node': host};
  }

  Future<Map<String, dynamic>> signAndBroadcast({
    required Map<String, dynamic> transaction,
    required String expectedSender,
    required String network,
  }) async {
    final provider = js.getProperty(js.globalThis, 'tron') ?? js.getProperty(js.globalThis, 'tronLink');
    if (provider == null) {
      throw Exception('TronLink is not available. Reconnect your wallet.');
    }
    final tronWeb = js.getProperty(js.globalThis, 'tronWeb') ?? js.getProperty(provider, 'tronWeb');
    if (tronWeb == null || tronWeb == false) {
      throw Exception('TronLink is not authorized. Reconnect your wallet.');
    }

    final defaultAddress = js.getProperty(tronWeb, 'defaultAddress');
    final activeAddress = js.getProperty(defaultAddress, 'base58')?.toString();
    if (activeAddress == null || activeAddress != expectedSender) {
      throw Exception('The active TronLink account does not match the transaction sender. Reconnect the correct wallet.');
    }

    final fullNode = js.getProperty(tronWeb, 'fullNode');
    final host = js.getProperty(fullNode, 'host')?.toString().toLowerCase() ?? '';
    final isNile = host.contains('nile');
    if ((network == 'testnet' && !isNile) ||
        (network == 'mainnet' && (isNile || host.contains('shasta')))) {
      throw Exception('The connected TronLink network does not match the prepared transaction network.');
    }

    final trx = js.getProperty(tronWeb, 'trx');
    final signed = await js.promiseToFuture(js.callMethod(trx, 'sign', [
      js.jsify(transaction)
    ]));
    final receipt = await js.promiseToFuture(js.callMethod(trx, 'sendRawTransaction', [signed]));
    final result = js.dartify(receipt);
    if (result is! Map) {
      throw Exception('The network returned an unrecognized broadcast response.');
    }
    final normalized = Map<String, dynamic>.from(result);
    if (normalized['result'] != true) {
      throw Exception('The network rejected the broadcast: ${normalized['message'] ?? normalized['code'] ?? 'unknown error'}');
    }
    final txId = normalized['txid'] ??
        (normalized['transaction'] is Map ? normalized['transaction']['txID'] : null) ??
        js.getProperty(signed, 'txID')?.toString();
    return {
      'broadcastAccepted': true,
      'txId': txId?.toString(),
      'network': network,
      'sender': activeAddress,
      'receipt': normalized,
      'confirmedOnChain': false,
      'note': 'Broadcast accepted by the node. Wait for on-chain confirmation and verify the transaction before treating the transfer as complete.'
    };
  }
}

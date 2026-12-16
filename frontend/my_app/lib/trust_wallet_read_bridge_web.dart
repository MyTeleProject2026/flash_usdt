import 'dart:js_util' as js;

// Read-only Trust Wallet connector. It requests account access but never signs
// or broadcasts transactions and never asks for a recovery phrase/private key.
class TrustWalletReadBridge {
  Future<Map<String, dynamic>> connectMainnet() async {
    final trustWallet = js.getProperty(js.globalThis, 'trustwallet');
    if (trustWallet == null) {
      throw Exception(
        'Trust Wallet was not detected. Open this page in Trust Wallet’s in-app browser or use its browser extension.',
      );
    }

    final appProvider = js.getProperty(trustWallet, 'tron');
    final extensionProvider = js.getProperty(trustWallet, 'tronLink');
    final provider = appProvider ?? extensionProvider;
    if (provider == null) {
      throw Exception(
        'Trust Wallet TRON provider was not found. Open the app in Trust Wallet’s in-app browser.',
      );
    }

    final request = js.getProperty(provider, 'request');
    if (request == null) {
      throw Exception('Trust Wallet did not expose the TRON account request method.');
    }

    dynamic accountResult;
    try {
      // TRON wallet providers (including Trust Wallet) expose this method.
      accountResult = await js.promiseToFuture(
        js.callMethod(provider, 'request', [
          js.jsify({'method': 'tron_requestAccounts'})
        ]),
      );
    } catch (_) {
      // Compatibility fallback for providers exposing the EIP-1193 method.
      accountResult = await js.promiseToFuture(
        js.callMethod(provider, 'request', [
          js.jsify({'method': 'eth_requestAccounts'})
        ]),
      );
    }
    final requestResult = js.dartify(accountResult);
    if (requestResult is Map && requestResult['code'] != null &&
        requestResult['code'].toString() != '200') {
      throw Exception(requestResult['message']?.toString() ??
          'Trust Wallet did not approve account access.');
    }

    final tronWeb = js.getProperty(provider, 'tronWeb') ??
        js.getProperty(js.getProperty(provider, 'tronLink'), 'tronWeb');
    if (tronWeb == null || tronWeb == false) {
      throw Exception('Trust Wallet did not expose an authorized TRON read provider.');
    }

    final fullNode = js.getProperty(tronWeb, 'fullNode');
    final host = js.getProperty(fullNode, 'host')?.toString().toLowerCase() ?? '';
    if (host.contains('nile') || host.contains('shasta')) {
      throw Exception('Trust Wallet is on a test network. Switch to TRON Mainnet and reconnect.');
    }
    if (!host.contains('api.trongrid.io') && !host.contains('trongrid.io')) {
      throw Exception('Could not verify that Trust Wallet is connected to TRON Mainnet. Current node: ${host.isEmpty ? 'unknown' : host}');
    }

    final defaultAddress = js.getProperty(tronWeb, 'defaultAddress');
    var address = js.getProperty(defaultAddress, 'base58')?.toString();
    if (address == null || address.isEmpty) {
      final accounts = js.dartify(accountResult);
      if (accounts is List && accounts.isNotEmpty) {
        address = accounts.first.toString();
      } else if (accounts is Map && accounts['address'] != null) {
        address = accounts['address'].toString();
      }
    }
    if (address == null || address.isEmpty) {
      throw Exception('Trust Wallet did not return an active TRON account.');
    }

    return {
      'provider': 'Trust Wallet',
      'address': address,
      'network': 'TRON_MAINNET',
      'node': host,
      'readOnly': true,
    };
  }
}

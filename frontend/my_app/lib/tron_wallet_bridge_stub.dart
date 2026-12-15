class TronWalletBridge {
  Future<Map<String, dynamic>> connect({required String network}) async {
    throw UnsupportedError('TronLink wallet signing is available in the Flutter web app only.');
  }

  Future<Map<String, dynamic>> signAndBroadcast({
    required Map<String, dynamic> transaction,
    required String expectedSender,
    required String network,
  }) async {
    throw UnsupportedError('TronLink wallet signing is available in the Flutter web app only.');
  }
}

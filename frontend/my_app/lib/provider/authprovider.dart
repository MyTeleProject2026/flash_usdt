import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class authprovider with ChangeNotifier {
  static const String _apiBase = 'https://flash-usdt-i41s.onrender.com/api';
  String? _token;
  String? _userId;
  String? _address;
  bool _isLoading = false;
  String _email = '';
  String _password = '';

  bool get isLoading => _isLoading;
  String? get token => _token;
  String? get userId => _userId;
  String? get address => _address;

  Future<void> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString('token');
      if (savedToken == null || savedToken.isEmpty) return;
      final response = await http.get(
        Uri.parse('$_apiBase/auth/me'),
        headers: {'Authorization': 'Bearer $savedToken', 'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        await prefs.remove('token');
        await prefs.remove('userId');
        await prefs.remove('walletAddress');
        return;
      }
      final body = _decodeResponse(response.body);
      final user = body['user'];
      if (user is! Map) throw Exception('Invalid session response.');
      _token = savedToken;
      _userId = user['userId']?.toString();
      _address = user['address']?.toString();
      if (_address != null && _address!.isNotEmpty) {
        await prefs.setString('walletAddress', _address!);
      }
    } catch (_) {
      _token = null;
      _userId = null;
      _address = null;
    }
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    _userId = null;
    _address = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('userId');
    await prefs.remove('walletAddress');
    notifyListeners();
  }

  Future<void> register(String name, String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await http.post(
        Uri.parse('$_apiBase/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'name': name.trim(), 'email': email.trim(), 'password': password}),
      );
      if (response.statusCode != 201) {
        final body = _decodeResponse(response.body);
        throw Exception(body['message'] ?? 'Registration failed (' + response.statusCode.toString() + ').');
      }
      await _saveSession(_decodeResponse(response.body));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void updateEmail(String email) {
    _email = email.trim();
    notifyListeners();
  }

  void updatePassword(String password) {
    _password = password;
    notifyListeners();
  }

  Future<void> login() async {
    _isLoading = true;
    notifyListeners();
    try {
      final response = await http.post(
        Uri.parse('$_apiBase/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': _email, 'password': _password}),
      );
      if (response.statusCode != 200) {
        final body = _decodeResponse(response.body);
        throw Exception(body['message'] ?? 'Login failed (' + response.statusCode.toString() + ').');
      }
      await _saveSession(_decodeResponse(response.body));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> getTokenAllowance({
    required String owner, required String spender, required String contractAddress,
    String network = 'mainnet',
  }) async {
    if (_token == null) throw Exception('Please sign in first.');
    final uri = Uri.parse('$_apiBase/token/allowance').replace(queryParameters: {
      'owner': owner.trim(), 'spender': spender.trim(),
      'contractAddress': contractAddress.trim(), 'network': network,
    });
    final response = await http.get(uri, headers: {
      'Authorization': 'Bearer $_token', 'Accept': 'application/json',
    });
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) throw Exception(body['message'] ?? 'Allowance lookup failed.');
    return body;
  }

  Future<Map<String, dynamic>> prepareTokenApproval({
    required String owner, required String spender, required String contractAddress,
    required String amount, String network = 'mainnet',
  }) async {
    if (_token == null) throw Exception('Please sign in first.');
    final response = await http.post(Uri.parse('$_apiBase/token/approve'),
      headers: {'Authorization': 'Bearer $_token', 'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({'owner': owner.trim(), 'spender': spender.trim(),
        'contractAddress': contractAddress.trim(), 'amount': amount.trim(), 'network': network}),
    );
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) throw Exception(body['message'] ?? 'Could not prepare token approval.');
    return body;
  }

  Future<Map<String, dynamic>> getTronPortfolio({
    required String walletAddress,
    List<String> customContracts = const [],
  }) async {
    if (_token == null) throw Exception('Please sign in first.');
    if (customContracts.length > 8) {
      throw Exception('Inspect up to 8 custom token contracts per request.');
    }
    final params = <String, String>{
      'walletAddress': walletAddress.trim(),
      if (customContracts.isNotEmpty) 'contracts': customContracts.join(','),
    };
    final uri = Uri.parse('$_apiBase/token/portfolio')
        .replace(queryParameters: params);
    final response = await http.get(uri, headers: {
      'Authorization': 'Bearer $_token',
      'Accept': 'application/json',
    }).timeout(const Duration(seconds: 30));
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'TRON portfolio read failed.');
    }
    return body;
  }

  Future<Map<String, dynamic>> inspectCustomToken({
    required String contractAddress,
    String? walletAddress,
    String network = 'mainnet',
  }) async {
    if (_token == null) throw Exception('Please sign in first.');
    if (network != 'mainnet' && network != 'testnet') {
      throw Exception('Network must be mainnet or testnet.');
    }
    final params = <String, String>{
      'contractAddress': contractAddress.trim(),
      'network': network,
      if (walletAddress != null && walletAddress.trim().isNotEmpty)
        'walletAddress': walletAddress.trim(),
    };
    final uri = Uri.parse('$_apiBase/token/custom/inspect')
        .replace(queryParameters: params);
    final response = await http.get(uri, headers: {
      'Authorization': 'Bearer $_token',
      'Accept': 'application/json',
    }).timeout(const Duration(seconds: 20));
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Custom token inspection failed.');
    }
    return body;
  }

  Future<Map<String, dynamic>> verifyTronTransaction({
    required String txId,
    String network = 'mainnet',
  }) async {
    if (_token == null) throw Exception('Please sign in first.');
    if (network != 'mainnet' && network != 'testnet') {
      throw Exception('Network must be mainnet or testnet.');
    }
    final normalizedTxId = txId.trim().toLowerCase();
    if (!RegExp(r'^[a-f0-9]{64}String address, {String network = 'mainnet'}) async {
    if (_token == null) throw Exception('Please sign in first.');
    if (network != 'mainnet' && network != 'testnet') {
      throw Exception('Network must be mainnet or testnet.');
    }
    final uri = Uri.parse('$_apiBase/token/balance').replace(queryParameters: {
      'address': address.trim(),
      'network': network,
    });
    final response = await http.get(uri, headers: {
      'Authorization': 'Bearer $_token',
      'Accept': 'application/json',
    });
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Balance verification failed.');
    }
    return body;
  }

  Future<Map<String, dynamic>> prepareTokenTransfer({
    required String from,
    required String to,
    required String amount,
    String network = 'mainnet',
  }) async {
    if (_token == null) throw Exception('Please sign in first.');
    final response = await http.post(
      Uri.parse('$_apiBase/token/transfer'),
      headers: {
        'Authorization': 'Bearer $_token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'from': from.trim(),
        'to': to.trim(),
        'amount': amount.trim(),
        'network': network,
      }),
    );
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Could not prepare transfer.');
    }
    return body;
  }

  Future<Map<String, dynamic>> createSimulationCredit({
    required String address,
    required String amount,
    String note = '',
  }) async {
    if (_token == null) throw Exception('Please sign in first.');
    final response = await http.post(
      Uri.parse('$_apiBase/simulation-credits'),
      headers: {
        'Authorization': 'Bearer $_token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'address': address.trim(),
        'amount': amount.trim(),
        'note': note.trim(),
      }),
    );
    final body = _decodeResponse(response.body);
    if (response.statusCode != 201) {
      throw Exception(body['message'] ?? 'Could not create simulation credit.');
    }
    return body;
  }

  Future<List<Map<String, dynamic>>> getMySimulationCredits() async {
    if (_token == null) throw Exception('Please sign in first.');
    final response = await http.get(
      Uri.parse('$_apiBase/simulation-credits/mine'),
      headers: {'Authorization': 'Bearer $_token', 'Accept': 'application/json'},
    );
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Could not load simulation history.');
    }
    final items = body['items'];
    if (items is! List) throw Exception('Invalid simulation history response.');
    return items.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<Map<String, dynamic>> getSimulationCredit(String claimCode) async {
    final response = await http.get(
      Uri.parse('$_apiBase/simulation-credits/${Uri.encodeComponent(claimCode.trim())}'),
      headers: {'Accept': 'application/json'},
    );
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Simulation credit not found.');
    }
    return body;
  }


  Future<Map<String, dynamic>> inspectTronContract({required String contractAddress, String network = 'mainnet'}) async {
    if (_token == null) throw Exception('Please sign in first.');
    final uri = Uri.parse('$_apiBase/token/inspect').replace(queryParameters: {'contractAddress': contractAddress.trim(), 'network': network});
    final response = await http.get(uri, headers: {'Authorization': 'Bearer $_token', 'Accept': 'application/json'}).timeout(const Duration(seconds: 25));
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) throw Exception(body['message'] ?? 'Contract inspection failed.');
    return body;
  }

  Future<Map<String, dynamic>> simulateTronMint({
    required String contractAddress, required String caller, required String recipient,
    required String amount, String network = 'mainnet',
  }) async {
    if (_token == null) throw Exception('Please sign in first.');
    final response = await http.post(Uri.parse('$_apiBase/token/simulate-mint'),
      headers: {'Authorization': 'Bearer $_token', 'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({'contractAddress': contractAddress.trim(), 'caller': caller.trim(), 'recipient': recipient.trim(), 'amount': amount.trim(), 'network': network}),
    ).timeout(const Duration(seconds: 30));
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) throw Exception(body['message'] ?? 'Mint simulation failed.');
    return body;
  }

  Map<String, dynamic> _decodeResponse(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) throw Exception('Unexpected server response.');
    return decoded;
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    final user = data['user'];
    if (data['token'] is! String || user is! Map) {
      throw Exception('The server returned an incomplete account response.');
    }
    _token = data['token'] as String;
    _userId = user['userId']?.toString();
    _address = user['address']?.toString();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', _token!);
    if (_userId != null) await prefs.setString('userId', _userId!);
    if (_address != null && _address!.isNotEmpty) {
      await prefs.setString('walletAddress', _address!);
    } else {
      await prefs.remove('walletAddress');
    }
    // Never store wallet private keys in app preferences.
    await prefs.remove('privateKey');
    await prefs.remove('userType');
  }
}
).hasMatch(normalizedTxId)) {
      throw Exception('Enter a valid 64-character transaction ID.');
    }
    final uri = Uri.parse('$_apiBase/token/transaction/$normalizedTxId/verify')
        .replace(queryParameters: {'network': network});
    final response = await http.get(uri, headers: {
      'Authorization': 'Bearer $_token',
      'Accept': 'application/json',
    }).timeout(const Duration(seconds: 20));
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Transaction verification failed.');
    }
    return body;
  }

  Future<Map<String, dynamic>> getTokenBalance(String address, {String network = 'mainnet'}) async {
    if (_token == null) throw Exception('Please sign in first.');
    if (network != 'mainnet' && network != 'testnet') {
      throw Exception('Network must be mainnet or testnet.');
    }
    final uri = Uri.parse('$_apiBase/token/balance').replace(queryParameters: {
      'address': address.trim(),
      'network': network,
    });
    final response = await http.get(uri, headers: {
      'Authorization': 'Bearer $_token',
      'Accept': 'application/json',
    });
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Balance verification failed.');
    }
    return body;
  }

  Future<Map<String, dynamic>> prepareTokenTransfer({
    required String from,
    required String to,
    required String amount,
    String network = 'mainnet',
  }) async {
    if (_token == null) throw Exception('Please sign in first.');
    final response = await http.post(
      Uri.parse('$_apiBase/token/transfer'),
      headers: {
        'Authorization': 'Bearer $_token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'from': from.trim(),
        'to': to.trim(),
        'amount': amount.trim(),
        'network': network,
      }),
    );
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Could not prepare transfer.');
    }
    return body;
  }

  Future<Map<String, dynamic>> createSimulationCredit({
    required String address,
    required String amount,
    String note = '',
  }) async {
    if (_token == null) throw Exception('Please sign in first.');
    final response = await http.post(
      Uri.parse('$_apiBase/simulation-credits'),
      headers: {
        'Authorization': 'Bearer $_token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({
        'address': address.trim(),
        'amount': amount.trim(),
        'note': note.trim(),
      }),
    );
    final body = _decodeResponse(response.body);
    if (response.statusCode != 201) {
      throw Exception(body['message'] ?? 'Could not create simulation credit.');
    }
    return body;
  }

  Future<List<Map<String, dynamic>>> getMySimulationCredits() async {
    if (_token == null) throw Exception('Please sign in first.');
    final response = await http.get(
      Uri.parse('$_apiBase/simulation-credits/mine'),
      headers: {'Authorization': 'Bearer $_token', 'Accept': 'application/json'},
    );
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Could not load simulation history.');
    }
    final items = body['items'];
    if (items is! List) throw Exception('Invalid simulation history response.');
    return items.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
  }

  Future<Map<String, dynamic>> getSimulationCredit(String claimCode) async {
    final response = await http.get(
      Uri.parse('$_apiBase/simulation-credits/${Uri.encodeComponent(claimCode.trim())}'),
      headers: {'Accept': 'application/json'},
    );
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Simulation credit not found.');
    }
    return body;
  }


  Future<Map<String, dynamic>> inspectTronContract({required String contractAddress, String network = 'mainnet'}) async {
    if (_token == null) throw Exception('Please sign in first.');
    final uri = Uri.parse('$_apiBase/token/inspect').replace(queryParameters: {'contractAddress': contractAddress.trim(), 'network': network});
    final response = await http.get(uri, headers: {'Authorization': 'Bearer $_token', 'Accept': 'application/json'}).timeout(const Duration(seconds: 25));
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) throw Exception(body['message'] ?? 'Contract inspection failed.');
    return body;
  }

  Future<Map<String, dynamic>> simulateTronMint({
    required String contractAddress, required String caller, required String recipient,
    required String amount, String network = 'mainnet',
  }) async {
    if (_token == null) throw Exception('Please sign in first.');
    final response = await http.post(Uri.parse('$_apiBase/token/simulate-mint'),
      headers: {'Authorization': 'Bearer $_token', 'Content-Type': 'application/json', 'Accept': 'application/json'},
      body: jsonEncode({'contractAddress': contractAddress.trim(), 'caller': caller.trim(), 'recipient': recipient.trim(), 'amount': amount.trim(), 'network': network}),
    ).timeout(const Duration(seconds: 30));
    final body = _decodeResponse(response.body);
    if (response.statusCode != 200) throw Exception(body['message'] ?? 'Mint simulation failed.');
    return body;
  }

  Map<String, dynamic> _decodeResponse(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) throw Exception('Unexpected server response.');
    return decoded;
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    final user = data['user'];
    if (data['token'] is! String || user is! Map) {
      throw Exception('The server returned an incomplete account response.');
    }
    _token = data['token'] as String;
    _userId = user['userId']?.toString();
    _address = user['address']?.toString();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', _token!);
    if (_userId != null) await prefs.setString('userId', _userId!);
    if (_address != null && _address!.isNotEmpty) {
      await prefs.setString('walletAddress', _address!);
    } else {
      await prefs.remove('walletAddress');
    }
    // Never store wallet private keys in app preferences.
    await prefs.remove('privateKey');
    await prefs.remove('userType');
  }
}

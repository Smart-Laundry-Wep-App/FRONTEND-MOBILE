import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';

class AuthResult {
  final bool success;
  final String message;
  final Map<String, dynamic>? user;
  final String? token;

  const AuthResult({
    required this.success,
    required this.message,
    this.user,
    this.token,
  });
}

class AuthService extends ChangeNotifier {
  static final AuthService instance = AuthService._internal();
  AuthService._internal();

  static const String _prefKeyToken = 'sca_auth_token';
  static const String _prefKeyUser = 'sca_auth_user';

  String? _token;
  Map<String, dynamic>? _currentUser;
  bool _isInitialized = false;

  String? get token => _token;
  Map<String, dynamic>? get currentUser => _currentUser;
  bool get isLoggedIn => _token != null && _token!.isNotEmpty;
  bool get isInitialized => _isInitialized;

  String get displayName {
    if (_currentUser == null) return 'Customer';
    return _currentUser!['name'] ??
        _currentUser!['username'] ??
        _currentUser!['email']?.toString().split('@').first ??
        'Customer';
  }

  String get displayEmail {
    if (_currentUser == null) return '';
    return _currentUser!['email'] ?? '';
  }

  String get displayRole {
    if (_currentUser == null) return 'Customer';
    final rawRole = '${_currentUser!['role'] ?? 'USER'}';
    return rawRole.toUpperCase() == 'USER' ? 'Customer' : rawRole;
  }

  String? get avatarUrl {
    if (_currentUser == null) return null;
    return _currentUser!['avatar_url'] as String?;
  }

  /// Inisialisasi AuthService dan pulihkan session yang tersimpan
  Future<void> init() async {
    if (_isInitialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(_prefKeyToken);
      final userJson = prefs.getString(_prefKeyUser);
      if (userJson != null) {
        _currentUser = jsonDecode(userJson) as Map<String, dynamic>;
      }
      if (_token != null && _token!.isNotEmpty) {
        // Sinkronkan profil terbaru secara background tanpa memblokir startup
        fetchProfile();
      }
    } catch (e) {
      debugPrint('[AuthService] Error restoring session: $e');
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Simpan session pengguna
  Future<void> saveSession(String token, Map<String, dynamic> user) async {
    await _saveSession(token, user);
  }

  Future<void> _saveSession(String token, Map<String, dynamic> user) async {
    _token = token;
    _currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeyToken, token);
    await prefs.setString(_prefKeyUser, jsonEncode(user));
    notifyListeners();
  }

  /// Inisialisasi Sesi OAuth resmi ke server (Google atau Facebook)
  Future<Map<String, dynamic>> initOAuthSession(String provider) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/auth/oauth-session/init');
      final response = await http
          .post(
            url,
            headers: _buildHeaders(),
            body: jsonEncode({'provider': provider.toLowerCase()}),
          )
          .timeout(const Duration(seconds: 8));

      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AuthService] initOAuthSession error: $e');
      return {
        'success': false,
        'message':
            'Gagal menghubungi backend API di ${ApiConfig.baseUrl}. Pastikan backend aktif: $e',
      };
    }
  }

  Future<Map<String, dynamic>> checkOAuthSession(String sessionId) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/auth/oauth-session/$sessionId');
      final response = await http
          .get(url, headers: _buildHeaders())
          .timeout(const Duration(seconds: 5));

      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'status': 'error', 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getOAuthStatus() async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/auth/oauth-status');
      final response = await http
          .get(url, headers: _buildHeaders())
          .timeout(const Duration(seconds: 6));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> saveOAuthConfig({
    String? googleClientId,
    String? googleClientSecret,
    String? facebookAppId,
    String? facebookAppSecret,
  }) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/auth/oauth-config');
      final response = await http
          .post(
            url,
            headers: _buildHeaders(),
            body: jsonEncode({
              if (googleClientId != null) 'google_client_id': googleClientId.trim(),
              if (googleClientSecret != null)
                'google_client_secret': googleClientSecret.trim(),
              if (facebookAppId != null) 'facebook_app_id': facebookAppId.trim(),
              if (facebookAppSecret != null)
                'facebook_app_secret': facebookAppSecret.trim(),
            }),
          )
          .timeout(const Duration(seconds: 8));
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      return {
        'success': false,
        'message': 'Gagal menyimpan konfigurasi ke backend: $e',
      };
    }
  }

  Future<AuthResult> loginWithDirectToken({
    required String provider,
    required String token,
    String? email,
    String? name,
  }) async {
    final isGoogle = provider.toLowerCase() == 'google';
    final endpoint = isGoogle ? '/auth/google' : '/auth/facebook';

    try {
      final url = Uri.parse('${ApiConfig.baseUrl}$endpoint');
      final body = <String, dynamic>{
        isGoogle ? 'google_token' : 'facebook_token': token.trim(),
        if (email != null && email.isNotEmpty) 'email': email.trim(),
        if (name != null && name.isNotEmpty) 'name': name.trim(),
      };

      final response = await http
          .post(url, headers: _buildHeaders(), body: jsonEncode(body))
          .timeout(const Duration(seconds: 12));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['success'] == true) {
        final tokenStr = data['data']['token'] as String;
        final user = Map<String, dynamic>.from(data['data']['user'] as Map);
        await _saveSession(tokenStr, user);
        return AuthResult(
          success: true,
          message: data['message'] ?? 'Login $provider berhasil.',
          user: user,
          token: tokenStr,
        );
      }
      return AuthResult(
        success: false,
        message: data['message'] ?? 'Verifikasi token $provider gagal.',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Koneksi ke server backend gagal: $e',
      );
    }
  }

  Map<String, String> _buildHeaders() {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  /// Login reguler dengan Email/Username & Password
  Future<AuthResult> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/auth/login');
      final response = await http
          .post(
            url,
            headers: _buildHeaders(),
            body: jsonEncode({
              'identifier': identifier.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['success'] == true) {
        final token = data['data']['token'] as String;
        final user = Map<String, dynamic>.from(data['data']['user'] as Map);
        await _saveSession(token, user);
        return AuthResult(
          success: true,
          message: data['message'] ?? 'Login berhasil.',
          user: user,
          token: token,
        );
      }
      return AuthResult(
        success: false,
        message: data['message'] ?? 'Login gagal. Periksa kembali data Anda.',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message:
            'Koneksi ke backend gagal: $e. Pastikan backend aktif di ${ApiConfig.baseUrl}',
      );
    }
  }

  Future<AuthResult> loginWithGoogle({
    String? email,
    String? name,
    String? googleToken,
  }) async {
    if (email == null || email.trim().isEmpty || googleToken == null || googleToken.trim().isEmpty) {
      return const AuthResult(
        success: false,
        message: 'Token dan email Google wajib diisi untuk login ke backend.',
      );
    }
    return loginWithDirectToken(
      provider: 'google',
      token: googleToken,
      email: email,
      name: name,
    );
  }

  Future<AuthResult> loginWithFacebook({
    String? email,
    String? name,
    String? facebookToken,
  }) async {
    if (email == null || email.trim().isEmpty || facebookToken == null || facebookToken.trim().isEmpty) {
      return const AuthResult(
        success: false,
        message: 'Token dan email Facebook wajib diisi untuk login ke backend.',
      );
    }
    return loginWithDirectToken(
      provider: 'facebook',
      token: facebookToken,
      email: email,
      name: name,
    );
  }

  /// Register akun baru (role otomatis USER di backend)
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    String? confirmPassword,
    String? username,
    String? phone,
    String? province,
    String? city,
    String? address,
  }) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/auth/register');
      final response = await http
          .post(
            url,
            headers: _buildHeaders(),
            body: jsonEncode({
              'name': name.trim(),
              'email': email.trim(),
              'password': password,
              'confirm_password': confirmPassword ?? password,
              if (username != null && username.trim().isNotEmpty)
                'username': username.trim(),
              'phone': phone?.trim() ?? '',
              'province': province ?? 'Jawa Timur',
              'city': city ?? 'Kota Malang',
              'address': address ?? '',
            }),
          )
          .timeout(const Duration(seconds: 12));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['success'] == true) {
        final token = data['data']['token'] as String;
        final user = Map<String, dynamic>.from(data['data']['user'] as Map);
        await _saveSession(token, user);
        return AuthResult(
          success: true,
          message: data['message'] ?? 'Registrasi berhasil.',
          user: user,
          token: token,
        );
      }
      return AuthResult(
        success: false,
        message: data['message'] ?? 'Registrasi gagal.',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Koneksi ke server gagal: $e',
      );
    }
  }

  /// Ambil profil terbaru dari server
  Future<Map<String, dynamic>?> fetchProfile() async {
    if (!isLoggedIn) return null;
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/auth/profile');
      final response = await http
          .get(url, headers: _buildHeaders())
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['success'] == true && data['data'] != null) {
          _currentUser = Map<String, dynamic>.from(data['data'] as Map);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_prefKeyUser, jsonEncode(_currentUser));
          notifyListeners();
          return _currentUser;
        }
      } else if (response.statusCode == 401) {
        await logout();
      }
    } catch (e) {
      debugPrint('[AuthService] fetchProfile error: $e');
    }
    return _currentUser;
  }

  /// Perbarui profil pengguna langsung ke backend
  Future<AuthResult> updateProfile({
    String? name,
    String? username,
    String? email,
    String? avatarUrl,
    String? phone,
    String? province,
    String? city,
    String? address,
    String? addressDetail,
    double? latitude,
    double? longitude,
  }) async {
    if (!isLoggedIn) {
      return const AuthResult(
        success: false,
        message: 'Silakan login terlebih dahulu untuk memperbarui profil.',
      );
    }

    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/auth/profile');
      final bodyPayload = <String, dynamic>{};
      if (name != null) bodyPayload['name'] = name;
      if (username != null) bodyPayload['username'] = username;
      if (email != null) bodyPayload['email'] = email;
      if (avatarUrl != null) bodyPayload['avatar_url'] = avatarUrl;
      if (phone != null) bodyPayload['phone'] = phone;
      if (province != null) bodyPayload['province'] = province;
      if (city != null) bodyPayload['city'] = city;
      if (address != null) bodyPayload['address'] = address;
      if (addressDetail != null) bodyPayload['address_detail'] = addressDetail;
      if (latitude != null) bodyPayload['latitude'] = latitude;
      if (longitude != null) bodyPayload['longitude'] = longitude;

      final response = await http
          .put(url, headers: _buildHeaders(), body: jsonEncode(bodyPayload))
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data['success'] == true &&
          data['data'] != null) {
        _currentUser = Map<String, dynamic>.from(data['data'] as Map);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefKeyUser, jsonEncode(_currentUser));
        notifyListeners();
        return AuthResult(
          success: true,
          message: data['message'] ?? 'Profil berhasil diperbarui.',
          user: _currentUser,
        );
      }
      return AuthResult(
        success: false,
        message: data['message'] ?? 'Gagal memperbarui profil.',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Koneksi ke server gagal saat menyimpan profil: $e',
      );
    }
  }

  /// Logout
  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefKeyToken);
    await prefs.remove(_prefKeyUser);
    notifyListeners();
  }
}

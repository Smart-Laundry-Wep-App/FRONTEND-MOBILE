import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../constants/colors.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../widgets/avatar_helper.dart';

class ProfileFormData {
  final String name;
  final String username;
  final String email;
  final String phone;
  final String province;
  final String city;
  final String address;
  final String addressDetail;
  final double latitude;
  final double longitude;

  const ProfileFormData({
    required this.name,
    required this.username,
    required this.email,
    required this.phone,
    required this.province,
    required this.city,
    required this.address,
    this.addressDetail = '',
    this.latitude = -7.9826,
    this.longitude = 112.6308,
  });
}

class EditProfileScreen extends StatefulWidget {
  final String name;
  final String username;
  final String email;
  final String phone;
  final String province;
  final String city;
  final String address;
  final String addressDetail;
  final double? latitude;
  final double? longitude;

  const EditProfileScreen({
    super.key,
    required this.name,
    required this.username,
    required this.email,
    required this.phone,
    required this.province,
    required this.city,
    required this.address,
    this.addressDetail = '',
    this.latitude,
    this.longitude,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen>
    with TickerProviderStateMixin {
  static const Map<String, List<String>> _citiesByProvince = {
    'Jawa Timur': ['Kota Malang', 'Kabupaten Malang'],
  };

  // Titik koordinat acuan wilayah Malang (Jawa Timur)
  static const Map<String, LatLng> _cityCoordinates = {
    'Kota Malang': LatLng(-7.9826, 112.6308),
    'Kabupaten Malang': LatLng(-8.1633, 112.6074),
  };

  // Batas area peta khusus wilayah Malang Raya (Kota & Kabupaten Malang)
  static final LatLngBounds _malangBounds = LatLngBounds(
    const LatLng(-8.45, 112.32),
    const LatLng(-7.78, 112.95),
  );

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _addressDetailController;
  late String _province;
  late String _city;

  // Koordinat pinpoint yang dipilih di peta
  late LatLng _selectedLocation;
  late final MapController _mapController;
  AnimationController? _mapAnimController;
  Timer? _geocodeDebounce;
  bool _isGeocoding = false;
  bool _isFetchingGps = false;
  bool _isGeocodeError = false;
  String? _geocodeNotice;
  bool _suppressAddressListener = false;
  int _geocodeRequestToken = 0;
  int _reverseGeocodeRequestToken = 0;
  String? _avatarUrl;

  List<String> get _cities => _citiesByProvince[_province]!;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.name);
    _usernameController = TextEditingController(text: widget.username);
    _emailController = TextEditingController(text: widget.email);
    _phoneController = TextEditingController(
      text: widget.phone.replaceFirst(RegExp(r'^\+62\s*'), ''),
    );
    _addressController = TextEditingController(text: widget.address);
    _addressController.addListener(_onAddressTextChanged);
    _addressDetailController = TextEditingController(text: widget.addressDetail);
    _province = _citiesByProvince.containsKey(widget.province)
        ? widget.province
        : 'Jawa Timur';
    _city = _cities.contains(widget.city) ? widget.city : _cities.first;

    final defaultLoc = _cityCoordinates[_city] ?? const LatLng(-7.9826, 112.6308);
    final candidateLoc = LatLng(
      widget.latitude ?? defaultLoc.latitude,
      widget.longitude ?? defaultLoc.longitude,
    );
    _selectedLocation =
        _malangBounds.contains(candidateLoc) ? candidateLoc : defaultLoc;
    _mapController = MapController();
    _avatarUrl = AuthService.instance.avatarUrl;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _determinePosition(autoTriggered: true);
    });
  }

  @override
  void dispose() {
    _geocodeDebounce?.cancel();
    _mapAnimController?.dispose();
    _addressController.removeListener(_onAddressTextChanged);
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _addressDetailController.dispose();
    super.dispose();
  }

  Map<String, String> get _nominatimHeaders {
    final headers = <String, String>{'Accept': 'application/json'};
    if (!kIsWeb) {
      headers['User-Agent'] = 'SCASmartLaundry/1.0 (com.scasmartlaundry.app)';
    }
    return headers;
  }

  void _onAddressTextChanged() {
    if (_suppressAddressListener) return;
    _geocodeDebounce?.cancel();
    final raw = _addressController.text.trim();
    if (raw.length < 3) return;
    _geocodeDebounce = Timer(const Duration(milliseconds: 900), () {
      if (mounted) _forwardGeocodeAddress();
    });
  }

  void _animateMapTo(LatLng target, double targetZoom) {
    final clampedLat = target.latitude.clamp(
      _malangBounds.south,
      _malangBounds.north,
    );
    final clampedLng = target.longitude.clamp(
      _malangBounds.west,
      _malangBounds.east,
    );
    final safeTarget = LatLng(clampedLat, clampedLng);
    final safeZoom = targetZoom.clamp(11.5, 18.0);

    try {
      final startCenter = _mapController.camera.center;
      final startZoom = _mapController.camera.zoom;

      _mapAnimController?.stop();
      _mapAnimController?.dispose();
      final controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 480),
      );
      _mapAnimController = controller;

      final curved = CurvedAnimation(
        parent: controller,
        curve: Curves.easeOutCubic,
      );
      final latTween = Tween<double>(
        begin: startCenter.latitude,
        end: safeTarget.latitude,
      );
      final lngTween = Tween<double>(
        begin: startCenter.longitude,
        end: safeTarget.longitude,
      );
      final zoomTween = Tween<double>(begin: startZoom, end: safeZoom);

      controller.addListener(() {
        _mapController.move(
          LatLng(latTween.evaluate(curved), lngTween.evaluate(curved)),
          zoomTween.evaluate(curved),
        );
      });
      controller.forward();
    } catch (_) {
      // Fallback jika MapController belum siap render
    }
  }

  Future<LatLng?> _queryNominatim(String query, {bool bounded = true}) async {
    final params = <String, String>{
      'q': query,
      'format': 'jsonv2',
      'limit': '1',
      'countrycodes': 'id',
      if (bounded) 'viewbox': '112.32,-7.78,112.95,-8.45',
      if (bounded) 'bounded': '1',
    };
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', params);
    final res = await http
        .get(uri, headers: _nominatimHeaders)
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) return null;

    final decoded = jsonDecode(res.body);
    if (decoded is! List || decoded.isEmpty) return null;
    final first = decoded.first;
    if (first is! Map) return null;

    final lat = double.tryParse('${first['lat']}');
    final lon = double.tryParse('${first['lon']}');
    if (lat == null || lon == null) return null;

    final point = LatLng(lat, lon);
    return _malangBounds.contains(point) ? point : null;
  }

  Future<void> _forwardGeocodeAddress({bool fromDropdown = false}) async {
    final token = ++_geocodeRequestToken;
    ++_reverseGeocodeRequestToken; // Batalkan reverse geocode yang masih berjalan
    final rawAddress = _addressController.text.trim();

    if (mounted) {
      setState(() {
        _isGeocoding = true;
        _isGeocodeError = false;
        _geocodeNotice = LanguageService.text(
          'Mencari titik lokasi...',
          'Finding location pin...',
        );
      });
    }

    try {
      LatLng? found;
      var usedCityFallback = false;

      if (rawAddress.isNotEmpty) {
        found = await _queryNominatim(
          '$rawAddress, $_city, $_province, Indonesia',
          bounded: true,
        );
        found ??= await _queryNominatim(
          '$rawAddress, $_city, $_province',
          bounded: false,
        );
        if (found == null) {
          usedCityFallback = true;
        }
      }

      if (found == null) {
        final cityPoint = await _queryNominatim(
          '$_city, $_province, Indonesia',
          bounded: true,
        );
        found = cityPoint ??
            _cityCoordinates[_city] ??
            const LatLng(-7.9826, 112.6308);
        if (rawAddress.isNotEmpty) {
          usedCityFallback = true;
        }
      }

      if (!mounted || token != _geocodeRequestToken) return;

      final targetZoom = usedCityFallback || rawAddress.isEmpty ? 14.5 : 16.5;
      setState(() {
        _selectedLocation = found!;
        _isGeocoding = false;
        if (usedCityFallback) {
          _isGeocodeError = true;
          _geocodeNotice = LanguageService.text(
            'Alamat spesifik tidak ditemukan, diarahkan ke area $_city.',
            'Specific address not found, centered on $_city.',
          );
        } else {
          _isGeocodeError = false;
          _geocodeNotice = fromDropdown && rawAddress.isEmpty
              ? LanguageService.text(
                  'Peta diarahkan ke $_city, $_province.',
                  'Map centered on $_city, $_province.',
                )
              : LanguageService.text(
                  'Titik lokasi disesuaikan ke alamat.',
                  'Pin updated to match address.',
                );
        }
      });
      _animateMapTo(found, targetZoom);
    } catch (_) {
      if (!mounted || token != _geocodeRequestToken) return;
      final fallback =
          _cityCoordinates[_city] ?? const LatLng(-7.9826, 112.6308);
      setState(() {
        _selectedLocation = fallback;
        _isGeocoding = false;
        _isGeocodeError = true;
        _geocodeNotice = LanguageService.text(
          'Gagal mencari alamat otomatis, diarahkan ke area $_city.',
          'Auto-lookup unavailable, centered on $_city.',
        );
      });
      _animateMapTo(fallback, 14.5);
    }
  }

  Future<void> _determinePosition({bool autoTriggered = false}) async {
    if (_isFetchingGps) return;
    setState(() {
      _isFetchingGps = true;
      if (!autoTriggered) {
        _isGeocodeError = false;
        _geocodeNotice = LanguageService.text(
          'Mengambil lokasi GPS perangkat...',
          'Getting device GPS location...',
        );
      }
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!mounted) return;
      if (!serviceEnabled) {
        await _showLocationAlert(
          message: LanguageService.text(
            'Aktifkan lokasi perangkat Anda agar titik penjemputan dan pengantaran lebih akurat',
            'Enable your device location so pickup and delivery pins are more accurate',
          ),
          actionLabel: LanguageService.text(
            'Buka Pengaturan Lokasi',
            'Open Location Settings',
          ),
          onAction: () async {
            try {
              await Geolocator.openLocationSettings();
            } catch (_) {}
          },
        );
        if (mounted) {
          setState(() {
            _isGeocodeError = true;
            _geocodeNotice = LanguageService.text(
              'Aktifkan lokasi perangkat Anda agar titik penjemputan dan pengantaran lebih akurat',
              'Enable your device location so pickup and delivery pins are more accurate',
            );
          });
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (!mounted) return;
        if (permission == LocationPermission.denied) {
          setState(() {
            _isGeocodeError = true;
            _geocodeNotice = LanguageService.text(
              'Izin lokasi ditolak. Pilih titik di peta secara manual.',
              'Location permission denied. Pick a pin on the map manually.',
            );
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        await _showLocationAlert(
          message: LanguageService.text(
            'Izin lokasi diblokir permanen. Buka pengaturan aplikasi untuk mengaktifkan akses lokasi.',
            'Location permission is permanently denied. Open app settings to enable location access.',
          ),
          actionLabel: LanguageService.text(
            'Buka Pengaturan Aplikasi',
            'Open App Settings',
          ),
          onAction: () async {
            try {
              await Geolocator.openAppSettings();
            } catch (_) {}
          },
        );
        if (mounted) {
          setState(() {
            _isGeocodeError = true;
            _geocodeNotice = LanguageService.text(
              'Izin lokasi diblokir permanen.',
              'Location permission is permanently denied.',
            );
          });
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (!mounted) return;

      final newLatLng = LatLng(position.latitude, position.longitude);
      if (!_malangBounds.contains(newLatLng)) {
        setState(() {
          _isGeocodeError = true;
          _geocodeNotice = LanguageService.text(
            'Lokasi GPS di luar area layanan Malang Raya. Pilih titik di peta Malang.',
            'GPS location is outside the Malang service area. Pick a pin on the Malang map.',
          );
        });
        return;
      }

      await _applyPointAndReverseGeocode(
        newLatLng,
        targetZoom: 17.5,
        useDirectMove: true,
        successNotice: LanguageService.text(
          'Lokasi GPS akurat diterapkan.',
          'Accurate GPS location applied.',
        ),
        fallbackNotice: LanguageService.text(
          'Titik GPS diterapkan pada peta.',
          'GPS coordinates applied to map.',
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isGeocodeError = true;
        _geocodeNotice = LanguageService.text(
          'Gagal mengambil lokasi GPS. Pilih titik secara manual di peta.',
          'Unable to get GPS location. Pick a pin manually on the map.',
        );
      });
    } finally {
      if (mounted) {
        setState(() => _isFetchingGps = false);
      }
    }
  }

  Future<void> _showLocationAlert({
    required String message,
    required String actionLabel,
    required Future<void> Function() onAction,
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.location_off_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                LanguageService.text('Izin Lokasi', 'Location Access'),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12.5,
            color: AppColors.textDark,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(LanguageService.tr('common_close')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await onAction();
            },
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _onManualPinSelected(LatLng point) async {
    double currentZoom = 16.0;
    try {
      currentZoom = _mapController.camera.zoom;
    } catch (_) {}
    final targetZoom = currentZoom < 16.0 ? 16.0 : currentZoom;

    await _applyPointAndReverseGeocode(
      point,
      targetZoom: targetZoom,
      useDirectMove: false,
      successNotice: LanguageService.text(
        'Pinpoint & alamat diperbarui dari peta.',
        'Pinpoint & address updated from map.',
      ),
      fallbackNotice: LanguageService.text(
        'Koordinat manual diperbarui.',
        'Manual coordinates updated.',
      ),
    );
  }

  Future<void> _applyPointAndReverseGeocode(
    LatLng point, {
    required double targetZoom,
    bool useDirectMove = false,
    required String successNotice,
    required String fallbackNotice,
  }) async {
    if (!_malangBounds.contains(point)) return;

    _geocodeDebounce?.cancel();
    ++_geocodeRequestToken; // Batalkan forward geocode agar pilihan manual/GPS tidak tertimpa
    final revToken = ++_reverseGeocodeRequestToken;

    setState(() {
      _selectedLocation = point;
      _isGeocoding = true;
      _isGeocodeError = false;
      _geocodeNotice = LanguageService.text(
        'Memperbarui alamat dari titik peta...',
        'Updating address from map pin...',
      );
    });

    if (useDirectMove) {
      try {
        _mapController.move(point, targetZoom);
      } catch (_) {}
    } else {
      _animateMapTo(point, targetZoom);
    }

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'lat': point.latitude.toString(),
        'lon': point.longitude.toString(),
        'format': 'jsonv2',
        'addressdetails': '1',
        'accept-language': LanguageService.instance.isEnglish ? 'en' : 'id',
      });
      final res = await http
          .get(uri, headers: _nominatimHeaders)
          .timeout(const Duration(seconds: 6));

      if (!mounted || revToken != _reverseGeocodeRequestToken) return;

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map) {
          final formatted = _extractShortAddress(data);
          final addrMap = data['address'];
          String? matchedCity;
          String? matchedProvince;
          if (addrMap is Map) {
            final stateStr = '${addrMap['state'] ?? ''}'.toLowerCase();
            if (stateStr.contains('jawa timur') ||
                stateStr.contains('east java')) {
              matchedProvince = 'Jawa Timur';
            }
            final cityStr =
                '${addrMap['city'] ?? addrMap['county'] ?? addrMap['town'] ?? ''}'
                    .toLowerCase();
            if (cityStr.contains('kabupaten malang') ||
                (cityStr.contains('malang') && !cityStr.contains('kota'))) {
              matchedCity = 'Kabupaten Malang';
            } else if (cityStr.contains('malang')) {
              matchedCity = 'Kota Malang';
            }
          }

          if (formatted != null && formatted.isNotEmpty) {
            _suppressAddressListener = true;
            try {
              _addressController.text = formatted;
              _addressController.selection = TextSelection.collapsed(
                offset: formatted.length,
              );
            } finally {
              _suppressAddressListener = false;
            }
          }

          setState(() {
            if (matchedProvince != null &&
                _citiesByProvince.containsKey(matchedProvince)) {
              _province = matchedProvince;
            }
            if (matchedCity != null && _cities.contains(matchedCity)) {
              _city = matchedCity;
            }
            _isGeocoding = false;
            _isGeocodeError = false;
            _geocodeNotice = successNotice;
          });
          return;
        }
      }

      setState(() {
        _isGeocoding = false;
        _isGeocodeError = false;
        _geocodeNotice = fallbackNotice;
      });
    } catch (_) {
      if (!mounted || revToken != _reverseGeocodeRequestToken) return;
      setState(() {
        _isGeocoding = false;
        _isGeocodeError = false;
        _geocodeNotice = fallbackNotice;
      });
    }
  }

  String? _extractShortAddress(Map data) {
    final addr = data['address'];
    if (addr is Map) {
      final road = addr['road'] ?? addr['pedestrian'] ?? addr['residential'];
      final houseNumber = addr['house_number'];
      final neighbourhood =
          addr['neighbourhood'] ?? addr['suburb'] ?? addr['village'];
      final district = addr['city_district'] ?? addr['district'];

      final parts = <String>[];
      if (road != null && '$road'.trim().isNotEmpty) {
        parts.add(
          houseNumber != null && '$houseNumber'.trim().isNotEmpty
              ? '$road No. $houseNumber'
              : '$road',
        );
      }
      if (neighbourhood != null && '$neighbourhood'.trim().isNotEmpty) {
        parts.add('$neighbourhood');
      }
      if (district != null && '$district'.trim().isNotEmpty) {
        parts.add('$district');
      }
      if (parts.isNotEmpty) {
        return parts.join(', ');
      }
    }

    final displayName = data['display_name']?.toString().trim();
    if (displayName == null || displayName.isEmpty) return null;
    final segments = displayName
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .take(3)
        .toList();
    return segments.isEmpty ? null : segments.join(', ');
  }

  String? _requiredValue(String? value) {
    if (value == null || value.trim().isEmpty) {
      return LanguageService.text('Wajib diisi', 'Required');
    }
    return null;
  }

  void _saveProfile() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop(
      ProfileFormData(
        name: _nameController.text.trim(),
        username: _usernameController.text.trim(),
        email: _emailController.text.trim(),
        phone: '+62 ${_phoneController.text.trim()}',
        province: _province,
        city: _city,
        address: _addressController.text.trim(),
        addressDetail: _addressDetailController.text.trim(),
        latitude: _selectedLocation.latitude,
        longitude: _selectedLocation.longitude,
      ),
    );
  }

  void _changeAvatar() async {
    final newAvatar = await AvatarHelper.pickProfileImage(context);
    if (newAvatar != null && mounted) {
      setState(() {
        _avatarUrl = newAvatar;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            LanguageService.text(
              'Foto profil berhasil diubah!',
              'Profile photo updated!',
            ),
          ),
          backgroundColor: AppColors.primary,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _openFullMapPicker() async {
    final result = await showDialog<LatLng>(
      context: context,
      builder: (ctx) => _FullScreenMapPickerDialog(
        initialLocation: _selectedLocation,
        currentAddress: _addressController.text.trim(),
        bounds: _malangBounds,
      ),
    );

    if (result != null && mounted) {
      await _onManualPinSelected(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LanguageService.instance,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                  child: Row(
                    children: [
                      Material(
                        color: AppColors.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: () => Navigator.pop(context),
                          customBorder: const CircleBorder(),
                          child: const SizedBox(
                            width: 38,
                            height: 38,
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          LanguageService.tr('edit_prof_title'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 38),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Avatar Photo with Pencil Button
                          Center(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                GestureDetector(
                                  onTap: _changeAvatar,
                                  child: Container(
                                    width: 84,
                                    height: 84,
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFFE9EAF8),
                                      border: Border.all(color: AppColors.primary, width: 2),
                                    ),
                                    child: ClipOval(
                                      child: AvatarHelper.buildAvatarWidget(
                                        avatarSource: _avatarUrl,
                                        size: 78,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: 0,
                                  child: Material(
                                    color: AppColors.primary,
                                    shape: const CircleBorder(),
                                    elevation: 2,
                                    child: InkWell(
                                      onTap: _changeAvatar,
                                      customBorder: const CircleBorder(),
                                      child: const Padding(
                                        padding: EdgeInsets.all(6),
                                        child: Icon(
                                          Icons.edit_rounded,
                                          size: 15,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          _buildTextField(
                            key: const Key('profile-name'),
                            label: LanguageService.text('Nama Lengkap', 'Full Name'),
                            controller: _nameController,
                          ),
                          const SizedBox(height: 12),
                          _buildTextField(
                            label: LanguageService.tr('edit_prof_username'),
                            controller: _usernameController,
                          ),
                          const SizedBox(height: 12),
                          _buildTextField(
                            label: LanguageService.tr('edit_prof_email'),
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 12),
                          _buildTextField(
                            label: LanguageService.tr('edit_prof_phone'),
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            prefix: _buildPhonePrefix(),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 5, child: _buildProvinceField()),
                              const SizedBox(width: 10),
                              Expanded(flex: 4, child: _buildCityField()),
                            ],
                          ),
                          const SizedBox(height: 12),
                          _buildTextField(
                            label: LanguageService.tr('edit_prof_address'),
                            controller: _addressController,
                            textInputAction: TextInputAction.search,
                            onFieldSubmitted: (_) {
                              _geocodeDebounce?.cancel();
                              _forwardGeocodeAddress();
                            },
                            suffix: IconButton(
                              tooltip: LanguageService.text(
                                'Cari titik di peta',
                                'Find pin on map',
                              ),
                              onPressed: _isGeocoding
                                  ? null
                                  : () {
                                      _geocodeDebounce?.cancel();
                                      _forwardGeocodeAddress();
                                    },
                              icon: _isGeocoding
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.primary,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.travel_explore_rounded,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // ==========================================
                          // LAYOUT PINPOINT ALAMAT AKURAT (MAP ASLI)
                          // ==========================================
                          _buildPinpointMapCard(),

                          const SizedBox(height: 12),
                          _buildTextField(
                            label: LanguageService.text(
                              'Detail Patokan / Catatan Kurir (Opsional)',
                              'Landmark / Courier Notes (Optional)',
                            ),
                            controller: _addressDetailController,
                            prefix: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              child: Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                          ),

                          const SizedBox(height: 28),
                          SizedBox(
                            height: 52,
                            child: FilledButton(
                              onPressed: _saveProfile,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                LanguageService.tr('common_save'),
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Card widget untuk menandai titik lokasi alamat secara akurat di peta
  Widget _buildPinpointMapCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.inputFill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF8C91E8), width: 1),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.location_on_rounded,
                color: Color(0xFFE53935),
                size: 20,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  LanguageService.text(
                    'Tandai Titik Lokasi Akurat (Pinpoint)',
                    'Pin Accurate Location',
                  ),
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              InkWell(
                onTap: _openFullMapPicker,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.fullscreen_rounded, size: 16, color: AppColors.primary),
                      const SizedBox(width: 2),
                      Text(
                        LanguageService.text('Perbesar', 'Expand'),
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            LanguageService.text(
              'Geser peta atau klik untuk menentukan titik penjemputan dan pengantaran laundry Anda.',
              'Pan or tap the map to set your laundry pickup and delivery pin.',
            ),
            style: const TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _isFetchingGps ? null : () => _determinePosition(),
              icon: _isFetchingGps
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    )
                  : const Icon(
                      Icons.my_location_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
              label: Text(
                _isFetchingGps
                    ? LanguageService.text(
                        'Mencari Lokasi GPS...',
                        'Finding GPS Location...',
                      )
                    : LanguageService.text(
                        'Gunakan Lokasi Saya',
                        'Use My Location',
                      ),
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: AppColors.primary, width: 1),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                minimumSize: const Size(0, 32),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Mini Map View
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 140,
              width: double.infinity,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _selectedLocation,
                      initialZoom: 15.0,
                      minZoom: 11.5,
                      maxZoom: 18.0,
                      cameraConstraint: CameraConstraint.contain(
                        bounds: _malangBounds,
                      ),
                      onTap: (tapPosition, point) {
                        _onManualPinSelected(point);
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.scasmartlaundry.app',
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _selectedLocation,
                            width: 36,
                            height: 36,
                            child: const Icon(
                              Icons.location_pin,
                              color: Color(0xFFE53935),
                              size: 36,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 3,
                          ),
                        ],
                      ),
                      child: Text(
                        '${_selectedLocation.latitude.toStringAsFixed(5)}, ${_selectedLocation.longitude.toStringAsFixed(5)}',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ),
                  if (_isGeocoding)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 11,
                              height: 11,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.8,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              LanguageService.text('Menyelaraskan...', 'Syncing...'),
                              style: const TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (_geocodeNotice != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  _isGeocodeError
                      ? Icons.info_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  size: 13,
                  color: _isGeocodeError
                      ? const Color(0xFFD97706)
                      : const Color(0xFF16A34A),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    _geocodeNotice!,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      color: _isGeocodeError
                          ? const Color(0xFFB45309)
                          : AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTextField({
    Key? key,
    required String label,
    required TextEditingController controller,
    TextInputType? keyboardType,
    Widget? prefix,
    Widget? suffix,
    TextInputAction? textInputAction,
    ValueChanged<String>? onFieldSubmitted,
  }) {
    return TextFormField(
      key: key,
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      validator: _requiredValue,
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 12,
        color: AppColors.textDark,
      ),
      decoration: _inputDecoration(label).copyWith(
        prefixIcon: prefix,
        prefixIconConstraints: prefix == null
            ? null
            : const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: suffix,
      ),
    );
  }

  Widget _buildProvinceField() {
    return DropdownButtonFormField<String>(
      initialValue: _province,
      isExpanded: true,
      icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 11,
        color: AppColors.textDark,
      ),
      decoration: _inputDecoration(LanguageService.tr('edit_prof_province')),
      items: _citiesByProvince.keys
          .map(
            (province) => DropdownMenuItem(
              value: province,
              child: Text(province, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (province) {
        if (province == null) return;
        _geocodeDebounce?.cancel();
        setState(() {
          _province = province;
          _city = _citiesByProvince[province]!.first;
          final newLoc = _cityCoordinates[_city];
          if (newLoc != null) {
            _selectedLocation = newLoc;
          }
        });
        _forwardGeocodeAddress(fromDropdown: true);
      },
    );
  }

  Widget _buildCityField() {
    return DropdownButtonFormField<String>(
      initialValue: _city,
      isExpanded: true,
      icon: const Icon(Icons.arrow_drop_down, color: AppColors.primary),
      style: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 11,
        color: AppColors.textDark,
      ),
      decoration: _inputDecoration(LanguageService.tr('edit_prof_city')),
      items: _cities
          .map(
            (city) => DropdownMenuItem(
              value: city,
              child: Text(city, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (city) {
        if (city != null) {
          _geocodeDebounce?.cancel();
          setState(() {
            _city = city;
            final newLoc = _cityCoordinates[_city];
            if (newLoc != null) {
              _selectedLocation = newLoc;
            }
          });
          _forwardGeocodeAddress(fromDropdown: true);
        }
      },
    );
  }

  Widget _buildPhonePrefix() {
    return Padding(
      padding: const EdgeInsets.only(left: 10, right: 7),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22,
            height: 14,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFD8D8D8), width: 0.5),
              borderRadius: BorderRadius.circular(1),
            ),
            child: const Column(
              children: [
                Expanded(child: ColoredBox(color: Color(0xFFFF424A))),
                Expanded(child: ColoredBox(color: Colors.white)),
              ],
            ),
          ),
          const SizedBox(width: 7),
          const Text(
            '+62',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 11,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    const borderColor = Color(0xFF8C91E8);

    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: const TextStyle(
        fontFamily: 'Poppins',
        fontSize: 9,
        color: AppColors.textMuted,
      ),
      filled: true,
      fillColor: AppColors.inputFill,
      isDense: true,
      contentPadding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: borderColor, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.2),
      ),
    );
  }
}

/// Dialog Pop-up Peta Penuh untuk memilih titik lokasi secara presisi
class _FullScreenMapPickerDialog extends StatefulWidget {
  final LatLng initialLocation;
  final String currentAddress;
  final LatLngBounds bounds;

  const _FullScreenMapPickerDialog({
    required this.initialLocation,
    required this.currentAddress,
    required this.bounds,
  });

  @override
  State<_FullScreenMapPickerDialog> createState() => _FullScreenMapPickerDialogState();
}

class _FullScreenMapPickerDialogState extends State<_FullScreenMapPickerDialog> {
  late LatLng _currentLocation;
  late final MapController _dialogMapController;

  @override
  void initState() {
    super.initState();
    _currentLocation = widget.initialLocation;
    _dialogMapController = MapController();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: Colors.transparent,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          color: Colors.white,
          height: MediaQuery.sizeOf(context).height * 0.75,
          child: Stack(
            children: [
              // Map Penuh
              FlutterMap(
                mapController: _dialogMapController,
                options: MapOptions(
                  initialCenter: _currentLocation,
                  initialZoom: 16.0,
                  minZoom: 11.5,
                  maxZoom: 18.0,
                  cameraConstraint: CameraConstraint.contain(
                    bounds: widget.bounds,
                  ),
                  onTap: (tapPosition, point) {
                    if (!widget.bounds.contains(point)) return;
                    setState(() {
                      _currentLocation = point;
                    });
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.scasmartlaundry.app',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _currentLocation,
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.location_pin,
                          color: Color(0xFFE53935),
                          size: 44,
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              // Header bar
              Positioned(
                top: 14,
                left: 14,
                right: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.touch_app_rounded, color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          LanguageService.text(
                            'Ketuk peta di titik alamat rumah Anda',
                            'Tap the map on your home location',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        child: const Icon(Icons.close_rounded, color: AppColors.textDark),
                      ),
                    ],
                  ),
                ),
              ),

              // Footer Confirm Bar
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.1),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.gps_fixed_rounded, size: 14, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text(
                            '${LanguageService.text('Koordinat', 'Coordinates')}: ${_currentLocation.latitude.toStringAsFixed(6)}, ${_currentLocation.longitude.toStringAsFixed(6)}',
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.pop(context, _currentLocation),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.check_circle_rounded, size: 18),
                        label: Text(
                          LanguageService.text(
                            'Gunakan Titik Lokasi Ini',
                            'Use This Location',
                          ),
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

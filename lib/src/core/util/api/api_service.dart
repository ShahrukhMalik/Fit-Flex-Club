import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fit_flex_club/src/core/util/api/models/api_config_model.dart';
import 'package:fit_flex_club/src/core/util/error/exceptions.dart';
import 'package:fit_flex_club/src/core/util/sharedpref/shared_prefs_util.dart';
import 'package:fit_flex_club/src/features/workout_management/data/models/exercise_gif_model.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';

@singleton
class ApiService {
  static const String _apiUrl =
      "https://exercisedb.p.rapidapi.com/exercises/exercise/";
  static const String _imageApiUrl = "https://exercisedb.p.rapidapi.com/image";
  static const String _apiHost = "exercisedb.p.rapidapi.com";
  static const String _rapidApiKeyPref = "rapid_api_key";
  static const Duration _keyValidityDuration = Duration(days: 30);

  final FirebaseFirestore _firestore;
  final SharedPrefsUtil _sharedPrefs;
  
  // In-memory cache for exercise images (LRU with max 50 items)
  final Map<String, Uint8List> _imageCache = {};
  static const int _maxCacheSize = 50;

  ApiService({
    required FirebaseFirestore firestore,
    required SharedPrefsUtil sharedPrefs,
  })  : _firestore = firestore,
        _sharedPrefs = sharedPrefs;

  /// Fetches API key from Firestore and manages caching
  Future<String> _getApiKey() async {
    try {
      // Check cached API key first
      final cachedKey = await _getCachedApiKey();
      if (cachedKey != null) {
        return cachedKey;
      }

      // Fetch from Firestore: masters -> apis -> rapidApi
      final doc = await _firestore.collection('masters').doc('apis').get();

      if (!doc.exists) {
        throw ServerException(
          errorMessage: 'API configuration not found in Firestore',
        );
      }

      final data = doc.data() as Map<String, dynamic>;
      final rapidApiData = data['rapidApi'] as Map<String, dynamic>?;

      if (rapidApiData == null) {
        throw ServerException(
          errorMessage: 'RapidAPI configuration not found',
        );
      }

      final apiConfig = ApiConfigModel.fromMap(rapidApiData);

      if (apiConfig.apiKey.isEmpty) {
        throw ServerException(
          errorMessage: 'API key not found or empty',
        );
      }

      // Handle key invalidation
      if (apiConfig.invalidateKey) {
        await _clearCachedApiKey();
        // Update Firestore to set invalidateKey back to false
        await _firestore.collection('masters').doc('apis').update({
          'rapidApi.invalidateKey': false,
        });
      }

      // Cache the new API key
      await _cacheApiKey(apiConfig.apiKey);
      return apiConfig.apiKey;
    } catch (e) {
      if (e is ServerException) {
        rethrow;
      }
      throw ServerException(
        errorMessage: 'Failed to fetch API key: ${e.toString()}',
      );
    }
  }

  /// Caches API key in SharedPreferences with timestamp
  Future<void> _cacheApiKey(String apiKey) async {
    final keyData = {
      'apiKey': apiKey,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    await _sharedPrefs.setString(_rapidApiKeyPref, json.encode(keyData));
  }

  /// Retrieves cached API key if still valid
  Future<String?> _getCachedApiKey() async {
    try {
      final cachedData = _sharedPrefs.getString(_rapidApiKeyPref);
      if (cachedData == null) return null;

      final keyData = json.decode(cachedData) as Map<String, dynamic>;
      final apiKey = keyData['apiKey'] as String?;
      final timestamp = keyData['timestamp'] as int?;

      if (apiKey == null || timestamp == null) return null;

      // Check if key is still valid (within validity duration)
      final keyAge = DateTime.now().millisecondsSinceEpoch - timestamp;
      final isValid = keyAge < _keyValidityDuration.inMilliseconds;

      return isValid ? apiKey : null;
    } catch (e) {
      // If there's any error parsing cached data, return null
      await _clearCachedApiKey();
      return null;
    }
  }

  /// Clears cached API key
  Future<void> _clearCachedApiKey() async {
    await _sharedPrefs.removeString(_rapidApiKeyPref);
  }

  /// Fetches exercise image bytes from the image API endpoint (OPTIMIZED with caching)
  /// This is now PUBLIC so it can be called separately after fetchGifUrl()
  Future<Uint8List?> fetchExerciseImage(String exerciseId, {String resolution = '360'}) async {
    final apiKey = await _getApiKey();
    final paddedCode = exerciseId.padLeft(4, '0');
    return _fetchExerciseImage(paddedCode, apiKey, resolution: resolution);
  }

  /// Internal method to fetch exercise image bytes
  Future<Uint8List?> _fetchExerciseImage(String exerciseId, String apiKey, {String resolution = '360'}) async {
    // Check in-memory cache first
    final cacheKey = '${exerciseId}_$resolution';
    if (_imageCache.containsKey(cacheKey)) {
      print('✅ Image loaded from cache: $exerciseId (instant)');
      return _imageCache[cacheKey];
    }

    try {
      final imageStartTime = DateTime.now();
      final uri = Uri.parse(_imageApiUrl).replace(queryParameters: {
        'resolution': resolution,
        'exerciseId': exerciseId,
      });

      print('🌐 Fetching image from API: resolution=$resolution, exerciseId=$exerciseId');
      final response = await http.get(
        uri,
        headers: {
          'x-rapidapi-host': _apiHost,
          'x-rapidapi-key': apiKey,
        },
      ).timeout(const Duration(seconds: 30)); // Increased timeout for slower connections
      
      final imageDuration = DateTime.now().difference(imageStartTime);
      print('⏱️ Image HTTP request: ${imageDuration.inMilliseconds}ms');

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final imageBytes = response.bodyBytes;
        print('✅ Image downloaded: ${imageBytes.length} bytes in ${imageDuration.inMilliseconds}ms');
        
        // Store in cache with LRU eviction
        _addToCache(cacheKey, imageBytes);
        
        return imageBytes;
      } else {
        print('❌ Image fetch failed: ${response.statusCode}, body size: ${response.bodyBytes.length} bytes');
        return null;
      }
    } catch (e) {
      print('❌ Error fetching exercise image: $e');
      return null;
    }
  }

  /// Adds image to cache with LRU eviction policy
  void _addToCache(String key, Uint8List imageBytes) {
    // If cache is full, remove oldest entry
    if (_imageCache.length >= _maxCacheSize) {
      final oldestKey = _imageCache.keys.first;
      _imageCache.remove(oldestKey);
    }
    _imageCache[key] = imageBytes;
  }

  /// Clears the image cache
  void clearImageCache() {
    _imageCache.clear();
  }

  /// Fetches exercise data (JSON) ONLY - returns immediately with instructions
  /// Call fetchExerciseImage() separately to get image in background
  Future<ExerciseGifModel> fetchGifUrl(String exerciseCode) async {
    try {
      final totalStartTime = DateTime.now();
      
      // Measure API key fetch time
      final keyStartTime = DateTime.now();
      final apiKey = await _getApiKey();
      final keyDuration = DateTime.now().difference(keyStartTime);
      print('⏱️ API Key fetch: ${keyDuration.inMilliseconds}ms');
      
      final paddedCode = exerciseCode.padLeft(4, '0');

      // Fetch ONLY exercise data (JSON) - fast response
      final jsonStartTime = DateTime.now();
      final response = await http.get(
        Uri.parse(_apiUrl + paddedCode),
        headers: {
          'x-rapidapi-host': _apiHost,
          'x-rapidapi-key': apiKey,
        },
      ).timeout(const Duration(seconds: 10));
      final jsonDuration = DateTime.now().difference(jsonStartTime);
      print('⏱️ JSON fetch: ${jsonDuration.inMilliseconds}ms');
      print('⏱️ JSON size: ${response.bodyBytes.length} bytes');

      if (response.statusCode == 200) {
        // Parse JSON response to get exercise data
        final parseStartTime = DateTime.now();
        final jsonData = json.decode(response.body) as Map<String, dynamic>;
        final exerciseModel = ExerciseGifModel.fromJson(jsonData);
        final parseDuration = DateTime.now().difference(parseStartTime);
        print('⏱️ JSON parsing: ${parseDuration.inMilliseconds}ms');

        final totalDuration = DateTime.now().difference(totalStartTime);
        print('⏱️ TOTAL TIME (JSON only): ${totalDuration.inMilliseconds}ms');
        print('💡 Call fetchExerciseImage() to get image in background');
        
        return exerciseModel;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        // API key might be invalid, clear cache and retry once
        await _clearCachedApiKey();
        throw ServerException(
          errorMessage: 'API key invalid or quota exceeded. Please try again.',
        );
      } else {
        throw ServerException(
          errorMessage: json.decode(response.body)['message'] ??
              'Request failed with status: ${response.statusCode}',
        );
      }
    } catch (e) {
      if (e is ServerException) {
        rethrow;
      } else {
        throw ServerException(errorMessage: e.toString());
      }
    }
  }

  /// Fetches binary data from network URL (OPTIMIZED)
  Future<Uint8List?> getUint8ListFromNetworkUrl(String? url) async {
    try {
      if (url == null || url.isEmpty) return null;
      
      final response = await http.get(Uri.parse(url))
          .timeout(const Duration(seconds: 5));
          
      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        return response.bodyBytes;
      } else {
        throw ServerException(
          errorMessage: 'Failed to load data: ${response.statusCode}',
        );
      }
    } catch (e) {
      throw ServerException(errorMessage: e.toString());
    }
  }

  /// Forces refresh of API key from Firestore
  Future<void> refreshApiKey() async {
    await _clearCachedApiKey();
    await _getApiKey(); // This will fetch fresh key from Firestore
  }

  /// Checks if cached API key exists and is valid
  Future<bool> hasCachedApiKey() async {
    final cachedKey = await _getCachedApiKey();
    return cachedKey != null;
  }

  /// Gets the age of cached API key in hours (for debugging/monitoring)
  Future<double?> getCachedKeyAgeInHours() async {
    try {
      final cachedData = _sharedPrefs.getString(_rapidApiKeyPref);
      if (cachedData == null) return null;

      final keyData = json.decode(cachedData) as Map<String, dynamic>;
      final timestamp = keyData['timestamp'] as int?;
      if (timestamp == null) return null;

      final keyAge = DateTime.now().millisecondsSinceEpoch - timestamp;
      return keyAge / (1000 * 60 * 60); // Convert to hours
    } catch (e) {
      return null;
    }
  }
}

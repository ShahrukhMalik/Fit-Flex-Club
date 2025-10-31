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
  static const String _apiUrl = "https://exercisedb.p.rapidapi.com/exercises/exercise/";
  static const String _apiHost = "exercisedb.p.rapidapi.com";
  static const String _rapidApiKeyPref = "rapid_api_key";
  static const Duration _keyValidityDuration = Duration(days: 30);
  
  final FirebaseFirestore _firestore;
  final SharedPrefsUtil _sharedPrefs;

  ApiService({
    required FirebaseFirestore firestore,
    required SharedPrefsUtil sharedPrefs,
  }) : _firestore = firestore,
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
      final doc = await _firestore
          .collection('masters')
          .doc('apis')
          .get();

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
        await _firestore
            .collection('masters')
            .doc('apis')
            .update({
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

  /// Fetches exercise GIF URL using managed API key
  Future<ExerciseGifModel> fetchGifUrl(String exerciseCode) async {
    try {
      final apiKey = await _getApiKey();
      
      final response = await http.get(
        Uri.parse(_apiUrl + exerciseCode.padLeft(4, '0')),
        headers: {
          'x-rapidapi-host': _apiHost,
          'x-rapidapi-key': apiKey,
        },
      );

      if (response.statusCode == 200) {
        return ExerciseGifModel.fromJson(json.decode(response.body));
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

  /// Fetches binary data from network URL
  Future<Uint8List?> getUint8ListFromNetworkUrl(String? url) async {
    try {
      if (url == null) return null;
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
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

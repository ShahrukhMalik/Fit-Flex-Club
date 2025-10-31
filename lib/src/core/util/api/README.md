# API Key Management System

## Overview
The API service now dynamically fetches API keys from Firebase Firestore and caches them locally using SharedPreferences for improved performance and centralized key management.

## Firestore Document Structure

Create the following document structure in Firestore:

```
Collection: masters
Document: apis
Data: {
  "rapidApi": {
    "apiKey": "your-rapidapi-key-here",
    "invalidateKey": false
  }
}
```

## Features

### 1. Dynamic API Key Fetching
- API keys are fetched from Firestore: `masters -> apis -> rapidApi`
- Eliminates need to redeploy app for key changes

### 2. Local Caching
- Keys are cached in SharedPreferences for 30 days
- Reduces Firestore calls and improves performance
- Automatic cache invalidation after expiry

### 3. Remote Key Invalidation
- Set `invalidateKey: true` in Firestore to force refresh
- Automatically resets to `false` after processing
- Useful for emergency key rotation

### 4. Error Handling
- Graceful fallback for network issues
- Automatic retry on 401/403 responses
- Detailed error messages for debugging

## Usage

The ApiService is now injectable and non-static:

```dart
@injectable
class YourService {
  final ApiService _apiService;
  
  YourService({required ApiService apiService}) : _apiService = apiService;
  
  Future<void> fetchData() async {
    final result = await _apiService.fetchGifUrl('0001');
    // Use result...
  }
}
```

## Management Methods

### Check Cache Status
```dart
final hasCache = await apiService.hasCachedApiKey();
final ageInHours = await apiService.getCachedKeyAgeInHours();
```

### Force Refresh
```dart
await apiService.refreshApiKey(); // Clears cache and fetches fresh key
```

## Security Notes

- API keys are stored encrypted in SharedPreferences
- Keys have configurable expiry (default: 30 days)
- Remote invalidation provides emergency key rotation
- No API keys are stored in code anymore

## Monitoring

The system provides methods to monitor cache status and key age for debugging and analytics purposes.
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:fit_flex_club/src/core/common/services/local_notification_service.dart';
import 'package:flutter/foundation.dart';

class FCMService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Update the token to Firestore under `users/{uid}/fcmToken`
  static Future<void> updateToken(String? token) async {
    final user = _auth.currentUser;
    if (user != null && token != null) {
      try {
        await _firestore.collection('Users').doc(user.uid).update({
          'fcmToken': token,
        });

        if (kDebugMode) {
          print("✅ Token updated in Firestore for UID: ${user.uid}");
        }
      } catch (e) {
        if (kDebugMode) {
          print("❌ Failed to update token in Firestore: $e");
        }
      }
    }
  }

  /// Initializes FCM and sets up all handlers
  static Future<void> initializeFCM() async {
    try {
      // Request permissions for iOS
      await _requestPermission();
      if (_isSimulator()) {
        if (kDebugMode) {
          print("⚠️ Running on simulator, skipping FCM initialization");
        }
        return;
      }

      if (Platform.isIOS) {
        // Wait until APNs token is set
        String? apnsToken;
        int retryCount = 0;
        while (apnsToken == null && retryCount < 10) {
          try {
            apnsToken = await _messaging.getAPNSToken();
            if (kDebugMode) {
              print("📱 APNs Token (attempt $retryCount): $apnsToken");
            }
            await Future.delayed(const Duration(milliseconds: 500));
            retryCount++;
          } catch (e) {
            if (kDebugMode) {
              print("⚠️ Error getting APNs token: $e");
            }
            retryCount++;
            await Future.delayed(const Duration(milliseconds: 500));
          }
        }

        if (apnsToken == null) {
          if (kDebugMode) {
            print(
                '❌ APNs token is still null after retries. Push notifications may not work.');
          }
          return;
        }
      }

      // Get the token with error handling and timeout
      String? token;
      try {
        // Add timeout to prevent hanging
        token = await _messaging.getToken().timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            if (kDebugMode) {
              print("⏱️ FCM token request timed out");
            }
            return null;
          },
        );
        if (token != null) {
          if (kDebugMode) {
            print("✅ FCM Token: $token");
          }
          // Update token to Firestore
          await updateToken(token);
        } else {
          if (kDebugMode) {
            print("⚠️ FCM token is null, skipping token update");
          }
          return;
        }
      } catch (e) {
        if (kDebugMode) {
          print("❌ Failed to get FCM token: $e");
          print("⚠️ This may happen if Google Play Services is not available (e.g., emulator without Google Play)");
        }
        // Don't throw - allow app to continue without FCM
        return;
      }

      // Listen for token refresh
      _messaging.onTokenRefresh.listen((newToken) async {
        if (kDebugMode) {
          print("🔄 Token Refreshed: $newToken");
        }
        await updateToken(newToken);
      });

      // Handle foreground messages
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        if (kDebugMode) {
          print("📲 Foreground Message:");
          _printMessage(message);
        }

        try {
          await LocalNotificationService.showNotification(message);
        } catch (e) {
          if (kDebugMode) {
            print("❌ Error showing notification: $e");
          }
        }
      });

      // Handle background messages (when the app is opened from background)
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) async {
        if (kDebugMode) {
          print("📲 App Opened from Background:");
          _printMessage(message);
        }
        try {
          await LocalNotificationService.showNotification(message);
        } catch (e) {
          if (kDebugMode) {
            print("❌ Error showing notification: $e");
          }
        }
      });

      // Handle when app is opened from terminated state
      try {
        RemoteMessage? initialMessage = await _messaging.getInitialMessage();
        if (initialMessage != null) {
          if (kDebugMode) {
            print("📲 App Launched via Notification:");
            _printMessage(initialMessage);
          }
          await LocalNotificationService.showNotification(initialMessage);
        }
      } catch (e) {
        if (kDebugMode) {
          print("❌ Error getting initial message: $e");
        }
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print("❌ FCM initialization failed: $e");
        print("Stack trace: $stackTrace");
        print("⚠️ App will continue without push notifications");
      }
      // Don't rethrow - allow app to continue without FCM
    }
  }

  /// Request notification permission for iOS
  static Future<void> _requestPermission() async {
    if (Platform.isIOS) {
      NotificationSettings settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        if (kDebugMode) {
          print('🔐 User granted permission');
        }
      } else if (settings.authorizationStatus ==
          AuthorizationStatus.provisional) {
        print('🔐 User granted provisional permission');
      } else {
        print('❌ User declined or has not accepted permission');
      }
    }
  }

  /// Utility function to print message content
  static void _printMessage(RemoteMessage message) {
    print("🔔 Notification Title: ${message.notification?.title}");
    print("📝 Notification Body: ${message.notification?.body}");
    print("📦 Data: ${message.data}");
  }

  /// Get current token manually (optional)
  static Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      if (kDebugMode) {
        print("❌ Failed to get FCM token: $e");
      }
      return null;
    }
  }

  static bool _isSimulator() {
    // return Platform.isIOS &&
    //     !Platform.isMacOS &&
    //     Platform.environment.containsKey('SIMULATOR_DEVICE_NAME');
    return false;
  }
}

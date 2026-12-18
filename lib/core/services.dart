import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import '../features/orders/board.dart';

Future<void> logEvent(String name) async {
  try {
    await FirebaseAnalytics.instance.logEvent(name: name);
  } catch (_) {}
}

Future<void> setup(GlobalKey<NavigatorState> key) async {
  if (kIsWeb ||
      ![
        TargetPlatform.android,
        TargetPlatform.iOS,
      ].contains(defaultTargetPlatform)) {
    return;
  }
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };
  if (kReleaseMode) await FirebaseAppCheck.instance.activate();
  final f = FirebaseMessaging.instance;
  void open(RemoteMessage msg) {
    final nav = key.currentState;
    if (nav == null || FirebaseAuth.instance.currentUser == null) return;
    nav.push(
      MaterialPageRoute(
        builder: (_) => OrderBoard(
          id: msg.data['orderId'],
          kitchen: msg.data['orderId'] == null,
        ),
      ),
    );
  }

  FirebaseMessaging.onMessageOpenedApp.listen(open);
  FirebaseMessaging.onMessage.listen((m) {
    final c = key.currentContext;
    if (c != null && c.mounted) {
      ScaffoldMessenger.maybeOf(c)?.showSnackBar(
        SnackBar(
          content: Text(m.notification?.body ?? 'Order update'),
          action: SnackBarAction(label: 'View', onPressed: () => open(m)),
        ),
      );
    }
  });
  Future<void> register(User? user, [String? token]) async {
    try {
      if (user == null) {
        await f.unsubscribeFromTopic('staff-orders');
        return;
      }
      if (token == null) {
        await f.requestPermission();
        await f.register();
        return;
      }
      if (user.uid != FirebaseAuth.instance.currentUser?.uid) return;
      final doc = FirebaseFirestore.instance.collection('users').doc(user.uid);
      await doc.set({'fcmToken': token}, SetOptions(merge: true));
      if (!user.isAnonymous &&
          ['staff', 'admin'].contains((await doc.get()).data()?['role'])) {
        await f.subscribeToTopic('staff-orders');
      } else {
        await f.unsubscribeFromTopic('staff-orders');
      }
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
    }
  }

  FirebaseAuth.instance.authStateChanges().listen(register);
  f.onRegistered.listen(
    (token) => register(FirebaseAuth.instance.currentUser, token),
  );
  final initial = await f.getInitialMessage();
  if (initial != null) {
    await FirebaseAuth.instance.authStateChanges().first;
    open(initial);
  }
}

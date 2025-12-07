import 'package:firebase_authentication_app/main.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

void setupFirebaseMocks() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Use the modern, non-deprecated approach for setting mock method call handlers
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  // Mock Firebase Core
  const MethodChannel coreChannel = MethodChannel('plugins.flutter.io/firebase_core');
  messenger.setMockMethodCallHandler(coreChannel, (MethodCall methodCall) async {
    if (methodCall.method == 'Firebase#initializeCore') {
      return [
        {
          'name': '[DEFAULT]',
          'options': {
            'apiKey': 'mock_api_key',
            'appId': 'mock_app_id',
            'messagingSenderId': 'mock_sender_id',
            'projectId': 'mock_project_id',
          },
          'pluginConstants': {},
        }
      ];
    }
    if (methodCall.method == 'Firebase#initializeApp') {
      return {
        'name': methodCall.arguments['appName'],
        'options': methodCall.arguments['options'],
        'pluginConstants': {},
      };
    }
    return null;
  });

  // Mock Firebase Auth
  const MethodChannel authChannel = MethodChannel('plugins.flutter.io/firebase_auth');
  messenger.setMockMethodCallHandler(authChannel, (MethodCall methodCall) async {
    switch (methodCall.method) {
      case 'Auth#getPluginConstants':
        return {}; // This is a critical call during initialization
      case 'Auth#registerChangeListeners':
        // No need to do anything, just acknowledge the call
        break;
      case 'Auth#currentUser':
        return null; // Simulate no user logged in at start
      default:
        return null;
    }
    return null;
  });
}

void main() {
  setUpAll(() async {
    setupFirebaseMocks();
    await Firebase.initializeApp();
  });

  testWidgets('App starts with loading indicator and navigates to LoginScreen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);

    expect(find.widgetWithText(AppBar, 'Login'), findsOneWidget);
  });
}

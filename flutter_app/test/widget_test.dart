import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masrouf_tracker/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.masrouf.tracker/sms'),
      (call) async {
        if (call.method == 'getInitialSharedSms') return null;
        if (call.method == 'hasSmsPermission') return false;
        if (call.method == 'readRecentSms') return <Map<String, dynamic>>[];
        return null;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.masrouf.tracker/sms'),
      null,
    );
  });

  testWidgets('renders Arabic home screen with Saturday report tab', (tester) async {
    await tester.pumpWidget(const MasroufApp());
    // Wait for async bootstrap futures to resolve cleanly in test binding.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('مصروفي'), findsWidgets);
    expect(find.text('تقرير السبت'), findsWidgets);
    expect(find.text('الحركات'), findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unihub_frontend/widgets/error_state.dart';

void main() {
  testWidgets('ErrorState disables retry when retryEnabled=false', (tester) async {
    var retried = false;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ErrorState(
          message: 'Failed',
          retryEnabled: false,
          onRetry: () { retried = true; },
        ),
      ),
    ));

    final btn = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(btn.onPressed == null, true);
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    expect(retried, false);
  });
}

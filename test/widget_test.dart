import 'package:flutter_test/flutter_test.dart';

import 'package:ojt_connect_app/data/mock_repository.dart';
import 'package:ojt_connect_app/main.dart';

void main() {
  testWidgets('App starts on the splash screen then onboarding', (tester) async {
    await tester.pumpWidget(OjtConnectApp(repository: MockRepository()));
    expect(find.text('OJTConnect'), findsOneWidget);

    // Let the splash timer finish.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('Discover internships'), findsOneWidget);
  });
}

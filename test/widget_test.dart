import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:mobile_shop/main.dart';
import 'package:mobile_shop/services/auth_service.dart';
import 'package:mobile_shop/services/shop_store.dart';

void main() {
  testWidgets('Login screen shows demo credentials', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthService>(create: (_) => AuthService()),
          ChangeNotifierProvider<ShopStore>(create: (_) => ShopStore()),
        ],
        child: const MobileShopApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Demo access'), findsOneWidget);
  });
}

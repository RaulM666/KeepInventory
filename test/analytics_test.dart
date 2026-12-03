import 'package:flutter_test/flutter_test.dart';
import 'package:keep_inventory/services/analytics_service.dart';

void main() {
  group('AnalyticsSummary', () {
    test('sin datos no hay módulo principal ni porcentajes', () {
      const s = AnalyticsSummary.empty;
      expect(s.total, 0);
      expect(s.activeUsers, 0);
      expect(s.topModule, isNull);
      expect(s.share('products'), 0);
    });

    test('elige el módulo con más eventos', () {
      const s = AnalyticsSummary(
        total: 10,
        activeUsers: 3,
        byModule: {'products': 6, 'catalog': 3, 'auth': 1},
        byEvent: {'login': 1, 'product_created': 9},
      );
      expect(s.topModule, 'products');
      expect(s.share('products'), 60);
      expect(s.share('auth'), 10);
    });

    test('empate: conserva el primero de mayor valor', () {
      const s = AnalyticsSummary(
        total: 4,
        activeUsers: 1,
        byModule: {'products': 2, 'users': 2},
        byEvent: {},
      );
      expect(s.byModule.length, 2);
      expect(['products', 'users'], contains(s.topModule));
      expect(s.share('users'), 50);
    });
  });
}

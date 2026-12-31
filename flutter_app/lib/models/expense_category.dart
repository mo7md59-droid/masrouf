import 'package:material_ui/material_ui.dart';

enum ExpenseCategoryId {
  grocery,
  fuel,
  housing,
  app,
  other,
}

class ExpenseCategory {
  final ExpenseCategoryId id;
  final String nameAr;
  final IconData icon;
  final Color color;
  final String emoji;

  const ExpenseCategory({
    required this.id,
    required this.nameAr,
    required this.icon,
    required this.color,
    required this.emoji,
  });

  static const List<ExpenseCategory> all = [
    ExpenseCategory(
      id: ExpenseCategoryId.grocery,
      nameAr: 'بقالة',
      icon: Icons.shopping_cart_rounded,
      color: Color(0xFF10B981),
      emoji: '🛒',
    ),
    ExpenseCategory(
      id: ExpenseCategoryId.fuel,
      nameAr: 'بنزين',
      icon: Icons.local_gas_station_rounded,
      color: Color(0xFFF59E0B),
      emoji: '⛽',
    ),
    ExpenseCategory(
      id: ExpenseCategoryId.housing,
      nameAr: 'سكن',
      icon: Icons.home_rounded,
      color: Color(0xFF3B82F6),
      emoji: '🏠',
    ),
    ExpenseCategory(
      id: ExpenseCategoryId.app,
      nameAr: 'تطبيق',
      icon: Icons.smartphone_rounded,
      color: Color(0xFF8B5CF6),
      emoji: '📱',
    ),
    ExpenseCategory(
      id: ExpenseCategoryId.other,
      nameAr: 'أخرى',
      icon: Icons.receipt_long_rounded,
      color: Color(0xFF64748B),
      emoji: '📌',
    ),
  ];

  static ExpenseCategory byId(ExpenseCategoryId id) {
    return all.firstWhere((c) => c.id == id, orElse: () => all.last);
  }

  static ExpenseCategoryId fromKey(String? key) {
    return ExpenseCategoryId.values.firstWhere(
      (e) => e.name == key,
      orElse: () => ExpenseCategoryId.other,
    );
  }

  static const Map<ExpenseCategoryId, List<String>> defaultKeywords = {
    ExpenseCategoryId.grocery: [
      'بقالة',
      'تموينات',
      'سوبرماركت',
      'العثيم',
      'بنده',
      'بندة',
      'الدانوب',
      'التميمي',
      'لولو',
      'كارفور',
      'هايبر',
      'مخبز',
      'أسواق',
      'اسواق',
      'نستو',
      'othaim',
      'panda',
      'danube',
      'tamimi',
      'lulu',
      'carrefour',
      'nesto',
      'supermarket',
      'grocery',
      'hyper',
    ],
    ExpenseCategoryId.fuel: [
      'بنزين',
      'محطة',
      'محطه',
      'الدريس',
      'ساسكو',
      'بترومين',
      'أرامكو',
      'ارامكو',
      'نفط',
      'وقود',
      'petromin',
      'sasco',
      'aldrees',
      'naft',
      'fuel',
      'station',
      'aramco',
    ],
    ExpenseCategoryId.housing: [
      'سكن',
      'إيجار',
      'ايجار',
      'كهرباء',
      'مياه',
      'فاتورة',
      'سداد',
      'صيانة',
      'إنترنت',
      'انترنت',
      'فايبر',
      'موبايلي',
      'زين',
      'إسكان',
      'عقار',
      'rent',
      'electricity',
      'water',
      'fiber',
      'mobily',
      'zain',
      'nwc',
      'sec',
    ],
    ExpenseCategoryId.app: [
      'تطبيق',
      'هنقرستيشن',
      'جاهز',
      'مرسول',
      'تويو',
      'كيتا',
      'نينجا',
      'نون',
      'أمازون',
      'امازون',
      'أوبر',
      'اوبر',
      'كريم',
      'شي ان',
      'ابل',
      'قوقل',
      'نيتفليكس',
      'سبوتيفاي',
      'hungerstation',
      'jahez',
      'mrsool',
      'toyou',
      'keeta',
      'noon',
      'amazon',
      'uber',
      'careem',
      'apple',
      'google',
      'netflix',
      'spotify',
      'app store',
      'talabat',
      'shein',
      'ninja',
    ],
  };
}

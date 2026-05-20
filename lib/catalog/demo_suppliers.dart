/// Demo supplier / partner list — replace with your own data source later.
class SupplierOption {
  const SupplierOption({required this.id, required this.name});

  final String id;
  final String name;
}

class DemoSuppliers {
  static const List<SupplierOption> options = [
    SupplierOption(id: 'parts_local', name: 'Local parts supplier'),
    SupplierOption(id: 'parts_online', name: 'Online parts vendor'),
    SupplierOption(id: 'repair_shop_a', name: 'Repair partner · Shop A'),
    SupplierOption(id: 'repair_shop_b', name: 'Repair partner · Shop B'),
    SupplierOption(id: 'other', name: 'Other (enter name)'),
  ];

  static SupplierOption? byId(String? id) {
    if (id == null) return null;
    for (final o in options) {
      if (o.id == id) return o;
    }
    return null;
  }
}

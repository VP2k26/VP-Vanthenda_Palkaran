import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../../core/database/mock_data.dart';
import '../../../../../core/widgets/manager_scaffold.dart';

// â”€â”€â”€ Model â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class MilkTypeModel {
  final String id;
  final String vendorId;
  final String name;
  final double pricePerLiter;
  final bool isActive;

  const MilkTypeModel({
    required this.id,
    required this.vendorId,
    required this.name,
    required this.pricePerLiter,
    required this.isActive,
  });

  factory MilkTypeModel.fromJson(Map<String, dynamic> json) => MilkTypeModel(
        id: json['id'] as String,
        vendorId: json['vendor_id'] as String? ?? 'vendor-1',
        name: json['name'] as String? ?? 'Milk',
        pricePerLiter: (json['price_per_liter'] as num).toDouble(),
        isActive: json['is_active'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'vendor_id': vendorId,
        'name': name,
        'price_per_liter': pricePerLiter,
        'is_active': isActive,
      };

  MilkTypeModel copyWith({
    String? id,
    String? vendorId,
    String? name,
    double? pricePerLiter,
    bool? isActive,
  }) {
    return MilkTypeModel(
      id: id ?? this.id,
      vendorId: vendorId ?? this.vendorId,
      name: name ?? this.name,
      pricePerLiter: pricePerLiter ?? this.pricePerLiter,
      isActive: isActive ?? this.isActive,
    );
  }
}

// â”€â”€â”€ Provider â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class MilkTypesNotifier extends Notifier<AsyncValue<List<MilkTypeModel>>> {
  @override
  AsyncValue<List<MilkTypeModel>> build() {
    _load();
    return const AsyncValue.loading();
  }

  Future<void> _load() async {
    state = AsyncData(List<MilkTypeModel>.from(MockDataStore.milkTypes));
  }

  Future<void> updateProductPrice(String id, double price) async {
    final index = MockDataStore.milkTypes.indexWhere((m) => m.id == id);
    if (index != -1) {
      final old = MockDataStore.milkTypes[index];
      MockDataStore.milkTypes[index] = old.copyWith(pricePerLiter: price);
      if (index == 0) {
        MockDataStore.milkPricePerLiter = price;
      }
    }
    await _load();
  }

  Future<void> toggleProductActive(String id, bool isActive) async {
    final index = MockDataStore.milkTypes.indexWhere((m) => m.id == id);
    if (index != -1) {
      final old = MockDataStore.milkTypes[index];
      MockDataStore.milkTypes[index] = old.copyWith(isActive: isActive);
    }
    await _load();
  }

  Future<void> addProduct(String name, double price) async {
    final newProduct = MilkTypeModel(
      id: 'mt-${DateTime.now().millisecondsSinceEpoch}',
      vendorId: 'vendor-1',
      name: name,
      pricePerLiter: price,
      isActive: true,
    );
    MockDataStore.milkTypes.add(newProduct);
    await _load();
  }
}

final milkTypesNotifierProvider =
    NotifierProvider<MilkTypesNotifier, AsyncValue<List<MilkTypeModel>>>(
  MilkTypesNotifier.new,
);

// â”€â”€â”€ Screen â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class MilkTypesScreen extends ConsumerStatefulWidget {
  const MilkTypesScreen({super.key});

  @override
  ConsumerState<MilkTypesScreen> createState() => _MilkTypesScreenState();
}

class _MilkTypesScreenState extends ConsumerState<MilkTypesScreen> {
  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _cardBorder = Color(0xFFEADBCE);

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(milkTypesNotifierProvider);

    return ManagerScaffold(
      title: 'Products & Milk Rates',
      subtitle: 'Manage dairy items, prices & quotas',
      titleIcon: Icons.water_drop_rounded,
      actions: [
        IconButton(
          tooltip: 'Add Product',
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3AB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFECD89D), width: 1),
            ),
            child: const Icon(Icons.add_rounded, size: 18, color: _darkBrown),
          ),
          onPressed: () => _showAddProductSheet(context),
        ),
      ],
      body: state.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: _darkBrown),
        ),
        error: (e, _) => Center(
          child: Text(
            'Error: $e',
            style: GoogleFonts.outfit(color: const Color(0xFFDC2626)),
          ),
        ),
        data: (types) {
          final activeCount = types.where((t) => t.isActive).length;
          final baseRate = types.isNotEmpty ? types.first.pricePerLiter : 50.0;

          return ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              // â”€â”€ 1. Hero Summary Banner â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFDF5),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFECD89D), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: _darkBrown.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFF3AB),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.water_drop_rounded,
                        color: _darkBrown,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Standard Cow Milk Rate',
                            style: GoogleFonts.outfit(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _mediumBrown,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'â‚¹${baseRate.toStringAsFixed(0)} / Liter',
                            style: GoogleFonts.fraunces(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: _darkBrown,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$activeCount Active Items in Catalog',
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF2E7D32),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // â”€â”€ 2. Product Catalog Header â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Available Dairy Products',
                    style: GoogleFonts.fraunces(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: _darkBrown,
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 16, color: _darkBrown),
                    label: Text(
                      'Add New',
                      style: GoogleFonts.outfit(
                        fontWeight: FontWeight.w700,
                        color: _darkBrown,
                        fontSize: 13,
                      ),
                    ),
                    onPressed: () => _showAddProductSheet(context),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // â”€â”€ 3. Product Cards List â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              ...types.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ProductCard(
                    product: item,
                    onEditPrice: () => _showEditPriceSheet(context, item),
                    onToggleActive: (val) {
                      ref
                          .read(milkTypesNotifierProvider.notifier)
                          .toggleProductActive(item.id, val);
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditPriceSheet(BuildContext context, MilkTypeModel item) {
    HapticFeedback.selectionClick();
    final priceCtrl = TextEditingController(text: item.pricePerLiter.toStringAsFixed(0));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFDF5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          left: 20,
          right: 20,
          top: 14,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Center(
              child: Container(
                width: 42,
                height: 4.5,
                decoration: BoxDecoration(
                  color: const Color(0x334A2E18),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Update Rate for ${item.name}',
              style: GoogleFonts.fraunces(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _darkBrown,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'This updated rate will apply to all daily records and customer subscriptions.',
              style: GoogleFonts.outfit(fontSize: 12.5, color: _mediumBrown),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: priceCtrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: GoogleFonts.fraunces(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: _darkBrown,
              ),
              decoration: InputDecoration(
                prefixText: 'â‚¹ ',
                prefixStyle: GoogleFonts.fraunces(fontSize: 22, fontWeight: FontWeight.w700, color: _darkBrown),
                suffixText: 'per liter / pack',
                suffixStyle: GoogleFonts.outfit(fontSize: 13, color: _mediumBrown),
                filled: true,
                fillColor: const Color(0xFFFAF6EE),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _darkBrown, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _darkBrown,
                  foregroundColor: const Color(0xFFFFFDF5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                onPressed: () {
                  final newPrice = double.tryParse(priceCtrl.text.trim()) ?? 0;
                  if (newPrice > 0) {
                    ref
                        .read(milkTypesNotifierProvider.notifier)
                        .updateProductPrice(item.id, newPrice);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${item.name} price updated to â‚¹${newPrice.toStringAsFixed(0)}!'),
                        backgroundColor: const Color(0xFF2E7D32),
                      ),
                    );
                  }
                },
                child: Text(
                  'Save Updated Rate',
                  style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  void _showAddProductSheet(BuildContext context) {
    HapticFeedback.selectionClick();
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFDF5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          left: 20,
          right: 20,
          top: 14,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            Center(
              child: Container(
                width: 42,
                height: 4.5,
                decoration: BoxDecoration(
                  color: const Color(0x334A2E18),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Add New Dairy Product',
              style: GoogleFonts.fraunces(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: _darkBrown,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Introduce a new milk category or dairy item to your catalog.',
              style: GoogleFonts.outfit(fontSize: 12.5, color: _mediumBrown),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: nameCtrl,
              style: GoogleFonts.outfit(color: _darkBrown, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                labelText: 'Product Name (e.g. Pure Ghee, Paneer)',
                labelStyle: GoogleFonts.outfit(color: _mediumBrown),
                prefixIcon: const Icon(Icons.inventory_2_outlined, color: _darkBrown),
                filled: true,
                fillColor: const Color(0xFFFAF6EE),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _darkBrown, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: GoogleFonts.outfit(color: _darkBrown, fontWeight: FontWeight.w600),
              decoration: InputDecoration(
                labelText: 'Price per Liter / Unit (â‚¹)',
                labelStyle: GoogleFonts.outfit(color: _mediumBrown),
                prefixIcon: const Icon(Icons.currency_rupee_rounded, color: _darkBrown),
                filled: true,
                fillColor: const Color(0xFFFAF6EE),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _cardBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _darkBrown, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _darkBrown,
                  foregroundColor: const Color(0xFFFFFDF5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                onPressed: () {
                  final name = nameCtrl.text.trim();
                  final price = double.tryParse(priceCtrl.text.trim()) ?? 0;
                  if (name.isNotEmpty && price > 0) {
                    ref.read(milkTypesNotifierProvider.notifier).addProduct(name, price);
                    Navigator.pop(ctx);
                  }
                },
                child: Text(
                  'Add to Catalog',
                  style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final MilkTypeModel product;
  final VoidCallback onEditPrice;
  final ValueChanged<bool> onToggleActive;

  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _cardBorder = Color(0xFFEADBCE);

  const _ProductCard({
    required this.product,
    required this.onEditPrice,
    required this.onToggleActive,
  });

  @override
  Widget build(BuildContext context) {
    final isCurd = product.name.toLowerCase().contains('curd');
    final isA2 = product.name.toLowerCase().contains('a2') || product.name.toLowerCase().contains('country');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: _darkBrown.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Product Icon Badge
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isA2
                  ? const Color(0xFFFFF3AB)
                  : isCurd
                  ? const Color(0xFFE8F5E9)
                  : const Color(0xFFFAF6EE),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isA2
                    ? const Color(0xFFECD89D)
                    : isCurd
                    ? const Color(0xFF81C784)
                    : _cardBorder,
                width: 1,
              ),
            ),
            child: Icon(
              isCurd
                  ? Icons.soup_kitchen_rounded
                  : Icons.water_drop_rounded,
              color: isCurd ? const Color(0xFF2E7D32) : _darkBrown,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),

          // Name and Price
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: GoogleFonts.fraunces(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _darkBrown,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Text(
                      'â‚¹${product.pricePerLiter.toStringAsFixed(0)}',
                      style: GoogleFonts.outfit(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _darkBrown,
                      ),
                    ),
                    Text(
                      ' / Liter',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _mediumBrown,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Edit Price Button (Symbol only squircle)
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onEditPrice,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6EE),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0x334A2E18), width: 0.9),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.edit_outlined, size: 13, color: _darkBrown),
                    const SizedBox(width: 4),
                    Text(
                      'Edit',
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: _darkBrown,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Active Switch
          Switch.adaptive(
            value: product.isActive,
            activeColor: _darkBrown,
            activeTrackColor: const Color(0xFFFFF3AB),
            onChanged: onToggleActive,
          ),
        ],
      ),
    );
  }
}


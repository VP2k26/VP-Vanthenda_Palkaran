import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/staff_provider.dart';
import '../../../data/repositories/staff_repository.dart';
import '../../../../../core/localization/localization_provider.dart';
import '../../../../../core/validators/mobile_validator.dart';
import '../../../../../core/widgets/manager_scaffold.dart';

class StaffListScreen extends ConsumerStatefulWidget {
  const StaffListScreen({super.key});

  @override
  ConsumerState<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends ConsumerState<StaffListScreen> {
  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _cardBg = Color(0xFFFFFDF5);
  static const Color _cardBorder = Color(0xFFEADBCE);

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(staffNotifierProvider.notifier).loadStaff(),
    );
  }

  Future<void> _makePhoneCall(String phone) async {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return;
    final Uri launchUri = Uri(scheme: 'tel', path: clean);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(staffNotifierProvider);

    return ManagerScaffold(
      title: 'Staff Management',
      subtitle: 'Delivery boys & route assignments',
      titleIcon: Icons.badge_rounded,
      actions: [
        IconButton(
          tooltip: 'Add Staff Member',
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3AB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFECD89D), width: 1),
            ),
            child: const Icon(
              Icons.person_add_rounded,
              size: 18,
              color: _darkBrown,
            ),
          ),
          onPressed: () => _showAddSheet(context),
        ),
      ],
      body: state.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: _darkBrown)),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(height: 12),
              Text(
                'Could not load staff list',
                style: GoogleFonts.outfit(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: _darkBrown,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Try Again'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _darkBrown,
                  side: const BorderSide(color: _darkBrown),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () =>
                    ref.read(staffNotifierProvider.notifier).loadStaff(),
              ),
            ],
          ),
        ),
        data: (staffList) {
          if (staffList.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: _cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _cardBorder),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: const BoxDecoration(
                          color: Color(0xFFFFF3AB),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.group_outlined,
                          size: 36,
                          color: _darkBrown,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No Staff Members Yet',
                        style: GoogleFonts.fraunces(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _darkBrown,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Add your delivery boys and helpers to assign routes and dispatch milk orders seamlessly.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          color: _mediumBrown,
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.person_add_rounded, size: 16),
                        label: const Text('Add First Staff Member'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _darkBrown,
                          foregroundColor: const Color(0xFFFFFDF5),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => _showAddSheet(context),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
          return ListView.separated(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            itemCount: staffList.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _StaffCard(
              staff: staffList[i],
              onCall: () => _makePhoneCall(staffList[i].phone),
              onRemove: () => _confirmRemove(context, staffList[i]),
            ),
          );
        },
      ),
    );
  }

  void _confirmRemove(BuildContext context, StaffModel staff) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFFDF5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Remove Staff Member?',
          style: GoogleFonts.fraunces(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _darkBrown,
          ),
        ),
        content: Text(
          'Are you sure you want to remove ${staff.name} from your team?',
          style: GoogleFonts.outfit(fontSize: 14, color: _mediumBrown),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(
                fontWeight: FontWeight.w600,
                color: _mediumBrown,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(staffNotifierProvider.notifier).removeStaff(staff.id);
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  void _showAddSheet(BuildContext context) {
    HapticFeedback.selectionClick();
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passcodeCtrl = TextEditingController();
    final phoneFocus = FocusNode();
    String role = 'Delivery Partner';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFDF5),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 14,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Form(
              key: formKey,
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              // Drag Handle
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
                'Add Delivery Staff',
                style: GoogleFonts.fraunces(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: _darkBrown,
                ),
              ),
              Text(
                'Create team member account for delivery & collection',
                style: GoogleFonts.outfit(fontSize: 12.5, color: _mediumBrown),
              ),
              const SizedBox(height: 18),

              // Staff Full Name
              TextField(
                controller: nameCtrl,
                style: GoogleFonts.outfit(
                  color: _darkBrown,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  labelText: 'Staff Full Name',
                  labelStyle: GoogleFonts.outfit(color: _mediumBrown),
                  prefixIcon: const Icon(
                    Icons.person_outline_rounded,
                    color: _darkBrown,
                  ),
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

              // Phone Number
              TextFormField(
                focusNode: phoneFocus,
                controller: phoneCtrl,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                keyboardType: TextInputType.phone,
                inputFormatters: const [MobileInputFormatter()],
                validator: (v) => AppMobileValidator.formValidator(
                  v,
                  ref.read(languageProvider),
                ),
                style: GoogleFonts.outfit(
                  color: _darkBrown,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  labelText: 'Phone Number (10 digits)',
                  labelStyle: GoogleFonts.outfit(color: _mediumBrown),
                  prefixIcon: const Icon(
                    Icons.phone_outlined,
                    color: _darkBrown,
                  ),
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

              // 4-Digit Passcode
              TextField(
                controller: passcodeCtrl,
                keyboardType: TextInputType.number,
                maxLength: 4,
                style: GoogleFonts.outfit(
                  color: _darkBrown,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                ),
                decoration: InputDecoration(
                  labelText: 'Staff Login Passcode (4 Digits)',
                  labelStyle: GoogleFonts.outfit(color: _mediumBrown),
                  prefixIcon: const Icon(
                    Icons.lock_outline_rounded,
                    color: _darkBrown,
                  ),
                  counterText: '',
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
              const SizedBox(height: 14),

              // Role Selector Chips
              Text(
                'Assign Staff Role',
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _darkBrown,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _buildRoleChip(
                    label: 'Delivery Partner',
                    icon: Icons.delivery_dining_rounded,
                    isSelected: role == 'Delivery Partner',
                    onSelect: () =>
                        setModalState(() => role = 'Delivery Partner'),
                  ),
                  const SizedBox(width: 8),
                  _buildRoleChip(
                    label: 'Helper / Sorter',
                    icon: Icons.inventory_2_outlined,
                    isSelected: role == 'Helper / Sorter',
                    onSelect: () =>
                        setModalState(() => role = 'Helper / Sorter'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _darkBrown,
                    foregroundColor: const Color(0xFFFFFDF5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty) return;
                    if (!(formKey.currentState?.validate() ?? false)) {
                      phoneFocus.requestFocus();
                      return;
                    }
                    final normalizedPhone =
                        AppMobileValidator.normalizeToE164(phoneCtrl.text) ??
                        phoneCtrl.text.trim();
                    final staff = StaffModel(
                      id: 's-${DateTime.now().millisecondsSinceEpoch}',
                      vendorId: 'vendor-1',
                      name: nameCtrl.text.trim(),
                      phone: normalizedPhone,
                      role: role,
                      passcode: passcodeCtrl.text.trim().isNotEmpty
                          ? passcodeCtrl.text.trim()
                          : '1234',
                      isActive: true,
                      createdAt: DateTime.now(),
                    );
                    ref.read(staffNotifierProvider.notifier).addStaff(staff);
                    Navigator.pop(ctx);
                  },
                  child: Text(
                    'Save Staff Member',
                    style: GoogleFonts.outfit(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
            ),
        ),
      ),
    ),
    );
  }

  Widget _buildRoleChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onSelect,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFFFFF3AB)
                : const Color(0xFFFAF6EE),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? const Color(0xFFECD89D) : _cardBorder,
              width: isSelected ? 1.4 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: isSelected ? _darkBrown : _mediumBrown,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: GoogleFonts.outfit(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? _darkBrown : _mediumBrown,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StaffCard extends StatelessWidget {
  final StaffModel staff;
  final VoidCallback onCall;
  final VoidCallback onRemove;

  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _cardBorder = Color(0xFFEADBCE);

  const _StaffCard({
    required this.staff,
    required this.onCall,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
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
          // Staff Avatar Initials
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3AB),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFECD89D), width: 1),
            ),
            child: Center(
              child: Text(
                staff.name.isNotEmpty ? staff.name[0].toUpperCase() : 'S',
                style: GoogleFonts.fraunces(
                  color: _darkBrown,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Name and Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        staff.name,
                        style: GoogleFonts.fraunces(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: _darkBrown,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: const Color(0xFF81C784),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        staff.role.isNotEmpty ? staff.role : 'Delivery',
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1B5E20),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.phone_outlined,
                      size: 12,
                      color: _mediumBrown,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      staff.phone,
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
          const SizedBox(width: 10),

          // Action: Quick Call (symbol only)
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onCall,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6EE),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0x334A2E18),
                    width: 0.9,
                  ),
                ),
                child: const Icon(
                  Icons.phone_rounded,
                  size: 15,
                  color: _darkBrown,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),

          // Action: Remove
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFFEF9A9A),
                    width: 0.9,
                  ),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  size: 15,
                  color: Color(0xFFC62828),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

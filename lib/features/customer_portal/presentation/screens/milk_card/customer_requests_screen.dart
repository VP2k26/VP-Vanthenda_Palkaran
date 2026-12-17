import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../../core/widgets/customer_scaffold.dart';

class CustomerRequestsScreen extends ConsumerStatefulWidget {
  const CustomerRequestsScreen({super.key});

  @override
  ConsumerState<CustomerRequestsScreen> createState() =>
      _CustomerRequestsScreenState();
}

class _CustomerRequestsScreenState
    extends ConsumerState<CustomerRequestsScreen> {
  static const Color _bg = Color(0xFFFAF6EE);
  static const Color _surface = Color(0xEAFFFBEA);
  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _subText = Color(0xFF6E5647);
  static const Color _border = Color(0xFFE8DFC8);
  static const Color _goldAccent = Color(0xFFFFF3AB);
  static const Color _greenBadgeBg = Color(0xFFE8F5E9);
  static const Color _greenBadgeText = Color(0xFF2E7D32);
  static const Color _amberBadgeBg = Color(0xFFFFF8E1);
  static const Color _amberBadgeText = Color(0xFFB45309);

  int _selectedSegment = 0; // 0 = Extra Milk, 1 = Vacation Pause

  // â”€â”€ Extra Milk State â”€â”€
  DateTime _extraDate = DateTime.now().add(const Duration(days: 1));
  String _extraSession = 'Morning (05:30 AM)';
  String _milkType = 'Cow Milk (â‚¹54/L)';
  double _extraQty = 1.0;
  final TextEditingController _extraNoteCtrl = TextEditingController();

  // â”€â”€ Vacation State â”€â”€
  DateTime _vacationStart = DateTime.now().add(const Duration(days: 1));
  DateTime _vacationEnd = DateTime.now().add(const Duration(days: 4));
  bool _pauseMorning = true;
  bool _pauseEvening = true;

  // â”€â”€ Combined Adjustments History â”€â”€
  final List<Map<String, dynamic>> _adjustments = [
    {
      'id': 'adj-1',
      'type': 'Extra Milk',
      'title': '+1.0L Cow Milk â€¢ Morning',
      'date': 'Tomorrow, 22 Oct 2026',
      'status': 'Approved by Milkman',
      'isApproved': true,
      'isVacation': false,
    },
    {
      'id': 'adj-2',
      'type': 'Vacation Pause',
      'title': '4 Days Paused (8.0L Saved)',
      'date': '28 Oct â€“ 31 Oct 2026',
      'status': 'Scheduled',
      'isApproved': true,
      'isVacation': true,
    },
    {
      'id': 'adj-3',
      'type': 'Extra Milk',
      'title': '+0.5L Buffalo Milk â€¢ Evening',
      'date': '15 Oct 2026',
      'status': 'Completed',
      'isApproved': true,
      'isVacation': false,
    },
  ];

  @override
  void dispose() {
    _extraNoteCtrl.dispose();
    super.dispose();
  }

  void _submitExtraMilk() {
    HapticFeedback.selectionClick();
    final dateStr = DateFormat('EEE, d MMM').format(_extraDate);
    setState(() {
      _adjustments.insert(0, {
        'id': 'adj-${DateTime.now().millisecondsSinceEpoch}',
        'type': 'Extra Milk',
        'title':
            '+${_extraQty.toStringAsFixed(1)}L ${_milkType.split(' ')[0]} â€¢ ${_extraSession.split(' ')[0]}',
        'date': dateStr,
        'status': 'Pending Approval',
        'isApproved': false,
        'isVacation': false,
      });
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Extra ${_extraQty.toStringAsFixed(1)}L requested for $dateStr!',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF2E7D32),
      ),
    );
  }

  void _submitVacationPause() {
    HapticFeedback.selectionClick();
    final startStr = DateFormat('d MMM').format(_vacationStart);
    final endStr = DateFormat('d MMM yyyy').format(_vacationEnd);
    final days = _vacationEnd.difference(_vacationStart).inDays + 1;

    setState(() {
      _adjustments.insert(0, {
        'id': 'adj-${DateTime.now().millisecondsSinceEpoch}',
        'type': 'Vacation Pause',
        'title': '$days Days Paused (${days * 1.5}L Saved)',
        'date': '$startStr â€“ $endStr',
        'status': 'Scheduled Pause',
        'isApproved': true,
        'isVacation': true,
      });
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Delivery paused from $startStr to $endStr ($days days)!',
          style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xFF2E7D32),
      ),
    );
  }

  Future<void> _pickExtraDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _extraDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _darkBrown,
            onPrimary: Color(0xFFFFFDF5),
            surface: Color(0xFFFAF6EE),
            onSurface: _darkBrown,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _extraDate = picked);
    }
  }

  Future<void> _pickVacationRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      initialDateRange: DateTimeRange(start: _vacationStart, end: _vacationEnd),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _darkBrown,
            onPrimary: Color(0xFFFFFDF5),
            surface: Color(0xFFFAF6EE),
            onSurface: _darkBrown,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _vacationStart = picked.start;
        _vacationEnd = picked.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CustomerScaffold(
      title: 'Milk Adjustments',
      subtitle: 'Extra milk requests & vacation pauses',
      titleIcon: Icons.tune_rounded,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // â”€â”€ 1. Top Segmented Toggle â”€â”€
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildSegmentButton(
                      index: 0,
                      icon: Icons.water_drop_rounded,
                      label: 'Order Extra Milk',
                    ),
                  ),
                  Expanded(
                    child: _buildSegmentButton(
                      index: 1,
                      icon: Icons.beach_access_rounded,
                      label: 'Pause for Vacation',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // â”€â”€ 2. Active Form (Extra Milk vs Vacation) â”€â”€
            if (_selectedSegment == 0)
              _buildExtraMilkCard()
            else
              _buildVacationCard(),
            const SizedBox(height: 24),

            // â”€â”€ 3. Adjustments History Section â”€â”€
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ADJUSTMENT SCHEDULE & HISTORY',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: _subText,
                  ),
                ),
                Text(
                  '${_adjustments.length} Total',
                  style: GoogleFonts.outfit(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _subText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _adjustments.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, idx) {
                final adj = _adjustments[idx];
                final isVacation = adj['isVacation'] == true;

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isVacation ? _amberBadgeBg : _goldAccent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isVacation
                              ? Icons.beach_access_rounded
                              : Icons.water_drop_rounded,
                          color: _darkBrown,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  adj['type'] as String,
                                  style: GoogleFonts.outfit(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                    color: _mediumBrown,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _greenBadgeBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    adj['status'] as String,
                                    style: GoogleFonts.outfit(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: _greenBadgeText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              adj['title'] as String,
                              style: GoogleFonts.fraunces(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: _darkBrown,
                              ),
                            ),
                            Text(
                              adj['date'] as String,
                              style: GoogleFonts.outfit(
                                fontSize: 11.5,
                                color: _subText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentButton({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _selectedSegment == index;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _selectedSegment = index);
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? _darkBrown : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? const Color(0xFFFFFDF5) : _mediumBrown,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? const Color(0xFFFFFDF5) : _mediumBrown,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExtraMilkCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Order Extra Daily Milk',
                  style: GoogleFonts.fraunces(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _darkBrown,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: _pickExtraDate,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 13,
                        color: _darkBrown,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        DateFormat('EEE, d MMM').format(_extraDate),
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _darkBrown,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Session Picker (Morning vs Evening)
          Text(
            'DELIVERY SESSION',
            style: GoogleFonts.outfit(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: _subText,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _buildOptionChip(
                  label: 'Morning (05:30 AM)',
                  isSelected: _extraSession.startsWith('Morning'),
                  onTap: () =>
                      setState(() => _extraSession = 'Morning (05:30 AM)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildOptionChip(
                  label: 'Evening (05:00 PM)',
                  isSelected: _extraSession.startsWith('Evening'),
                  onTap: () =>
                      setState(() => _extraSession = 'Evening (05:00 PM)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Milk Variety Picker
          Text(
            'MILK VARIETY',
            style: GoogleFonts.outfit(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: _subText,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _buildOptionChip(
                  label: 'Cow Milk (â‚¹54/L)',
                  isSelected: _milkType.startsWith('Cow'),
                  onTap: () => setState(() => _milkType = 'Cow Milk (â‚¹54/L)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildOptionChip(
                  label: 'Buffalo Milk (â‚¹64/L)',
                  isSelected: _milkType.startsWith('Buffalo'),
                  onTap: () =>
                      setState(() => _milkType = 'Buffalo Milk (â‚¹64/L)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Extra Volume Stepper
          Text(
            'EXTRA QUANTITY TO DELIVER',
            style: GoogleFonts.outfit(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: _subText,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.remove_circle_outline_rounded,
                    color: _darkBrown,
                  ),
                  onPressed: _extraQty > 0.5
                      ? () => setState(() => _extraQty -= 0.5)
                      : null,
                ),
                Text(
                  '+${_extraQty.toStringAsFixed(1)} Liters',
                  style: GoogleFonts.fraunces(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _darkBrown,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.add_circle_outline_rounded,
                    color: _darkBrown,
                  ),
                  onPressed: _extraQty < 10.0
                      ? () => setState(() => _extraQty += 0.5)
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Submit Extra Milk Button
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
              onPressed: _submitExtraMilk,
              child: Text(
                'Submit Extra Milk Request',
                style: GoogleFonts.outfit(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVacationCard() {
    final days = _vacationEnd.difference(_vacationStart).inDays + 1;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Schedule Vacation / Delivery Pause',
            style: GoogleFonts.fraunces(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _darkBrown,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Temporarily stop deliveries while traveling. Your billing is automatically discounted.',
            style: GoogleFonts.outfit(fontSize: 12, color: _subText),
          ),
          const SizedBox(height: 16),

          // Date Range Selection Button
          InkWell(
            onTap: _pickVacationRange,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _amberBadgeBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.date_range_rounded,
                      color: _darkBrown,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${DateFormat('d MMM').format(_vacationStart)} â€“ ${DateFormat('d MMM yyyy').format(_vacationEnd)}',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: _darkBrown,
                          ),
                        ),
                        Text(
                          '$days Days Total Pause',
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            color: _amberBadgeText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.edit_calendar_rounded,
                    size: 16,
                    color: _darkBrown,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Session Checkboxes
          Text(
            'PAUSE SESSIONS',
            style: GoogleFonts.outfit(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: _subText,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Checkbox(
                value: _pauseMorning,
                activeColor: _darkBrown,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                onChanged: (v) => setState(() => _pauseMorning = v ?? true),
              ),
              Text(
                'Morning (05:30 AM)',
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _darkBrown,
                ),
              ),
              const SizedBox(width: 12),
              Checkbox(
                value: _pauseEvening,
                activeColor: _darkBrown,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                onChanged: (v) => setState(() => _pauseEvening = v ?? true),
              ),
              Text(
                'Evening (05:00 PM)',
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _darkBrown,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Confirm Vacation Pause Button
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
              onPressed: _submitVacationPause,
              child: Text(
                'Confirm Vacation Pause ($days Days)',
                style: GoogleFonts.outfit(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(10),
      splashColor: _darkBrown.withValues(alpha: 0.08),
      highlightColor: _darkBrown.withValues(alpha: 0.05),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? _darkBrown : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? _darkBrown : _border,
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? Colors.white : _mediumBrown,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

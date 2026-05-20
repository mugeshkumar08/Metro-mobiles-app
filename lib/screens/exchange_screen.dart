import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/shop_models.dart';
import '../services/shop_store.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../widgets/premium_surface.dart';
import '../widgets/premium_exchange_invoice_sheet.dart';

class ExchangeScreen extends StatefulWidget {
  const ExchangeScreen({super.key});

  @override
  State<ExchangeScreen> createState() => _ExchangeScreenState();
}

class _ExchangeScreenState extends State<ExchangeScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  // Exchange Type: 'Exchange' or 'Buy Old Device'
  String _exchangeType = 'Exchange';

  // Customer Details Controllers
  final _customerName = TextEditingController();
  final _customerPhone = TextEditingController();
  final _customerAddress = TextEditingController();
  final _workingStatus = TextEditingController();
  final _idNumber = TextEditingController();

  // Selected ID Proof
  String _idProofType = 'Aadhar card';
  final List<String> _idProofOptions = [
    'Aadhar card',
    'Voter ID',
    'Driving Licence',
    'Passport'
  ];

  // Images state
  String? _customerPhotoPath;
  String? _idProofPhotoPath; // Added
  final List<String> _deviceImagePaths = [];

  // Device Details Controllers
  final _deviceModel = TextEditingController();
  final _deviceColor = TextEditingController();
  final _imei1 = TextEditingController();
  final _imei2 = TextEditingController();
  final _notes = TextEditingController();

  // Financial Payout Controllers (For Buy Old Device)
  final _total = TextEditingController(text: '0');
  final _cash = TextEditingController(text: '0');
  final _online = TextEditingController(text: '0');

  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _total.addListener(_onAmountChanged);
    _cash.addListener(_onAmountChanged);
    _online.addListener(_onAmountChanged);
  }

  void _onAmountChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _total.removeListener(_onAmountChanged);
    _cash.removeListener(_onAmountChanged);
    _online.removeListener(_onAmountChanged);
    _customerName.dispose();
    _customerPhone.dispose();
    _customerAddress.dispose();
    _workingStatus.dispose();
    _idNumber.dispose();
    _deviceModel.dispose();
    _deviceColor.dispose();
    _imei1.dispose();
    _imei2.dispose();
    _notes.dispose();
    _total.dispose();
    _cash.dispose();
    _online.dispose();
    super.dispose();
  }

  double get _payoutTotal => double.tryParse(_total.text.trim()) ?? 0;

  void _fillAllCash() {
    final t = _payoutTotal;
    if (t <= 0) return;
    setState(() {
      _cash.text = t.toStringAsFixed(2);
      _online.text = '0';
    });
  }

  void _fillAllOnline() {
    final t = _payoutTotal;
    if (t <= 0) return;
    setState(() {
      _cash.text = '0';
      _online.text = t.toStringAsFixed(2);
    });
  }

  // Pick Customer Image (Camera or Gallery)
  Future<void> _pickCustomerPhoto(ImageSource source) async {
    FocusScope.of(context).unfocus();
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _customerPhotoPath = picked.path;
        });
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick customer photo: $e');
    }
  }

  // Pick ID Proof Image (Camera or Gallery)
  Future<void> _pickIdProofPhoto(ImageSource source) async {
    FocusScope.of(context).unfocus();
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _idProofPhotoPath = picked.path;
        });
      }
    } catch (e) {
      _showErrorSnackBar('Failed to pick ID proof photo: $e');
    }
  }

  // Pick Device Image (Camera or Gallery)
  Future<void> _pickDevicePhoto(ImageSource source) async {
    FocusScope.of(context).unfocus();
    if (_deviceImagePaths.length >= 5) {
      _showErrorSnackBar('You can upload up to 5 device images only.');
      return;
    }
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _deviceImagePaths.add(picked.path);
        });
      }
    } catch (e) {
      _showErrorSnackBar('Failed to take device photo: $e');
    }
  }

  void _removeDevicePhoto(int index) {
    setState(() {
      _deviceImagePaths.removeAt(index);
    });
  }

  void _showErrorSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppTheme.expense,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // Image Source Bottom Sheet selector
  void _showImageSelectorSheet({required Function(ImageSource) onSelected, required String title}) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        final t = Theme.of(ctx).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: t.titleMedium?.copyWith(fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          Navigator.pop(ctx);
                          onSelected(ImageSource.camera);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: PremiumSurface(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.camera_alt_rounded, color: AppTheme.accent, size: 36),
                              const SizedBox(height: 10),
                              Text('Use Camera', style: t.labelLarge?.copyWith(color: AppTheme.accentDeep)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          Navigator.pop(ctx);
                          onSelected(ImageSource.gallery);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: PremiumSurface(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.photo_library_rounded, color: AppTheme.accent, size: 36),
                              const SizedBox(height: 10),
                              Text('Browse Gallery', style: t.labelLarge?.copyWith(color: AppTheme.accentDeep)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _renderFileOrPlaceholder(String? path) {
    if (path == null) {
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [AppTheme.accent.withValues(alpha: 0.12), AppTheme.accentDeep.withValues(alpha: 0.05)],
          ),
        ),
        child: Icon(Icons.person_rounded, color: AppTheme.accentDeep.withValues(alpha: 0.4), size: 64),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(60),
      child: kIsWeb
          ? Image.network(path, fit: BoxFit.cover, width: 120, height: 120)
          : Image.file(File(path), fit: BoxFit.cover, width: 120, height: 120),
    );
  }

  Widget _renderDeviceThumbnail(String path, int index) {
    return Stack(
      children: [
        Container(
          width: 80,
          height: 80,
          margin: const EdgeInsets.only(right: 12, top: 4, bottom: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.cardBorderLite, width: 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: kIsWeb
                ? Image.network(path, fit: BoxFit.cover)
                : Image.file(File(path), fit: BoxFit.cover),
          ),
        ),
        Positioned(
          right: 6,
          top: 0,
          child: GestureDetector(
            onTap: () => _removeDevicePhoto(index),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: AppTheme.expense,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 12),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _submitExchange() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final total = double.tryParse(_total.text) ?? 0.0;
    final cash = double.tryParse(_cash.text) ?? 0.0;
    final online = double.tryParse(_online.text) ?? 0.0;

    if (_exchangeType == 'Buy Old Device') {
      if ((cash + online) != total) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cash + online must equal ${formatMoney(total)}'),
            backgroundColor: AppTheme.expense,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    final record = ExchangeRecord(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      at: DateTime.now(),
      type: _exchangeType,
      customerName: _customerName.text.trim(),
      customerPhone: _customerPhone.text.trim(),
      customerAddress: _customerAddress.text.trim(),
      customerPhotoPath: _customerPhotoPath,
      idProofPhotoPath: _idProofPhotoPath, // Added
      workingStatusPlace: _workingStatus.text.trim(),
      idProofType: _idProofType,
      idProofNumber: _idNumber.text.trim(),
      deviceModel: _deviceModel.text.trim(),
      deviceColor: _deviceColor.text.trim(),
      imei1: _imei1.text.trim(),
      imei2: _imei2.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      deviceImagePaths: List<String>.from(_deviceImagePaths),
      paidCash: _exchangeType == 'Exchange' ? 0.0 : cash,
      paidOnline: _exchangeType == 'Exchange' ? 0.0 : online,
      totalValue: total, // Added
    );

    // Save to store
    await context.read<ShopStore>().addExchange(record);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _exchangeType == 'Exchange'
                    ? 'Exchange recorded successfully!'
                    : 'Buyback recorded as Expense · ${formatMoney(cash + online)}',
              ),
            ),
          ],
        ),
        backgroundColor: AppTheme.profit,
        behavior: SnackBarBehavior.floating,
      ),
    );

    // Reset fields immediately so form is clean
    _customerName.clear();
    _customerPhone.clear();
    _customerAddress.clear();
    _workingStatus.clear();
    _idNumber.clear();
    _deviceModel.clear();
    _deviceColor.clear();
    _imei1.clear();
    _imei2.clear();
    _notes.clear();
    _total.text = '0';
    _cash.text = '0';
    _online.text = '0';
    setState(() {
      _customerPhotoPath = null;
      _idProofPhotoPath = null; // Added
      _deviceImagePaths.clear();
    });

    // Directly present the gorgeous premium preview and PDF download options
    await showPremiumExchangeInvoiceSheet(context, record);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 850;

    return LayoutBuilder(
      builder: (context, constraints) {
        final pad = EdgeInsets.fromLTRB(
          constraints.maxWidth >= 900 ? 24 : 16,
          8,
          constraints.maxWidth >= 900 ? 24 : 16,
          20,
        );

        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: Padding(
              padding: pad,
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    // Segmented exchange type selector at top
                    _buildExchangeTypeToggle(),
                    const SizedBox(height: 16),

                    // Main sections
                    isDesktop
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: _buildCustomerCard(t)),
                              const SizedBox(width: 16),
                              Expanded(child: _buildDeviceCard(t)),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildCustomerCard(t),
                              const SizedBox(height: 16),
                              _buildDeviceCard(t),
                            ],
                          ),

                    const SizedBox(height: 16),

                    // Financial Section (Always visible so Total Buyback is accessible in both types)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _buildFinancialCard(t),
                    ),

                    // Save Button
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: _submitExchange,
                        icon: const Icon(Icons.check_rounded, size: 20),
                        label: Text(
                          _exchangeType == 'Exchange' ? 'Submit Exchange' : 'Save Payout & Buyback',
                        ),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                          backgroundColor: AppTheme.accentDeep,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Premium Pill Switcher at top
  Widget _buildExchangeTypeToggle() {
    return Center(
      child: Container(
        height: 52,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppTheme.cardBorderLite.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: AppTheme.cardBorderLite.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildTogglePill('Exchange', Icons.swap_horiz_rounded),
            _buildTogglePill('Buy Old Device', Icons.shopping_basket_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildTogglePill(String value, IconData icon) {
    final active = _exchangeType == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          _exchangeType = value;
        });
      },
      child: AnimatedContainer(
        duration: AppMotion.fast,
        curve: AppMotion.standard,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: active
              ? const LinearGradient(
                  colors: [AppTheme.accent, AppTheme.accentDeep],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          boxShadow: active
              ? [
                  BoxShadow(
                    color: AppTheme.accent.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, color: active ? Colors.white : AppTheme.textSecondaryLight, size: 18),
            const SizedBox(width: 8),
            Text(
              value,
              style: TextStyle(
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: active ? Colors.white : AppTheme.textSecondaryLight,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Customer Card Widget
  Widget _buildCustomerCard(TextTheme t) {
    return PremiumSurface(
      padding: const EdgeInsets.all(20),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section header with avatar
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Customer Profile', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                    Text('Identify the device seller', style: t.bodySmall),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => _showImageSelectorSheet(
                  title: 'Upload Customer Photo',
                  onSelected: _pickCustomerPhoto,
                ),
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 76,
                      height: 76,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.accent, width: 2),
                      ),
                      child: _renderFileOrPlaceholder(_customerPhotoPath),
                    ),
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: AppTheme.accentDeep,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add_a_photo_rounded, color: Colors.white, size: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),

          // Customer inputs
          TextFormField(
            controller: _customerName,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Customer Name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _customerPhone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Phone is required';
              if (v.trim().length < 9) return 'Enter a valid phone number';
              return null;
            },
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _customerAddress,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Address',
              prefixIcon: Icon(Icons.map_outlined),
              alignLabelWithHint: true,
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Address is required' : null,
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _workingStatus,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Working Status & Place',
              prefixIcon: Icon(Icons.work_outline_rounded),
              hintText: 'e.g. Accountant at Metro Office',
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter working status & place' : null,
          ),
          const SizedBox(height: 16),

          // ID Proof section
          Text('Identity Verification', style: t.labelLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),

          DropdownButtonFormField<String>(
            initialValue: _idProofType,
            decoration: const InputDecoration(
              labelText: 'ID Proof Document Type',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
            items: _idProofOptions.map((opt) {
              return DropdownMenuItem(value: opt, child: Text(opt));
            }).toList(),
            onChanged: (val) {
              if (val != null) setState(() => _idProofType = val);
            },
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _idNumber,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: '$_idProofType Number',
              prefixIcon: const Icon(Icons.credit_card_outlined),
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'ID Number is required' : null,
          ),
          const SizedBox(height: 16),
          _buildIdProofPicker(t),
        ],
      ),
    );
  }

  // Device Details Card Widget
  Widget _buildDeviceCard(TextTheme t) {
    return PremiumSurface(
      padding: const EdgeInsets.all(20),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Device Description', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
              Text('Enter handset specifications', style: t.bodySmall),
            ],
          ),
          const Divider(height: 24),

          TextFormField(
            controller: _deviceModel,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Device Model',
              prefixIcon: Icon(Icons.phone_iphone_rounded),
              hintText: 'e.g. iPhone 15 Pro Max',
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Device model is required' : null,
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _deviceColor,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Device Color',
              prefixIcon: Icon(Icons.palette_outlined),
              hintText: 'e.g. Natural Titanium',
            ),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Device color is required' : null,
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _imei1,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'IMEI Number 1',
              prefixIcon: Icon(Icons.fingerprint_rounded),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'IMEI 1 is required';
              if (v.trim().length < 14) return 'IMEI must be 14-16 digits';
              return null;
            },
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _imei2,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'IMEI Number 2',
              prefixIcon: Icon(Icons.fingerprint_rounded),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'IMEI 2 is required';
              if (v.trim().length < 14) return 'IMEI must be 14-16 digits';
              return null;
            },
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _notes,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Additional Notes (Optional)',
              prefixIcon: Icon(Icons.sticky_note_2_outlined),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),

          // Device Images Grid (up to 5 images)
          Text(
            'Verification Photos (${_deviceImagePaths.length}/5)',
            style: t.labelLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Dotted Plus Button to pick device images
                if (_deviceImagePaths.length < 5)
                  GestureDetector(
                    onTap: () => _showImageSelectorSheet(
                      title: 'Upload Device Verification Photo',
                      onSelected: _pickDevicePhoto,
                    ),
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: AppTheme.accent.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppTheme.accent.withValues(alpha: 0.35),
                          width: 1.5,
                          style: BorderStyle.solid,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo_outlined, color: AppTheme.accent, size: 24),
                          const SizedBox(height: 4),
                          Text('Add', style: t.bodySmall?.copyWith(color: AppTheme.accent, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(width: 4),

                // Map existing images
                ..._deviceImagePaths.asMap().entries.map((entry) {
                  return _renderDeviceThumbnail(entry.value, entry.key);
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Financial payout card (visible for Buy Old Device)
  Widget _buildFinancialCard(TextTheme t) {
    final cash = double.tryParse(_cash.text) ?? 0.0;
    final online = double.tryParse(_online.text) ?? 0.0;
    final total = double.tryParse(_total.text) ?? 0.0;
    final allocated = cash + online;
    final remaining = total - allocated;

    final bool isMatched = total > 0 && remaining == 0;

    return PremiumSurface(
      padding: const EdgeInsets.all(20),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.payments_rounded, color: AppTheme.accent, size: 24),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Payout Split', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
                  Text(
                    _exchangeType == 'Exchange'
                        ? 'Set the trade-in value of the old device'
                        : 'Set the total payout value and split payment',
                    style: t.bodySmall,
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 24),

          // Total Value field (Always visible)
          TextFormField(
            controller: _total,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            decoration: const InputDecoration(
              labelText: 'Total Buyback Value (₹)',
              prefixIcon: Icon(Icons.receipt_long_outlined),
            ),
            validator: (v) {
              final n = double.tryParse(v ?? '');
              if (n == null || n <= 0) return 'Enter a valid positive amount';
              return null;
            },
          ),

          // Split inputs are animated inside when Buy Old Device is selected
          AnimatedSize(
            duration: AppMotion.medium,
            curve: AppMotion.standard,
            alignment: Alignment.topCenter,
            child: _exchangeType == 'Buy Old Device'
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 16),
                      // Split Cash and Online
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _cash,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                              decoration: const InputDecoration(
                                labelText: 'Paid by Cash (₹)',
                                prefixIcon: Icon(Icons.money_rounded),
                              ),
                              validator: (v) {
                                if (_exchangeType == 'Buy Old Device') {
                                  final n = double.tryParse(v ?? '');
                                  if (n == null || n < 0) return 'Invalid amount';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _online,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                              decoration: const InputDecoration(
                                labelText: 'Paid Online (₹)',
                                prefixIcon: Icon(Icons.wifi_tethering_rounded),
                              ),
                              validator: (v) {
                                if (_exchangeType == 'Buy Old Device') {
                                  final n = double.tryParse(v ?? '');
                                  if (n == null || n < 0) return 'Invalid amount';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Quick fill chips
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: total > 0 ? _fillAllCash : null,
                            icon: const Icon(Icons.payments_rounded, size: 18),
                            label: const Text('All cash'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.accentDeep,
                              side: const BorderSide(color: AppTheme.cardBorderLite, width: 1),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: total > 0 ? _fillAllOnline : null,
                            icon: const Icon(Icons.wifi_tethering_rounded, size: 18),
                            label: const Text('All online'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.accentDeep,
                              side: const BorderSide(color: AppTheme.cardBorderLite, width: 1),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Match / Status Indicator Banner
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isMatched
                                ? [AppTheme.profit.withValues(alpha: 0.12), AppTheme.profit.withValues(alpha: 0.02)]
                                : total > 0
                                    ? [AppTheme.expense.withValues(alpha: 0.1), AppTheme.card]
                                    : [AppTheme.accent.withValues(alpha: 0.05), AppTheme.card],
                          ),
                          border: Border.all(
                            color: isMatched
                                ? AppTheme.profit.withValues(alpha: 0.3)
                                : total > 0
                                    ? AppTheme.expense.withValues(alpha: 0.25)
                                    : AppTheme.cardBorderLite,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isMatched
                                  ? Icons.check_circle_rounded
                                  : total > 0
                                      ? Icons.warning_amber_rounded
                                      : Icons.account_balance_wallet_outlined,
                              color: isMatched
                                  ? AppTheme.profit
                                  : total > 0
                                      ? AppTheme.expense
                                      : AppTheme.accentDeep,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                isMatched
                                    ? 'Allocation Fully Split'
                                    : total > 0
                                        ? remaining > 0
                                            ? 'Remaining to Split: ${formatMoney(remaining)}'
                                            : 'Over-allocated by: ${formatMoney(-remaining)}'
                                        : 'Set Total to Split Payout',
                                style: t.labelLarge?.copyWith(
                                  color: isMatched
                                      ? AppTheme.profit
                                      : total > 0
                                          ? AppTheme.expense
                                          : AppTheme.textSecondaryLight,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              formatMoney(total),
                              style: t.titleMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.4,
                                color: isMatched
                                    ? AppTheme.profit
                                    : total > 0
                                        ? AppTheme.expense
                                        : AppTheme.textPrimaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildIdProofPicker(TextTheme t) {
    if (_idProofPhotoPath == null) {
      return GestureDetector(
        onTap: () => _showImageSelectorSheet(
          title: 'Upload $_idProofType Document Photo',
          onSelected: _pickIdProofPhoto,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            color: AppTheme.accent.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: AppTheme.accent.withValues(alpha: 0.35),
              width: 1.5,
              style: BorderStyle.solid,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_a_photo_outlined, color: AppTheme.accent, size: 24),
              const SizedBox(width: 12),
              Text(
                'Upload $_idProofType Photo',
                style: t.labelLarge?.copyWith(
                  color: AppTheme.accentDeep,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Stack(
      children: [
        Container(
          width: double.infinity,
          height: 180,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.cardBorderLite, width: 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: kIsWeb
                ? Image.network(_idProofPhotoPath!, fit: BoxFit.cover)
                : Image.file(File(_idProofPhotoPath!), fit: BoxFit.cover),
          ),
        ),
        Positioned(
          right: 12,
          top: 12,
          child: GestureDetector(
            onTap: () {
              setState(() {
                _idProofPhotoPath = null;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: AppTheme.expense,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 16),
            ),
          ),
        ),
      ],
    );
  }
}

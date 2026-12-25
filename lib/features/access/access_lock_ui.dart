import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/widgets/language_toggle.dart';
import '../../core/widgets/theme_toggle.dart';
import '../../core/services/backend_api.dart';

/// Freshman Communicative English I is the only free practice course.
bool isPracticeAccessFree({required String category, required String subject}) {
  return category.trim().toLowerCase() == 'freshman' &&
      subject.trim().toLowerCase() == 'communicative english language skills';
}

/// Reusable entry point for content that requires payment approval.
///
/// This widget only presents the paywall UI. Call [showAccessRequestSheet]
/// from other layouts when a compact lock card is not appropriate.
class AccessLockCard extends StatelessWidget {
  const AccessLockCard({
    required this.title,
    this.description = 'Send your payment receipt to request access.',
    this.amount = '250 ETB',
    this.cbeAccount = '',
    this.telebirrAccount = '',
    this.isAmharic = false,
    this.onLanguageChanged,
    this.onPickScreenshot,
    this.onSubmit,
    super.key,
  });

  final String title;
  final String description;
  final String amount;
  final String cbeAccount;
  final String telebirrAccount;
  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final Future<String?> Function(BuildContext context)? onPickScreenshot;
  final Future<void> Function(AccessPaymentRequest request)? onSubmit;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => showAccessRequestSheet(
          context,
          title: title,
          amount: amount,
          cbeAccount: cbeAccount,
          telebirrAccount: telebirrAccount,
          isAmharic: isAmharic,
          onLanguageChanged: onLanguageChanged,
          onPickScreenshot: onPickScreenshot,
          onSubmit: onSubmit,
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.lock_rounded, color: colors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

/// Data contract for wiring the payment request UI to a backend later.
class AccessPaymentRequest {
  const AccessPaymentRequest({
    required this.contentTitle,
    required this.paymentMethod,
    required this.idempotencyKey,
    required this.screenshotName,
    required this.reference,
    this.screenshotBytes,
  });

  final String contentTitle;
  final String paymentMethod;
  final String idempotencyKey;
  final String reference;
  final String? screenshotName;
  final Uint8List? screenshotBytes;
}

Future<void> showAccessRequestSheet(
  BuildContext context, {
  required String title,
  String amount = '250 ETB',
  String cbeAccount = '',
  String telebirrAccount = '',
  bool isAmharic = false,
  ValueChanged<bool>? onLanguageChanged,
  Future<String?> Function(BuildContext context)? onPickScreenshot,
  Future<void> Function(AccessPaymentRequest request)? onSubmit,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: _AccessRequestSheet(
          title: title,
          amount: amount,
          cbeAccount: cbeAccount,
          telebirrAccount: telebirrAccount,
          isAmharic: isAmharic,
          onLanguageChanged: onLanguageChanged,
          onPickScreenshot: onPickScreenshot,
          onSubmit: onSubmit,
        ),
      ),
    ),
  );
}

class _AccessRequestSheet extends StatefulWidget {
  const _AccessRequestSheet({
    required this.title,
    required this.amount,
    required this.cbeAccount,
    required this.telebirrAccount,
    required this.isAmharic,
    this.onLanguageChanged,
    this.onPickScreenshot,
    this.onSubmit,
  });

  final String title;
  final String amount;
  final String cbeAccount;
  final String telebirrAccount;
  final bool isAmharic;
  final ValueChanged<bool>? onLanguageChanged;
  final Future<String?> Function(BuildContext context)? onPickScreenshot;
  final Future<void> Function(AccessPaymentRequest request)? onSubmit;

  @override
  State<_AccessRequestSheet> createState() => _AccessRequestSheetState();
}

class _AccessRequestSheetState extends State<_AccessRequestSheet> {
  static const _paymentConfigCacheKey = 'eduethiopia_payment_config_v1';
  static Map<String, dynamic>? _memoryCachedPlans;

  late bool _isAmharic = widget.isAmharic;
  String _method = '';
  String? _screenshotName;
  Uint8List? _screenshotBytes;
  bool _busy = false;
  bool _submitted = false;
  int? _planId;
  final String _idempotencyKey = List.generate(
    32,
    (_) => Random.secure().nextInt(16).toRadixString(16),
  ).join();
  String _cbeInstructions = '';
  String _telebirrInstructions = '';
  List<Map<String, String>> _availablePaymentMethods = const [];
  String _amountText = '';
  String? _requestId;
  List<Map<String, dynamic>> _requestHistory = const [];
  final _referenceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _cbeInstructions = widget.cbeAccount;
    _telebirrInstructions = widget.telebirrAccount;
    _amountText =
        (widget.amount.isEmpty || widget.amount == 'Loading price…')
        ? '250 ETB'
        : widget.amount;
    if (_memoryCachedPlans != null) {
      _applyPlansResponse(_memoryCachedPlans!);
    } else {
      _applyOfflineFallbackMethods();
    }
    _loadPaymentConfiguration();
  }

  void _applyOfflineFallbackMethods() {
    _availablePaymentMethods = [
      if (_cbeInstructions.isNotEmpty)
        {'method': 'CBE', 'details': _cbeInstructions, 'recipient': ''}
      else
        const {'method': 'CBE', 'details': '', 'recipient': ''},
      if (_telebirrInstructions.isNotEmpty)
        {
          'method': 'Telebirr',
          'details': _telebirrInstructions,
          'recipient': '',
        }
      else
        const {'method': 'Telebirr', 'details': '', 'recipient': ''},
    ];
    if (_method.isEmpty) _method = 'CBE';
  }

  void _applyPlansResponse(Map<String, dynamic> response) {
    final payment = Map<String, dynamic>.from(
      response['payment_instructions'] as Map? ?? const {},
    );
    final cbe = (payment['cbe_instructions'] as String? ?? '').trim();
    final telebirr = (payment['telebirr_instructions'] as String? ?? '').trim();
    if (cbe.isNotEmpty) _cbeInstructions = cbe;
    if (telebirr.isNotEmpty) _telebirrInstructions = telebirr;

    final rawMethods = response['payment_methods'] as List? ?? const [];
    final methods = rawMethods
        .whereType<Map>()
        .map((raw) {
          final item = Map<String, dynamic>.from(raw);
          final method = (item['method'] as String? ?? '').trim();
          final holder = (item['account_holder'] as String? ?? '').trim();
          final identifier =
              (item['account_identifier'] as String? ?? '').trim();
          final fallbackRaw = method == 'CBE'
              ? _cbeInstructions
              : method == 'Telebirr'
              ? _telebirrInstructions
              : '';
          final extractedDigits = RegExp(
            r'\b\d{6,}\b',
          ).firstMatch(fallbackRaw)?.group(0);
          final accountNumber = identifier.isNotEmpty
              ? identifier
              : (extractedDigits ?? fallbackRaw);
          return <String, String>{
            'method': method,
            'details': accountNumber,
            'recipient': holder,
          };
        })
        .where((item) => item['method']!.isNotEmpty)
        .toList();
    final available = (response['plans'] as List? ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    final plan = available
        .where(
          (item) =>
              item['slug'] == 'all-platform' || item['slug'] == 'all-content',
        )
        .firstOrNull;
    _planId = plan?['id'] as int?;
    _amountText = '250 ETB';
    if (methods.isNotEmpty) {
      _availablePaymentMethods = methods;
      if (!methods.any((item) => item['method'] == _method)) {
        _method = methods.first['method']!;
      }
    }
  }

  Future<void> _loadPaymentConfiguration() async {
    if (_memoryCachedPlans == null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final cachedJson = prefs.getString(_paymentConfigCacheKey);
        if (cachedJson != null && cachedJson.isNotEmpty) {
          final decoded = jsonDecode(cachedJson);
          if (decoded is Map<String, dynamic>) {
            _memoryCachedPlans = decoded;
            if (mounted) {
              setState(() => _applyPlansResponse(decoded));
            }
          }
        }
      } catch (_) {}
    }

    try {
      final response = await BackendApi.instance.plans();
      _memoryCachedPlans = response;
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_paymentConfigCacheKey, jsonEncode(response));
      } catch (_) {}
      if (!mounted) return;
      setState(() => _applyPlansResponse(response));
    } catch (_) {
      // Offline: keep cached or fallback values without blocking the UI.
    }
  }

  String _t(String english, String amharic) => _isAmharic ? amharic : english;

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _chooseScreenshot() async {
    final picker = widget.onPickScreenshot;
    if (picker != null) {
      final name = await picker(context);
      if (mounted && name != null) {
        setState(() {
          _screenshotName = name;
          _screenshotBytes = null;
        });
      }
      return;
    }

    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
      );
      if (!mounted || file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _screenshotName = file.name;
        _screenshotBytes = bytes;
      });
    } catch (_) {
      if (mounted) _showMessage('Could not open the image picker. Try again.');
    }
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_method.isEmpty) {
      _showMessage(
        _t('Choose CBE or Telebirr first.', 'እባክዎ CBE ወይም Telebirr ይምረጡ።'),
      );
      return;
    }
    if (_screenshotName == null || _screenshotBytes == null) {
      _showMessage(
        _t('Choose a receipt image to submit.', 'እባክዎ የክፍያ ደረሰኝ ምስል ይምረጡ።'),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      if (widget.onSubmit == null && _planId == null) {
        final response = await BackendApi.instance.plans();
        _memoryCachedPlans = response;
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_paymentConfigCacheKey, jsonEncode(response));
        } catch (_) {}
        if (mounted) {
          setState(() => _applyPlansResponse(response));
        }
        if (_planId == null) {
          if (mounted) {
            setState(() => _busy = false);
            _showMessage(
              _t(
                'Connect to the internet to upload your payment receipt.',
                'የክፍያ ደረሰኝ ለመላክ እባክዎ ከኢንተርኔት ጋር ይገናኙ።',
              ),
            );
          }
          return;
        }
      }
      final paymentRequest = AccessPaymentRequest(
        contentTitle: widget.title,
        paymentMethod: _method,
        reference: _referenceController.text.trim(),
        idempotencyKey: _idempotencyKey,
        screenshotName: _screenshotName,
        screenshotBytes: _screenshotBytes,
      );
      if (widget.onSubmit != null) {
        await widget.onSubmit!.call(paymentRequest);
      } else {
        final response = await BackendApi.instance.submitPayment(
          planId: _planId!,
          method: _method,
          reference: _referenceController.text.trim(),
          idempotencyKey: _idempotencyKey,
          fileName: _screenshotName!,
          bytes: _screenshotBytes!,
        );
        _requestId = response['id'] as String?;
      }
      try {
        _requestHistory = await BackendApi.instance.paymentRequests();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _busy = false;
        _submitted = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showMessage(
        _t(
          'Could not upload receipt. Check your internet connection and try again.',
          'ደረሰኙን መላክ አልተቻለም። የኢንተርኔት ግንኙነትዎን አረጋግጠው እንደገና ይሞክሩ።',
        ),
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _copyToClipboard(String value, String message) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (mounted) _showMessage(message);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 14),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/edu_ethiopia_logo.jpg',
                    width: 42,
                    height: 42,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 42,
                      height: 42,
                      color: colors.primaryContainer,
                      child: Icon(Icons.school_rounded, color: colors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    'Edu Ethiopia',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                ThemeToggle(isAmharic: _isAmharic),
                LanguageToggle(
                  isAmharic: _isAmharic,
                  compact: true,
                  onChanged: (value) {
                    setState(() => _isAmharic = value);
                    widget.onLanguageChanged?.call(value);
                  },
                ),
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  tooltip: _t('Close', 'ዝጋ'),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              children: [
                _PriceCard(amount: _amountText, isAmharic: _isAmharic),
                const SizedBox(height: 20),
                _IncludedBenefits(isAmharic: _isAmharic),
                const SizedBox(height: 24),
                _PaymentSubmissionPanel(
                  availableMethods: _availablePaymentMethods,
                  cbeAccount: _cbeInstructions,
                  telebirrAccount: _telebirrInstructions,
                  paymentMethod: _method,
                  screenshotName: _screenshotName,
                  referenceController: _referenceController,
                  submittedMessage: _t(
                    'Request submitted for review${_requestId == null ? '' : ' · ${_requestId!}'}. Your access stays pending until approval.',
                    'ጥያቄው ለግምገማ ተልኳል። እስኪጸድቅ ድረስ ይዘቱ ዝግ ይቆያል።',
                  ),
                  isAmharic: _isAmharic,
                  submitted: _submitted,
                  onMethodSelected: (method) =>
                      setState(() => _method = method),
                  onCopyAccount: (method, account) {
                    if (account.trim().isEmpty) return;
                    _copyToClipboard(
                      account.trim(),
                      method == 'CBE'
                          ? _t(
                              'CBE account number copied',
                              'የCBE ሂሳብ ቁጥር ተቀድቷል',
                            )
                          : _t(
                              'Telebirr phone number copied',
                              'የTelebirr ስልክ ቁጥር ተቀድቷል',
                            ),
                    );
                  },
                  onPickScreenshot: _chooseScreenshot,
                ),
                if (_requestHistory.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _RequestHistoryCard(
                    requests: _requestHistory,
                    isAmharic: _isAmharic,
                    onUpdated: () async {
                      final requests = await BackendApi.instance
                          .paymentRequests();
                      if (mounted) setState(() => _requestHistory = requests);
                    },
                  ),
                ],
              ],
            ),
          ),
          if (!_submitted)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.outlineVariant)),
                boxShadow: [
                  BoxShadow(
                    color: colors.shadow.withValues(alpha: 0.07),
                    blurRadius: 15,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _submit,
                      icon: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.verified_user_rounded),
                      label: Text(_t('Submit', 'ያስገቡ')),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        elevation: 2,
                        shadowColor: colors.primary.withValues(alpha: 0.20),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RequestHistoryCard extends StatelessWidget {
  const _RequestHistoryCard({
    required this.requests,
    required this.isAmharic,
    required this.onUpdated,
  });
  final List<Map<String, dynamic>> requests;
  final bool isAmharic;
  final Future<void> Function() onUpdated;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAmharic ? 'የክፍያ ጥያቄዎች' : 'Your payment requests',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ...requests.take(5).map((request) {
              final state = (request['status'] as String? ?? 'pending')
                  .replaceAll('_', ' ');
              final created = DateTime.tryParse(
                request['created_at'] as String? ?? '',
              )?.toLocal();
              final date = created == null
                  ? ''
                  : '${created.year}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')}';
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      request['plan'] as String? ?? 'Study access',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '$date${request['reason'] == null ? '' : ' · ${request['reason']}'}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      state.toUpperCase(),
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        color: state == 'approved'
                            ? colors.primary
                            : state == 'rejected'
                            ? colors.error
                            : colors.tertiary,
                      ),
                    ),
                  ),
                  if (request['status'] == 'needs_info')
                    _NeedsInfoResubmission(
                      request: request,
                      isAmharic: isAmharic,
                      onUpdated: onUpdated,
                    ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _NeedsInfoResubmission extends StatefulWidget {
  const _NeedsInfoResubmission({
    required this.request,
    required this.isAmharic,
    required this.onUpdated,
  });
  final Map<String, dynamic> request;
  final bool isAmharic;
  final Future<void> Function() onUpdated;

  @override
  State<_NeedsInfoResubmission> createState() => _NeedsInfoResubmissionState();
}

class _NeedsInfoResubmissionState extends State<_NeedsInfoResubmission> {
  late final TextEditingController _reference = TextEditingController(
    text: widget.request['reference'] as String? ?? '',
  );
  String? _fileName;
  Uint8List? _bytes;
  bool _busy = false;
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _chooseReceipt() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _fileName = file.name;
        _bytes = bytes;
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not read the selected receipt.');
      }
    }
  }

  Future<void> _submit() async {
    final requestId = widget.request['id'] as String?;
    if (requestId == null ||
        _reference.text.trim().isEmpty ||
        _fileName == null ||
        _bytes == null) {
      setState(
        () => _error = widget.isAmharic
            ? 'የተሻሻለ የክፍያ ማጣቀሻ እና ደረሰኝ ይምረጡ።'
            : 'Enter the updated reference and choose a replacement receipt.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await BackendApi.instance.resubmitPayment(
        requestId: requestId,
        reference: _reference.text,
        fileName: _fileName!,
        bytes: _bytes!,
      );
      if (mounted) setState(() => _submitted = true);
      try {
        await widget.onUpdated();
      } catch (_) {}
    } on Exception {
      if (mounted) {
        setState(
          () => _error = widget.isAmharic
              ? 'የተሻሻለ ደረሰኙን መላክ አልተቻለም።'
              : 'The replacement receipt could not be submitted. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: _submitted
        ? Text(
            widget.isAmharic
                ? 'የተሻሻለ ደረሰኝ ለግምገማ ተልኳል።'
                : 'Replacement receipt submitted for review.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _reference,
                decoration: InputDecoration(
                  labelText: widget.isAmharic
                      ? 'የክፍያ ማጣቀሻ'
                      : 'Payment reference',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _busy ? null : _chooseReceipt,
                icon: const Icon(Icons.attach_file),
                label: Text(
                  _fileName ??
                      (widget.isAmharic
                          ? 'አዲስ ደረሰኝ ይምረጡ'
                          : 'Choose replacement receipt'),
                ),
              ),
              if (_error != null)
                Semantics(liveRegion: true, child: Text(_error!)),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(
                  _busy
                      ? 'Submitting…'
                      : (widget.isAmharic
                            ? 'እንደገና ይላኩ'
                            : 'Resubmit for review'),
                ),
              ),
            ],
          ),
  );
}

class _PaymentSubmissionPanel extends StatelessWidget {
  const _PaymentSubmissionPanel({
    required this.availableMethods,
    required this.cbeAccount,
    required this.telebirrAccount,
    required this.paymentMethod,
    required this.screenshotName,
    required this.referenceController,
    required this.submittedMessage,
    required this.isAmharic,
    required this.submitted,
    required this.onMethodSelected,
    required this.onCopyAccount,
    required this.onPickScreenshot,
  });

  final List<Map<String, String>> availableMethods;
  final String cbeAccount;
  final String telebirrAccount;
  final String paymentMethod;
  final String? screenshotName;
  final TextEditingController referenceController;
  final String submittedMessage;
  final bool isAmharic;
  final bool submitted;
  final ValueChanged<String> onMethodSelected;
  final void Function(String method, String account) onCopyAccount;
  final VoidCallback onPickScreenshot;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _stepPanelDecoration(colors),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeading(
                number: '01',
                title: isAmharic ? 'የክፍያ መንገድ ይምረጡ' : 'Choose a payment method',
              ),
              const SizedBox(height: 14),
              if (availableMethods.isEmpty)
                Text(isAmharic ? 'የክፍያ ዘዴዎች አሁን አይገኙም' : 'No payment methods are currently available.')
              else
                for (var index = 0; index < availableMethods.length; index++) ...[
                  if (index > 0) const SizedBox(height: 10),
                  _PaymentMethodTile(
                    name: availableMethods[index]['method']!,
                    details: availableMethods[index]['details'] ?? '',
                    recipient: availableMethods[index]['recipient'] ?? '',
                    selected: paymentMethod == availableMethods[index]['method'],
                    isAmharic: isAmharic,
                    onTap: () => onMethodSelected(availableMethods[index]['method']!),
                    onCopy: () => onCopyAccount(
                      availableMethods[index]['method']!,
                      availableMethods[index]['details'] ?? '',
                    ),
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _stepPanelDecoration(colors),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeading(
                number: '02',
                title: isAmharic
                    ? 'የክፍያ ማረጋገጫ ምስል ያክሉ'
                    : 'Add your payment screenshot',
              ),
              const SizedBox(height: 13),
              TextField(
                controller: referenceController,
                enabled: !submitted,
                decoration: InputDecoration(
                  labelText: isAmharic
                      ? 'የግብይት ማጣቀሻ ቁጥር (ካለ)'
                      : 'Transaction/reference number (optional)',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 13),
              _ScreenshotPickerTile(
                screenshotName: screenshotName,
                onTap: submitted ? null : onPickScreenshot,
                isAmharic: isAmharic,
              ),
              if (submitted) ...[
                const SizedBox(height: 13),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: colors.tertiaryContainer,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: colors.onTertiaryContainer,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          submittedMessage,
                          style: TextStyle(
                            color: colors.onTertiaryContainer,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

BoxDecoration _stepPanelDecoration(ColorScheme colors) {
  return BoxDecoration(
    color: colors.surfaceContainerLow,
    borderRadius: BorderRadius.circular(22),
    border: Border.all(color: colors.outlineVariant),
    boxShadow: [
      BoxShadow(
        color: colors.shadow.withValues(alpha: 0.055),
        blurRadius: 13,
        offset: const Offset(0, 5),
      ),
    ],
  );
}

class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile({
    required this.name,
    required this.details,
    required this.recipient,
    required this.selected,
    required this.isAmharic,
    required this.onTap,
    required this.onCopy,
  });

  final String name;
  final String details;
  final String recipient;
  final bool selected;
  final bool isAmharic;
  final VoidCallback onTap;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selectedAccent = colors.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark
          ? Color.alphaBlend(
              (selected ? const Color(0xFF8CB8C9) : const Color(0xFF718293))
                  .withValues(alpha: selected ? 0.32 : 0.22),
              colors.surfaceContainerLowest,
            )
          : Color.alphaBlend(
              selectedAccent.withValues(alpha: selected ? 0.11 : 0.035),
              colors.surfaceContainerLowest,
            ),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark
                  ? (selected
                        ? const Color(0xFF9ABCCC)
                        : const Color(0xFF536270))
                  : selected
                  ? selectedAccent.withValues(alpha: 0.72)
                  : colors.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: selectedAccent.withValues(alpha: selected ? 0.16 : 0.08),
                blurRadius: selected ? 18 : 14,
                offset: Offset(0, selected ? 8 : 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: selectedAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.all(7),
                child: Image.asset(
                  name == 'CBE'
                      ? 'assets/images/cbe_logo.png'
                      : 'assets/images/telebirr_Logo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Icon(
                    name == 'CBE'
                        ? Icons.account_balance_rounded
                        : Icons.phone_android_rounded,
                    color: selectedAccent,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(height: 8),
                      if (recipient.isNotEmpty)
                        Text(
                          recipient,
                          style: TextStyle(
                            color: colors.onSurfaceVariant,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: SelectableText(
                              details.isNotEmpty
                                  ? details
                                  : (isAmharic
                                        ? 'የሂሳብ ቁጥሩን ለማምጣት ከኢንተርኔት ጋር ይገናኙ'
                                        : 'Connect to internet to load account'),
                              style: TextStyle(
                                color: details.isNotEmpty
                                    ? colors.onSurface
                                    : colors.onSurfaceVariant,
                                fontSize: details.isNotEmpty ? 16 : 13,
                                fontWeight: details.isNotEmpty
                                    ? FontWeight.w900
                                    : FontWeight.w600,
                                letterSpacing: details.isNotEmpty ? 0.35 : 0,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: details.isNotEmpty ? onCopy : null,
                            icon: const Icon(Icons.copy_rounded, size: 15),
                            label: Text(isAmharic ? 'ቅዳ' : 'Copy'),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 3),
                child: Icon(
                  selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                  color: selected ? selectedAccent : colors.outline,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.amount, required this.isAmharic});

  final String amount;
  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    final amountParts = amount.trim().split(RegExp(r'\s+'));
    final priceValue = amountParts.first;
    final currency = amountParts.skip(1).join(' ');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColors = isDark
        ? const [Color(0xFF3B4856), Color(0xFF323E4B)]
        : const [Color(0xFFD9EDF3), Color(0xFFCBE5ED)];
    final textColor = isDark
        ? const Color(0xFFF4F8FC)
        : const Color(0xFF203449);
    final accentColor = isDark
        ? const Color(0xFF9AB8C6)
        : const Color(0xFF26748A);
    final chipColor = isDark
        ? const Color(0xFF465563)
        : const Color(0xFFB9DCE6);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: cardColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accentColor.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: isDark ? 0.10 : 0.2),
            blurRadius: 19,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: chipColor,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  color: accentColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  isAmharic ? 'ሁሉንም ይክፈቱ' : 'Unlock everything',
                  style: TextStyle(
                    color: textColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          Text(
            isAmharic
                ? 'የሙሉ ጥቅል ዋጋ · አንድ ጊዜ ክፍያ'
                : 'FULL ACCESS · ONE-TIME PAYMENT',
            style: TextStyle(
              color: isDark ? const Color(0xFFC0CEDB) : const Color(0xFF547085),
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                priceValue,
                style: TextStyle(
                  color: textColor,
                  fontSize: 40,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.4,
                ),
              ),
              if (currency.isNotEmpty) ...[
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: chipColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    currency,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _IncludedBenefits extends StatelessWidget {
  const _IncludedBenefits({required this.isAmharic});

  final bool isAmharic;

  static const _benefits = [
    _BenefitData(
      icon: Icons.translate_rounded,
      title: 'Amharic Notes',
      subtitle: 'Notes in Amharic',
      amharicTitle: 'የአማርኛ ማስታወሻዎች',
      amharicSubtitle: 'በአማርኛ የተዘጋጁ ማስታወሻዎች',
    ),
    _BenefitData(
      icon: Icons.menu_book_rounded,
      title: 'Notes',
      subtitle: 'Course notes and modules',
      amharicTitle: 'ማስታወሻዎች',
      amharicSubtitle: 'የኮርስ ማስታወሻዎች እና ሞጁሎች',
    ),
    _BenefitData(
      icon: Icons.ondemand_video_rounded,
      title: 'Videos',
      subtitle: 'Video lessons',
      amharicTitle: 'ቪዲዮዎች',
      amharicSubtitle: 'የትምህርት ቪዲዮዎች',
    ),
    _BenefitData(
      icon: Icons.quiz_rounded,
      title: 'Practice Quizzes',
      subtitle: 'Questions by subject',
      amharicTitle: 'የልምምድ ፈተናዎች',
      amharicSubtitle: 'በትምህርት የተከፋፈሉ ጥያቄዎች',
      wide: false,
    ),
    _BenefitData(
      icon: Icons.workspace_premium_rounded,
      title: 'COC',
      subtitle: 'COC exam practice',
      amharicTitle: 'COC',
      amharicSubtitle: 'የCOC ፈተና ልምምድ',
    ),
    _BenefitData(
      icon: Icons.assignment_rounded,
      title: 'Mid & Final',
      subtitle: 'Midterm and final exams',
      amharicTitle: 'ሚድ እና ፍጻሜ',
      amharicSubtitle: 'የሚድተርም እና የመጨረሻ ፈተናዎች',
    ),
    _BenefitData(
      icon: Icons.smart_toy_rounded,
      title: 'AI Assistant',
      subtitle: 'Get help while studying',
      amharicTitle: 'የAI ረዳት',
      amharicSubtitle: 'በሚማሩበት ጊዜ እገዛ ያግኙ',
    ),
    _BenefitData(
      icon: Icons.route_rounded,
      title: 'Study Roadmap',
      subtitle: 'Plan and track progress',
      amharicTitle: 'የጥናት መንገድ',
      amharicSubtitle: 'እቅድ ያውጡ እና እድገትዎን ይከታተሉ',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const packageAccent = Color(0xFF5968C5);
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF35414D)
            : Color.alphaBlend(
                packageAccent.withValues(alpha: 0.10),
                colors.surface,
              ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? const Color(0xFF586775)
              : packageAccent.withValues(alpha: 0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? const Color(0xFF101820) : packageAccent)
                .withValues(alpha: isDark ? 0.2 : 0.14),
            blurRadius: 25,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: colors.shadow.withValues(alpha: isDark ? 0.16 : 0.08),
            blurRadius: 9,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.dashboard_customize_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isAmharic ? 'ጥቅሉ ያካትታል' : 'Package includes',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isAmharic ? '3 ዲፓርትመንቶች' : '3 departments',
                  style: TextStyle(
                    color: colors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _DepartmentChip(
                icon: Icons.school_rounded,
                label: isAmharic ? 'ፍሬሽማን' : 'Freshman',
              ),
              _DepartmentChip(
                icon: Icons.engineering_rounded,
                label: isAmharic ? 'ፕሪ-ኢንጂነሪንግ' : 'Pre-Engineering',
              ),
              _DepartmentChip(
                icon: Icons.auto_stories_rounded,
                label: isAmharic ? 'ሌሎች' : 'Others',
              ),
            ],
          ),
          const SizedBox(height: 13),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              LayoutBuilder(
                builder: (context, constraints) {
                  final tileWidth = (constraints.maxWidth - 10) / 2;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final benefit in _benefits)
                        SizedBox(
                          width: benefit.wide
                              ? constraints.maxWidth
                              : tileWidth,
                          child: _BenefitCard(
                            benefit: benefit,
                            isAmharic: isAmharic,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DepartmentChip extends StatelessWidget {
  const _DepartmentChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.primary.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: colors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: colors.onSurface,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _BenefitData {
  const _BenefitData({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.amharicTitle,
    required this.amharicSubtitle,
    this.wide = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String amharicTitle;
  final String amharicSubtitle;
  final bool wide;
}

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({required this.benefit, required this.isAmharic});

  final _BenefitData benefit;
  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = isDark ? const Color(0xFFA5C7D4) : const Color(0xFF477F91);
    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          tint.withValues(alpha: isDark ? 0.06 : 0.19),
          isDark ? const Color(0xFF394653) : colors.surface,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tint.withValues(alpha: isDark ? 0.22 : 0.42)),
        boxShadow: [
          BoxShadow(
            color: tint.withValues(alpha: isDark ? 0.045 : 0.11),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: isDark ? 0.12 : 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(benefit.icon, size: 19, color: tint),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  isAmharic ? benefit.amharicTitle : benefit.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.number, required this.title});

  final String number;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            number,
            style: TextStyle(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ],
    );
  }
}

class _ScreenshotPickerTile extends StatelessWidget {
  const _ScreenshotPickerTile({
    required this.screenshotName,
    required this.onTap,
    required this.isAmharic,
  });

  final String? screenshotName;
  final VoidCallback? onTap;
  final bool isAmharic;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final attached = screenshotName != null;
    const accent = Color(0xFF438A82);
    return Material(
      color: Color.alphaBlend(accent.withValues(alpha: 0.06), colors.surface),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withValues(alpha: 0.3)),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.12),
                blurRadius: 19,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  attached
                      ? Icons.check_rounded
                      : Icons.add_photo_alternate_outlined,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      attached
                          ? screenshotName!
                          : (isAmharic ? 'ምስል ይምረጡ' : 'Choose screenshot'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      attached
                          ? (isAmharic ? 'ደረሰኙ ተያይዟል' : 'Receipt attached')
                          : (isAmharic
                                ? 'የክፍያ ደረሰኝ JPG ወይም PNG'
                                : 'JPG or PNG payment receipt'),
                      style: TextStyle(
                        color: colors.onSurface,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.upload_rounded, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

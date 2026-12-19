import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/payment_method.dart';

IconData paymentIcon(PaymentType t) {
  switch (t) {
    case PaymentType.cash:
      return Icons.payments_outlined;
    case PaymentType.card:
      return Icons.credit_card;
    case PaymentType.wallet:
      return Icons.account_balance_wallet_outlined;
  }
}

/// Bottom sheet with the three payment options. Returns the chosen method,
/// or null if the user dismissed it.
Future<PaymentInfo?> showPaymentPicker(
    BuildContext context, PaymentInfo current) {
  return showModalBottomSheet<PaymentInfo>(
    context: context,
    showDragHandle: true,
    builder: (sheetCtx) {
      Widget option({
        required PaymentType type,
        required String title,
        required String subtitle,
        required Future<void> Function() onTap,
      }) {
        final selected = current.type == type;
        return ListTile(
          leading: Icon(paymentIcon(type)),
          title: Text(title),
          subtitle: Text(subtitle),
          trailing: selected
              ? Icon(Icons.check_circle,
                  color: Theme.of(sheetCtx).colorScheme.primary)
              : const Icon(Icons.chevron_right),
          onTap: onTap,
        );
      }

      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text('Payment method',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            option(
              type: PaymentType.cash,
              title: 'Cash on delivery',
              subtitle: 'Pay when your order arrives',
              onTap: () async => Navigator.pop(sheetCtx, PaymentInfo.cash),
            ),
            option(
              type: PaymentType.card,
              title: 'Credit / debit card',
              subtitle: current.type == PaymentType.card
                  ? current.title
                  : 'Visa, Mastercard',
              onTap: () async {
                final r = await showModalBottomSheet<PaymentInfo>(
                  context: sheetCtx,
                  isScrollControlled: true,
                  builder: (_) => const _CardForm(),
                );
                if (r != null && sheetCtx.mounted) Navigator.pop(sheetCtx, r);
              },
            ),
            option(
              type: PaymentType.wallet,
              title: 'Mobile wallet',
              subtitle: current.type == PaymentType.wallet
                  ? current.title
                  : 'Vodafone Cash, Orange Cash, etc.',
              onTap: () async {
                final r = await showDialog<PaymentInfo>(
                  context: sheetCtx,
                  builder: (_) => const _WalletDialog(),
                );
                if (r != null && sheetCtx.mounted) Navigator.pop(sheetCtx, r);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

// ---------------------------------------------------------------- card form

class _CardForm extends StatefulWidget {
  const _CardForm();

  @override
  State<_CardForm> createState() => _CardFormState();
}

class _CardFormState extends State<_CardForm> {
  final _formKey = GlobalKey<FormState>();
  final _holder = TextEditingController();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();

  @override
  void dispose() {
    _holder.dispose();
    _number.dispose();
    _expiry.dispose();
    _cvv.dispose();
    super.dispose();
  }

  static String _digits(String s) => s.replaceAll(RegExp(r'\D'), '');

  static String _brand(String d) {
    if (d.startsWith('4')) return 'Visa';
    if (d.length >= 2) {
      final two = int.parse(d.substring(0, 2));
      if (two >= 51 && two <= 55) return 'Mastercard';
    }
    if (d.length >= 4) {
      final four = int.parse(d.substring(0, 4));
      if (four >= 2221 && four <= 2720) return 'Mastercard';
    }
    return 'Card';
  }

  static bool _luhn(String d) {
    var sum = 0;
    var alt = false;
    for (var i = d.length - 1; i >= 0; i--) {
      var n = int.parse(d[i]);
      if (alt) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      alt = !alt;
    }
    return sum % 10 == 0;
  }

  String? _validateNumber(String? v) {
    final d = _digits(v ?? '');
    if (d.length < 13 || d.length > 19 || !_luhn(d)) {
      return 'Enter a valid card number';
    }
    return null;
  }

  String? _validateExpiry(String? v) {
    final m = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(v ?? '');
    if (m == null) return 'MM/YY';
    final month = int.parse(m.group(1)!);
    final year = 2000 + int.parse(m.group(2)!);
    if (month < 1 || month > 12) return 'Invalid month';
    // a card is valid through the last day of its expiry month
    if (!DateTime(year, month + 1, 1).isAfter(DateTime.now())) {
      return 'Card expired';
    }
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final d = _digits(_number.text);
    // CVV is validated but deliberately not kept anywhere.
    Navigator.pop(
      context,
      PaymentInfo(
        type: PaymentType.card,
        brand: _brand(d),
        last4: d.substring(d.length - 4),
        holder: _holder.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Card details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextFormField(
                controller: _holder,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                    labelText: 'Name on card', border: OutlineInputBorder()),
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Enter the name on the card'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _number,
                keyboardType: TextInputType.number,
                inputFormatters: [_CardNumberFormatter()],
                decoration: const InputDecoration(
                    labelText: 'Card number',
                    prefixIcon: Icon(Icons.credit_card),
                    border: OutlineInputBorder()),
                validator: _validateNumber,
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _expiry,
                      keyboardType: TextInputType.number,
                      inputFormatters: [_ExpiryFormatter()],
                      decoration: const InputDecoration(
                          labelText: 'Expiry (MM/YY)',
                          border: OutlineInputBorder()),
                      validator: _validateExpiry,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _cvv,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      decoration: const InputDecoration(
                          labelText: 'CVV', border: OutlineInputBorder()),
                      validator: (v) => (v == null ||
                              v.length < 3 ||
                              v.length > 4)
                          ? '3-4 digits'
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Demo checkout: details are checked on your device and only '
                'the last 4 digits are saved with your order.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                    onPressed: _save, child: const Text('Use this card')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var d = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (d.length > 19) d = d.substring(0, 19);
    final buf = StringBuffer();
    for (var i = 0; i < d.length; i++) {
      if (i > 0 && i % 4 == 0) buf.write(' ');
      buf.write(d[i]);
    }
    final text = buf.toString();
    return TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    var d = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (d.length > 4) d = d.substring(0, 4);
    final text = d.length >= 3 ? '${d.substring(0, 2)}/${d.substring(2)}' : d;
    return TextEditingValue(
        text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

// ------------------------------------------------------------- wallet dialog

class _WalletDialog extends StatefulWidget {
  const _WalletDialog();

  @override
  State<_WalletDialog> createState() => _WalletDialogState();
}

class _WalletDialogState extends State<_WalletDialog> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Mobile wallet'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(11),
          ],
          decoration: const InputDecoration(
              labelText: 'Wallet phone number',
              hintText: '01XXXXXXXXX',
              border: OutlineInputBorder()),
          validator: (v) => RegExp(r'^01[0125]\d{8}$').hasMatch(v ?? '')
              ? null
              : 'Enter a valid Egyptian mobile number',
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final p = _phone.text;
            Navigator.pop(
              context,
              PaymentInfo(
                type: PaymentType.wallet,
                phoneMasked: '${p.substring(0, 3)}•••••${p.substring(8)}',
              ),
            );
          },
          child: const Text('Confirm'),
        ),
      ],
    );
  }
}

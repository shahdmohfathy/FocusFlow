enum PaymentType { cash, card, wallet }

/// What the customer picked at checkout.
/// Only safe display data is kept: the full card number and CVV are never stored.
class PaymentInfo {
  final PaymentType type;
  final String brand; // Visa / Mastercard / Card
  final String last4; // last 4 digits of the card
  final String holder; // name on the card
  final String phoneMasked; // e.g. 010•••••678

  const PaymentInfo({
    required this.type,
    this.brand = '',
    this.last4 = '',
    this.holder = '',
    this.phoneMasked = '',
  });

  static const cash = PaymentInfo(type: PaymentType.cash);

  bool get isOnline => type != PaymentType.cash;

  String get title {
    switch (type) {
      case PaymentType.cash:
        return 'Cash on delivery';
      case PaymentType.card:
        return '$brand •••• $last4';
      case PaymentType.wallet:
        return 'Mobile wallet $phoneMasked';
    }
  }

  String get status => isOnline ? 'Paid' : 'Pay on delivery';

  Map<String, dynamic> toMap() => {
        'method': type.name,
        'label': title,
        'status': status,
        if (type == PaymentType.card) ...{
          'brand': brand,
          'last4': last4,
          'holder': holder,
        },
        if (type == PaymentType.wallet) 'phone': phoneMasked,
      };
}

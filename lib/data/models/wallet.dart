import 'json_parsing.dart';

class WalletSummary {
  final int availableKobo;
  final int inEscrowKobo; // money I paid that's held
  final int incomingKobo; // money held for me (mechanic)
  final bool allowTestTopups;
  final int paidOutKobo; // released to my bank (mechanic), when the provider holds the money
  final int spentKobo; // I paid and it was released to mechanics
  const WalletSummary({
    required this.availableKobo,
    required this.inEscrowKobo,
    required this.incomingKobo,
    required this.allowTestTopups,
    this.paidOutKobo = 0,
    this.spentKobo = 0,
  });

  factory WalletSummary.fromMap(Map<String, dynamic> m) => WalletSummary(
        availableKobo: jsonInt(m['available_kobo']),
        inEscrowKobo: jsonInt(m['in_escrow_kobo']),
        incomingKobo: jsonInt(m['incoming_kobo']),
        allowTestTopups: (m['allow_test_topups'] as bool?) ?? false,
      );
}

class WalletTxn {
  final String id;
  final String kind;
  final int amountKobo;
  final String? description;
  final DateTime createdAt;
  const WalletTxn({required this.id, required this.kind, required this.amountKobo, this.description, required this.createdAt});

  factory WalletTxn.fromMap(Map<String, dynamic> m) => WalletTxn(
        id: m['id'] as String,
        kind: m['kind'] as String,
        amountKobo: jsonInt(m['amount_kobo']),
        description: m['description'] as String?,
        createdAt: jsonDate(m['created_at']),
      );
}

class Bank {
  final String name;
  final String code;
  const Bank(this.name, this.code);
}

class PayoutAccount {
  final String bankName;
  final String bankCode;
  final String accountNumber;
  final String? accountName;
  const PayoutAccount({required this.bankName, required this.bankCode, required this.accountNumber, this.accountName});
}

import 'api_client.dart';
import 'session.dart';

class PaymentInfo {
  const PaymentInfo({
    required this.bankName,
    required this.bankAccountNumber,
    required this.bankAccountName,
    required this.ewalletProvider,
    required this.ewalletNumber,
    required this.ewalletAccountName,
  });

  final String bankName;
  final String bankAccountNumber;
  final String bankAccountName;
  final String ewalletProvider;
  final String ewalletNumber;
  final String ewalletAccountName;

  factory PaymentInfo.fromJson(Map<String, dynamic> json) {
    final bank = (json['bank'] as Map?) ?? const {};
    final ewallet = (json['ewallet'] as Map?) ?? const {};
    return PaymentInfo(
      bankName: '${bank['name'] ?? '-'}',
      bankAccountNumber: '${bank['account_number'] ?? '-'}',
      bankAccountName: '${bank['account_name'] ?? '-'}',
      ewalletProvider: '${ewallet['provider'] ?? '-'}',
      ewalletNumber: '${ewallet['number'] ?? '-'}',
      ewalletAccountName: '${ewallet['account_name'] ?? '-'}',
    );
  }

  String instructionFor(String? method) {
    switch (method) {
      case 'transfer':
        return 'Transfer ke rekening $bankName '
            '$bankAccountNumber a.n. $bankAccountName.';
      case 'ewallet':
        return 'Kirim ke $ewalletProvider $ewalletNumber '
            'a.n. $ewalletAccountName.';
      case 'cod':
        return 'Pembayaran dilakukan tunai saat pesanan diterima.';
      default:
        return 'Silakan selesaikan pembayaran sesuai metode yang dipilih.';
    }
  }
}

Future<PaymentInfo?> fetchPaymentInfo(Session session) async {
  try {
    final json = await ApiClient(
      session,
    ).get('/api/orders/payment-info');
    return PaymentInfo.fromJson(json['data'] as Map<String, dynamic>);
  } catch (_) {
    return null;
  }
}

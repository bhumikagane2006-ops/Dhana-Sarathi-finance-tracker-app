enum AccountType { personal, business, merchant, unknown }
enum PaymentMode { upi, card, cash, netBanking }

class TransactionResult {
  final double amount;
  final AccountType accountType;
  final PaymentMode mode;
  final String rawSms;

  TransactionResult({
    required this.amount, 
    required this.accountType, 
    required this.mode, 
    required this.rawSms
  });
}

class SmsEngine {
  TransactionResult processSms(String body) {
    // Default values
    double amount = 0.0;
    AccountType type = AccountType.personal;
    PaymentMode mode = PaymentMode.upi;

    // 1. Extracting Amount (Zero-Jhanjhat logic)
    final amountReg = RegExp(r'(?:Rs\.?|INR)\s*([\d,]+(?:\.\d+)?)');
    final match = amountReg.firstMatch(body);
    if (match != null) {
      amount = double.parse(match.group(1)!.replaceAll(',', ''));
    }

    // 2. Account & Mode Logic
    if (body.contains('VPA') || body.contains('@')) {
      mode = PaymentMode.upi;
      // If it has a VPA and keywords like 'Store' or 'Paytm', it's a merchant
      if (body.toLowerCase().contains('store') || body.contains('.com')) {
        type = AccountType.merchant;
      }
    } else if (body.contains('Visa') || body.contains('Card')) {
      mode = PaymentMode.card;
      type = AccountType.merchant; // Most card swipes are merchants
    }

    return TransactionResult(
      amount: amount, 
      accountType: type, 
      mode: mode, 
      rawSms: body
    );
  }
}
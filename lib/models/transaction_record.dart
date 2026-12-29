class TransactionItemRecord {
  final int? id;
  final String transactionId;
  final String menuId;
  final String name;
  final int price;
  final int qty;

  const TransactionItemRecord({
    this.id,
    required this.transactionId,
    required this.menuId,
    required this.name,
    required this.price,
    required this.qty,
  });

  int get subtotal => price * qty;

  Map<String, Object?> toMap() => {
        'transaction_id': transactionId,
        'menu_id': menuId,
        'name': name,
        'price': price,
        'qty': qty,
      };

  factory TransactionItemRecord.fromMap(Map<String, Object?> map) {
    return TransactionItemRecord(
      id: map['id'] as int?,
      transactionId: map['transaction_id'] as String,
      menuId: map['menu_id'] as String,
      name: map['name'] as String,
      price: (map['price'] as num).toInt(),
      qty: (map['qty'] as num).toInt(),
    );
  }
}

class TransactionRecord {
  final String id;
  final String txNumber;
  final String date;
  final String time;
  final String method;
  final String note;
  final int total;
  final int paid;
  final int changeAmount;
  final int totalItems;
  final List<TransactionItemRecord> items;

  const TransactionRecord({
    required this.id,
    required this.txNumber,
    required this.date,
    required this.time,
    required this.method,
    required this.note,
    required this.total,
    required this.paid,
    required this.changeAmount,
    required this.totalItems,
    required this.items,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'tx_number': txNumber,
        'date': date,
        'time': time,
        'method': method,
        'note': note,
        'total': total,
        'paid': paid,
        'change_amount': changeAmount,
        'total_items': totalItems,
      };

  factory TransactionRecord.fromMap(
    Map<String, Object?> map,
    List<TransactionItemRecord> items,
  ) {
    return TransactionRecord(
      id: map['id'] as String,
      txNumber: map['tx_number'] as String,
      date: map['date'] as String,
      time: map['time'] as String,
      method: map['method'] as String,
      note: (map['note'] as String?) ?? '',
      total: (map['total'] as num).toInt(),
      paid: (map['paid'] as num).toInt(),
      changeAmount: (map['change_amount'] as num).toInt(),
      totalItems: (map['total_items'] as num).toInt(),
      items: items,
    );
  }
}

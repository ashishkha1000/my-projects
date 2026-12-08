import 'money.dart';

/// A tradable instrument in the mock market.
class Stock {
  const Stock(this.symbol, this.name, this.openPrice);

  final String symbol;
  final String name;

  /// Starting price (also used as the previous close for day change).
  final Money openPrice;
}

/// The fixed universe of stocks used throughout the app.
const List<Stock> kStocks = [
  Stock('RELIANCE', 'Reliance Industries', Money(145230)),
  Stock('TCS', 'Tata Consultancy Services', Money(318460)),
  Stock('INFY', 'Infosys', Money(161245)),
  Stock('HDFCBANK', 'HDFC Bank', Money(198510)),
  Stock('ICICIBANK', 'ICICI Bank', Money(139875)),
  Stock('SBIN', 'State Bank of India', Money(86240)),
  Stock('ITC', 'ITC', Money(41285)),
  Stock('LT', 'Larsen & Toubro', Money(387020)),
  Stock('BHARTIARTL', 'Bharti Airtel', Money(207555)),
  Stock('AXISBANK', 'Axis Bank', Money(123690)),
];

final Map<String, Stock> kStocksBySymbol = {for (final s in kStocks) s.symbol: s};

bool isKnownSymbol(String symbol) => kStocksBySymbol.containsKey(symbol);

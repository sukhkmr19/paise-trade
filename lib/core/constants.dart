abstract class AppConstants {
  static const List<String> symbols = [
    'RELIANCE',
    'TCS',
    'INFY',
    'HDFCBANK',
    'ICICIBANK',
    'SBIN',
    'ITC',
    'LT',
    'BHARTIARTL',
    'AXISBANK',
  ];

  static const Map<String, String> stockFullNames = {
    'RELIANCE': 'Reliance Industries Ltd',
    'TCS': 'Tata Consultancy Services Ltd',
    'INFY': 'Infosys Ltd',
    'HDFCBANK': 'HDFC Bank Ltd',
    'ICICIBANK': 'ICICI Bank Ltd',
    'SBIN': 'State Bank of India',
    'ITC': 'ITC Ltd',
    'LT': 'Larsen & Toubro Ltd',
    'BHARTIARTL': 'Bharti Airtel Ltd',
    'AXISBANK': 'Axis Bank Ltd',
  };

  static const Map<String, int> initialSeedPricesPaise = {
    'RELIANCE': 294535,
    'TCS': 412050,
    'INFY': 186520,
    'HDFCBANK': 171240,
    'ICICIBANK': 128875,
    'SBIN': 81230,
    'ITC': 46815,
    'LT': 362000,
    'BHARTIARTL': 164590,
    'AXISBANK': 117560,
  };

  static const int startingWalletBalancePaise = 100000000; // ₹10,00,000.00
  static const int maxWalletBalancePaise = 10000000000; // ₹10,00,00,000.00 cap
}

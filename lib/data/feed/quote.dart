import 'package:equatable/equatable.dart';

class Quote extends Equatable {
  final String symbol;
  final int ltpPaise;
  final int prevClosePaise;
  final int seq;
  final int dir;
  final int? highPaise;
  final int? lowPaise;

  const Quote({
    required this.symbol,
    required this.ltpPaise,
    required this.prevClosePaise,
    required this.seq,
    this.dir = 0,
    this.highPaise,
    this.lowPaise,
  });

  int get effectiveHigh => highPaise ?? ltpPaise;
  int get effectiveLow => lowPaise ?? ltpPaise;

  int get changePaise => ltpPaise - prevClosePaise;

  double get changePercent =>
      prevClosePaise == 0 ? 0.0 : (changePaise * 100.0) / prevClosePaise;

  Quote copyWith({
    String? symbol,
    int? ltpPaise,
    int? prevClosePaise,
    int? seq,
    int? dir,
    int? highPaise,
    int? lowPaise,
  }) {
    return Quote(
      symbol: symbol ?? this.symbol,
      ltpPaise: ltpPaise ?? this.ltpPaise,
      prevClosePaise: prevClosePaise ?? this.prevClosePaise,
      seq: seq ?? this.seq,
      dir: dir ?? this.dir,
      highPaise: highPaise ?? this.highPaise,
      lowPaise: lowPaise ?? this.lowPaise,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'ltpPaise': ltpPaise,
      'prevClosePaise': prevClosePaise,
      'seq': seq,
      'dir': dir,
      'highPaise': effectiveHigh,
      'lowPaise': effectiveLow,
    };
  }

  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      symbol: json['symbol'] as String,
      ltpPaise: json['ltpPaise'] as int,
      prevClosePaise: json['prevClosePaise'] as int,
      seq: json['seq'] as int,
      dir: (json['dir'] as int?) ?? 0,
      highPaise: json['highPaise'] as int?,
      lowPaise: json['lowPaise'] as int?,
    );
  }

  @override
  List<Object?> get props => [
        symbol,
        ltpPaise,
        prevClosePaise,
        seq,
        dir,
        highPaise,
        lowPaise,
      ];
}

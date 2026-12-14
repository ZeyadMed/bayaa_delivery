import 'package:equatable/equatable.dart';

import '../utils/formatters.dart';

/// `GET stats`.
class DriverStatsModel extends Equatable {
  final bool isAvailable;
  final int activeOrders;
  final int todayDelivered;
  final int monthDelivered;
  final int totalDelivered;

  /// Cash collected today (cash part of the orders only).
  final double todayCashCollected;

  /// Cash still to collect on the orders the driver is carrying now.
  final double cashToCollect;

  /// Freelance wallet: negative = the driver owes the platform, positive =
  /// the platform owes the driver.
  final double balance;
  final double todayEarnings;
  final double monthEarnings;

  final double averageRating;
  final int ratingsCount;

  const DriverStatsModel({
    this.isAvailable = false,
    this.activeOrders = 0,
    this.todayDelivered = 0,
    this.monthDelivered = 0,
    this.totalDelivered = 0,
    this.todayCashCollected = 0,
    this.cashToCollect = 0,
    this.balance = 0,
    this.todayEarnings = 0,
    this.monthEarnings = 0,
    this.averageRating = 0,
    this.ratingsCount = 0,
  });

  factory DriverStatsModel.fromJson(Map<String, dynamic> json) =>
      DriverStatsModel(
        isAvailable: json['isAvailable'] == true,
        activeOrders: parseInt(json['activeOrders']),
        todayDelivered: parseInt(json['todayDelivered']),
        monthDelivered: parseInt(json['monthDelivered']),
        totalDelivered: parseInt(json['totalDelivered']),
        todayCashCollected: parseDouble(json['todayCashCollected']) ?? 0,
        cashToCollect: parseDouble(json['cashToCollect']) ?? 0,
        balance: parseDouble(json['balance']) ?? 0,
        todayEarnings: parseDouble(json['todayEarnings']) ?? 0,
        monthEarnings: parseDouble(json['monthEarnings']) ?? 0,
        averageRating: (parseDouble(json['averageRating']) ?? 0).clamp(0, 5),
        ratingsCount: parseInt(json['ratingsCount']),
      );

  bool get hasRatings => ratingsCount > 0;

  DriverStatsModel copyWith({bool? isAvailable, int? activeOrders}) =>
      DriverStatsModel(
        isAvailable: isAvailable ?? this.isAvailable,
        activeOrders: activeOrders ?? this.activeOrders,
        todayDelivered: todayDelivered,
        monthDelivered: monthDelivered,
        totalDelivered: totalDelivered,
        todayCashCollected: todayCashCollected,
        cashToCollect: cashToCollect,
        balance: balance,
        todayEarnings: todayEarnings,
        monthEarnings: monthEarnings,
        averageRating: averageRating,
        ratingsCount: ratingsCount,
      );

  @override
  List<Object?> get props => [
    isAvailable,
    activeOrders,
    todayDelivered,
    monthDelivered,
    totalDelivered,
    todayCashCollected,
    cashToCollect,
    balance,
    todayEarnings,
    monthEarnings,
    averageRating,
    ratingsCount,
  ];
}

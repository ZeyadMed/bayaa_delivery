import 'package:equatable/equatable.dart';

import '../utils/formatters.dart';

/// `GET stats`.
class DriverStatsModel extends Equatable {
  final bool isAvailable;
  final int activeOrders;
  final int todayDelivered;
  final int monthDelivered;
  final int totalDelivered;
  final double todayCashCollected;

  /// Cash-on-delivery orders the driver is carrying now.
  final double cashToCollect;

  const DriverStatsModel({
    this.isAvailable = false,
    this.activeOrders = 0,
    this.todayDelivered = 0,
    this.monthDelivered = 0,
    this.totalDelivered = 0,
    this.todayCashCollected = 0,
    this.cashToCollect = 0,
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
      );

  DriverStatsModel copyWith({bool? isAvailable, int? activeOrders}) =>
      DriverStatsModel(
        isAvailable: isAvailable ?? this.isAvailable,
        activeOrders: activeOrders ?? this.activeOrders,
        todayDelivered: todayDelivered,
        monthDelivered: monthDelivered,
        totalDelivered: totalDelivered,
        todayCashCollected: todayCashCollected,
        cashToCollect: cashToCollect,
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
  ];
}

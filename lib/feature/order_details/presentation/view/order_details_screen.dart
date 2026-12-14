import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/local/session_manager.dart';
import '../../../../core/service_locator/service_locator.dart';
import '../../../../extensions/context_extension.dart';
import '../../../shared/data/driver_api.dart';
import '../../../shared/models/order_model.dart';
import '../../../shared/services/external_launcher.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/driver_colors.dart';
import '../../../shared/widgets/order_badges.dart';
import '../../../shared/widgets/state_views.dart';
import '../logic/order_details_cubit.dart';
import 'widget/order_action_bar.dart';
import 'widget/order_map.dart';

class OrderDetailsScreen extends StatelessWidget {
  const OrderDetailsScreen({super.key, required this.orderId, this.initial});

  final int orderId;

  /// The order from the list, shown while the fresh one loads.
  final OrderModel? initial;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          OrderDetailsCubit(getIt<DriverApi>(), orderId, initial: initial)
            ..load(),
      child: const _OrderDetailsView(),
    );
  }
}

class _OrderDetailsView extends StatelessWidget {
  const _OrderDetailsView();

  Future<void> _onAction(BuildContext context, OrderModel order) async {
    final cubit = context.read<OrderDetailsCubit>();
    if (order.canDeliver) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => _DeliverConfirmDialog(order: order),
      );
      if (confirmed != true) return;
    }
    await cubit.advance();
  }

  Future<void> _onRelease(BuildContext context, OrderModel order) async {
    final cubit = context.read<OrderDetailsCubit>();
    final confirmed = await showConfirmDialogGlobal(
      title: 'اعتذر عن الطلب',
      message:
          'متأكد إنك عايز تعتذر عن طلب #${order.id}؟\n'
          'الطلب هيرجع متاح لباقي المناديب.',
      confirmText: 'اعتذر',
      cancelText: 'رجوع',
    );
    if (confirmed) await cubit.release();
  }

  void _leave(BuildContext context) {
    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<OrderDetailsCubit>();
    return MultiBlocListener(
      listeners: [
        BlocListener<OrderDetailsCubit, OrderDetailsState>(
          listenWhen: (p, c) =>
              c.removedMessage != null && p.removedMessage == null,
          listener: (context, state) {
            context.showErrorMessage(state.removedMessage!);
            _leave(context);
          },
        ),
        BlocListener<OrderDetailsCubit, OrderDetailsState>(
          listenWhen: (p, c) => c.doneTick != p.doneTick,
          listener: (context, state) {
            context.showSuccessMessage(state.doneMessage ?? 'تمام');
            if (state.isFinished) _leave(context);
          },
        ),
      ],
      child: BlocBuilder<OrderDetailsCubit, OrderDetailsState>(
        builder: (context, state) {
          final order = state.order;
          return Scaffold(
            backgroundColor: DriverColors.background,
            appBar: AppBar(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              title: Text(
                'طلب #${cubit.orderId}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              actions: [
                if (order != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    child: OrderStatusChip(order: order),
                  ),
              ],
              bottom: state.isLoading && order != null
                  ? const PreferredSize(
                      preferredSize: Size.fromHeight(2),
                      child: LinearProgressIndicator(minHeight: 2),
                    )
                  : null,
            ),
            bottomNavigationBar: order == null || state.removedMessage != null
                ? null
                : OrderActionBar(
                    order: order,
                    isUpdating: state.isUpdating,
                    onPressed: () => _onAction(context, order),
                    onRelease: SessionManager.isFreelance
                        ? () => _onRelease(context, order)
                        : null,
                  ),
            body: () {
              if (order == null) {
                if (state.errorMessage != null) {
                  return Center(
                    child: MessageView.error(
                      message: state.errorMessage!,
                      onRetry: cubit.load,
                    ),
                  );
                }
                return const Center(child: CircularProgressIndicator());
              }
              return RefreshIndicator(
                onRefresh: cubit.load,
                child: _OrderBody(order: order),
              );
            }(),
          );
        },
      ),
    );
  }
}

class _OrderBody extends StatelessWidget {
  const _OrderBody({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        if (order.isCash && order.status != OrderStatus.delivered)
          _CollectBanner(order: order)
        else if (!order.isCash)
          const _PaidBanner(),
        if (order.status == OrderStatus.readyForPickup) ...[
          const SizedBox(height: 12),
          const _ReadyBanner(),
        ],
        const SizedBox(height: 12),
        OrderMap(order: order),
        if (order.hasBranchLocation || order.hasDeliveryLocation)
          const SizedBox(height: 12),
        _PlaceSection(
          title: 'الاستلام من',
          color: OrderMap.pickupColor,
          leading: _StoreLogo(url: order.storeLogoUrl),
          name: [
            order.storeName,
            if (order.branchName != null) order.branchName!,
          ].join(' - '),
          address: order.branchAddress,
          phone: order.branchPhone,
          callLabel: 'كلّم الفرع',
          lat: order.branchLatitude,
          lng: order.branchLongitude,
        ),
        const SizedBox(height: 12),
        _PlaceSection(
          title: 'التسليم لـ',
          color: OrderMap.dropOffColor,
          leading: const CircleAvatar(
            backgroundColor: DriverColors.background,
            child: Icon(Icons.person_outline, color: DriverColors.primary),
          ),
          name: order.clientName ?? 'العميل',
          address: order.deliveryAddress,
          extra: order.distanceKm != null
              ? 'المسافة من الفرع: ${formatKm(order.distanceKm)}'
              : null,
          phone: order.clientPhone,
          callLabel: 'كلّم العميل',
          lat: order.deliveryLatitude,
          lng: order.deliveryLongitude,
        ),
        if (order.notes != null) ...[
          const SizedBox(height: 12),
          SectionCard(
            title: 'ملاحظات الطلب',
            color: DriverColors.warningSoft,
            child: Text(
              order.notes!,
              style: const TextStyle(fontSize: 14, height: 1.5),
            ),
          ),
        ],
        const SizedBox(height: 12),
        _ItemsSection(order: order),
        const SizedBox(height: 12),
        _PaymentSection(order: order),
        const SizedBox(height: 12),
        _TimelineSection(order: order),
        const SizedBox(height: 16),
      ],
    );
  }
}

/// "حصّل 258.50 ج.م من العميل".
class _CollectBanner extends StatelessWidget {
  const _CollectBanner({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DriverColors.cashSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DriverColors.cash),
      ),
      child: Row(
        children: [
          const Icon(Icons.payments, color: DriverColors.cash, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'المطلوب تحصيله من العميل',
                  style: TextStyle(fontSize: 12.5, color: DriverColors.cash),
                ),
                Text(
                  formatMoney(order.amountToCollect),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: DriverColors.cash,
                  ),
                ),
              ],
            ),
          ),
          const Text(
            'كاش',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: DriverColors.cash,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaidBanner extends StatelessWidget {
  const _PaidBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DriverColors.paidSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Icon(Icons.verified_outlined, color: DriverColors.paid),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'مدفوع - متحصّلش حاجة من العميل',
              style: TextStyle(
                color: DriverColors.paid,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "الطلب جاهز للاستلام": the store is done, go pick it up.
class _ReadyBanner extends StatelessWidget {
  const _ReadyBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.teal.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.teal.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.shopping_bag_outlined, color: Colors.teal.shade700),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'الطلب جاهز للاستلام، روح استلمه من الفرع',
              style: TextStyle(
                color: Colors.teal.shade700,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreLogo extends StatelessWidget {
  const _StoreLogo({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      backgroundColor: DriverColors.background,
      backgroundImage: url != null ? CachedNetworkImageProvider(url!) : null,
      child: url == null
          ? const Icon(Icons.storefront, color: DriverColors.cash)
          : null,
    );
  }
}

/// Pickup or drop-off: name, address, call + Google Maps buttons.
class _PlaceSection extends StatelessWidget {
  const _PlaceSection({
    required this.title,
    required this.color,
    required this.leading,
    required this.name,
    required this.callLabel,
    this.address,
    this.extra,
    this.phone,
    this.lat,
    this.lng,
  });

  final String title;
  final Color color;
  final Widget leading;
  final String name;
  final String? address;
  final String? extra;
  final String? phone;
  final String callLabel;
  final double? lat;
  final double? lng;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: title,
      trailing: CircleAvatar(radius: 6, backgroundColor: color),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              leading,
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (address != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        address!,
                        style: const TextStyle(fontSize: 13.5, height: 1.5),
                      ),
                    ],
                    if (extra != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        extra!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: DriverColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: phone == null
                      ? null
                      : () => ExternalLauncher.call(phone),
                  icon: const Icon(Icons.call, size: 18),
                  label: Text(callLabel),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: lat == null || lng == null
                      ? null
                      : () => ExternalLauncher.navigateTo(lat!, lng!),
                  icon: const Icon(Icons.navigation_outlined, size: 18),
                  label: const FittedBox(child: Text('افتح في خرائط جوجل')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ItemsSection extends StatelessWidget {
  const _ItemsSection({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'الأصناف (${order.itemsCount})',
      child: order.items.isEmpty
          ? const Text(
              'مفيش أصناف',
              style: TextStyle(color: DriverColors.muted),
            )
          : Column(
              children: [
                for (final (i, item) in order.items.indexed) ...[
                  if (i > 0) const Divider(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: DriverColors.background,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${item.quantity}×',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.productName,
                              style: const TextStyle(fontSize: 14),
                            ),
                            if (item.notes != null)
                              Text(
                                item.notes!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: DriverColors.warning,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

class _PaymentSection extends StatelessWidget {
  const _PaymentSection({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'الحساب',
      trailing: PaymentBadge(order: order),
      child: Column(
        children: [
          _row('الأصناف', formatMoney(order.subTotal)),
          _row('التوصيل', formatMoney(order.deliveryFee)),
          const Divider(height: 16),
          _row('الإجمالي', formatMoney(order.total), bold: true),
          if (order.walletAmount > 0)
            _row('مدفوع من المحفظة', formatMoney(order.walletAmount)),
          _row(
            'هتحصّله كاش',
            order.isCash
                ? formatMoney(order.amountToCollect)
                : 'مدفوع - متحصّلش حاجة',
            bold: order.isCash,
          ),
          _row('طريقة الدفع', order.paymentMethod.label),
        ],
      ),
    );
  }

  static Widget _row(String label, String value, {bool bold = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                color: bold ? Colors.black : DriverColors.muted,
                fontWeight: bold ? FontWeight.w800 : FontWeight.normal,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w900 : FontWeight.w600,
                fontSize: bold ? 16 : 14,
              ),
            ),
          ],
        ),
      );
}

class _TimelineSection extends StatelessWidget {
  const _TimelineSection({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    Widget step(String label, DateTime? at) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            at != null ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: at != null ? DriverColors.available : DriverColors.border,
          ),
          const SizedBox(width: 8),
          Text(label),
          const Spacer(),
          Text(
            at != null ? formatDateTime(at) : '-',
            style: const TextStyle(fontSize: 12.5, color: DriverColors.muted),
          ),
        ],
      ),
    );
    return SectionCard(
      title: 'مراحل الطلب',
      child: Column(
        children: [
          if (order.createdAt != null) step('اتعمل الطلب', order.createdAt),
          if (order.acceptedAt != null)
            step('المحل قبل الطلب', order.acceptedAt),
          step(
            SessionManager.isFreelance ? 'قبلته' : 'اتبعتلك',
            order.assignedAt,
          ),
          step('جاهز للاستلام', order.readyAt),
          step('استلمته من الفرع', order.pickedUpAt),
          step('اتسلّم للعميل', order.deliveredAt),
        ],
      ),
    );
  }
}

class _DeliverConfirmDialog extends StatelessWidget {
  const _DeliverConfirmDialog({required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: Icon(
        order.isCash ? Icons.payments : Icons.task_alt,
        size: 40,
        color: order.isCash ? DriverColors.cash : DriverColors.available,
      ),
      title: const Text('تأكيد التسليم'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'متأكد إنك سلّمت طلب #${order.id} للعميل؟',
            textAlign: TextAlign.center,
          ),
          if (order.isCash) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: DriverColors.cashSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Text(
                    'اتأكد إنك حصّلت من العميل',
                    style: TextStyle(color: DriverColors.cash),
                  ),
                  Text(
                    formatMoney(order.amountToCollect),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: DriverColors.cash,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('رجوع'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: DriverColors.available,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(order.isCash ? 'حصّلت الفلوس، أكّد' : 'أكّد التسليم'),
        ),
      ],
    );
  }
}

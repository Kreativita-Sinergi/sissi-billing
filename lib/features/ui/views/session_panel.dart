import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_pc/core/config/app_config.dart';
import 'package:sissi_billing_pc/core/theme/app_colors.dart';
import 'package:sissi_billing_pc/core/utils/formatters.dart';
import 'package:sissi_billing_pc/features/calls/call_controller.dart';
import 'package:sissi_billing_pc/features/calls/order_message.dart';
import 'package:sissi_billing_pc/features/device/controllers/pc_controller.dart';
import 'package:sissi_billing_pc/features/device/models/device_state.dart';
import 'package:sissi_billing_pc/features/device/models/pc_view_state.dart';
import 'package:sissi_billing_pc/features/ui/controllers/ui_state.dart';
import 'package:sissi_billing_pc/features/ui/views/notice_card.dart';
import 'package:sissi_billing_pc/features/ui/views/session_view_model.dart';
import 'package:sissi_billing_pc/shared/widgets/pc_widgets.dart';
import 'package:window_manager/window_manager.dart';

/// Panel lengkap saat sesi berjalan.
class SessionPanel extends ConsumerWidget {
  const SessionPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(pcControllerProvider);
    final notice = ref.watch(activeNoticeProvider);
    final station = view.station;
    final session = station?.session;
    if (station == null || session == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.outline, width: 1.5),
        ),
        child: DefaultTabController(
          length: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(view: view, station: station),
              _Summary(view: view),
              if (notice != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: NoticeCard(notice: notice),
                ),
              const TabBar(
                labelColor: AppColors.orange,
                unselectedLabelColor: AppColors.textMuted,
                indicatorColor: AppColors.orange,
                dividerColor: AppColors.outline,
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'PlusJakartaSans',
                ),
                tabs: [
                  Tab(text: 'Tambah waktu'),
                  Tab(text: 'Pesan makanan'),
                  Tab(text: 'Kasir'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _ExtendTab(view: view, session: session),
                    _OrderTab(products: view.device?.products ?? const []),
                    _HelpTab(session: session),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.view, required this.station});
  final PcViewState view;
  final Station station;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DragToMoveArea(
      child: Container(
        height: 48,
        padding: const EdgeInsets.only(left: 16, right: 4),
        color: AppColors.bgRaised,
        child: Row(
          children: [
            LinkDot(link: view.link),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                station.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Pengaturan admin',
              iconSize: 18,
              color: AppColors.textFaint,
              onPressed: () =>
                  ref.read(adminOpenProvider.notifier).set(open: true),
              icon: const Icon(Icons.settings_rounded),
            ),
            IconButton(
              tooltip: 'Perkecil',
              color: AppColors.textMuted,
              onPressed: () =>
                  ref.read(panelOpenProvider.notifier).set(open: false),
              icon: const Icon(Icons.expand_less_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.view});
  final PcViewState view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = SessionFigures.of(view, ref.watch(nowProvider));
    final session = view.station!.session!;
    final title = session.isPackage
        ? 'Paket ${session.rentalLabel(view.device?.packages ?? const [])}'
        : 'Argo · ${formatRupiah(session.currentPricePerHour > 0 ? session.currentPricePerHour : session.pricePerHour)}/jam';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              if (session.activeRateName.isNotEmpty)
                StatusChip(
                  label: session.activeRateName,
                  color: AppColors.running,
                  scale: 0.8,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            f.timerText,
            style: TextStyle(
              fontSize: 44,
              fontWeight: FontWeight.w800,
              height: 1.05,
              color: f.critical ? AppColors.ended : AppColors.text,
              fontFeatures: tabular,
            ),
          ),
          Text(
            f.offlineLockIn != null
                ? 'Offline — PC terkunci dalam ${formatCountdown(f.offlineLockIn!)} bila belum tersambung'
                : f.timerLabel.toLowerCase(),
            style: TextStyle(
              fontSize: 12,
              color: f.offlineLockIn != null
                  ? AppColors.paused
                  : AppColors.textFaint,
            ),
          ),
          if (f.progress != null) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: f.progress,
                minHeight: 5,
                color: f.accent,
                backgroundColor: AppColors.surfaceHigh,
              ),
            ),
          ],
          const SizedBox(height: 12),
          MoneyRow(label: 'Sewa', amount: f.rental, fontSize: 13),
          if (f.fnb > 0)
            MoneyRow(label: 'Makanan & minuman', amount: f.fnb, fontSize: 13),
          MoneyRow(label: 'Total', amount: f.total, strong: true, fontSize: 14),
        ],
      ),
    );
  }
}

class _ExtendTab extends ConsumerWidget {
  const _ExtendTab({required this.view, required this.session});
  final PcViewState view;
  final Session session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!session.isPackage) {
      return const _Hint(
        icon: Icons.all_inclusive_rounded,
        text:
            'Mode argo: main terus tanpa batas waktu, bayar di kasir saat selesai.',
      );
    }
    final packages = packagesFor(
      view.device?.packages ?? const [],
      view.station?.consoleType ?? '',
    );
    if (packages.isEmpty) {
      return const _Hint(
        icon: Icons.timer_outlined,
        text: 'Belum ada paket. Tekan tab Kasir untuk minta tambah waktu.',
      );
    }
    final sending = ref.watch(callControllerProvider);
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: packages.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final p = packages[i];
        return _Tile(
          title: p.name,
          subtitle: formatMinutes(p.durationMinutes),
          trailing: formatRupiah(p.price),
          action: 'Minta',
          onTap: sending
              ? null
              : () => ref.read(callControllerProvider.notifier).extend(p),
        );
      },
    );
  }
}

class _OrderTab extends ConsumerWidget {
  const _OrderTab({required this.products});
  final List<Product> products;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final menu = products.where((p) => p.isActive).toList()
      ..sort((a, b) {
        final c = a.category.compareTo(b.category);
        return c != 0 ? c : a.name.compareTo(b.name);
      });
    if (menu.isEmpty) {
      return const _Hint(
        icon: Icons.restaurant_menu_rounded,
        text: 'Menu makanan & minuman belum tersedia.',
      );
    }
    final cart = ref.watch(orderCartProvider);
    final cartCtl = ref.read(orderCartProvider.notifier);
    final lines = cartCtl.lines(menu);
    final total = lines.fold<int>(0, (s, l) => s + l.subtotal);
    final sending = ref.watch(callControllerProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 6),
            itemCount: menu.length,
            itemBuilder: (context, i) {
              final p = menu[i];
              final qty = cart[p.id] ?? 0;
              final header = i == 0 || menu[i - 1].category != p.category;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (header && p.category.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                      child: Text(
                        p.category.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textFaint,
                        ),
                      ),
                    ),
                  _ProductRow(
                    product: p,
                    qty: qty,
                    onAdd: () => cartCtl.add(p),
                    onRemove: () => cartCtl.remove(p),
                  ),
                ],
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
          color: AppColors.bgRaised,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  lines.isEmpty ? 'Pilih menu' : formatRupiah(total),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: lines.isEmpty
                        ? AppColors.textFaint
                        : AppColors.orangeSoft,
                    fontFeatures: tabular,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: lines.isEmpty || sending
                    ? null
                    : () async {
                        final ok = await ref
                            .read(callControllerProvider.notifier)
                            .order(lines);
                        if (ok) cartCtl.clear();
                      },
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(sending ? 'Mengirim…' : 'Kirim pesanan'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({
    required this.product,
    required this.qty,
    required this.onAdd,
    required this.onRemove,
  });

  final Product product;
  final int qty;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final soldOut = product.soldOut;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: soldOut ? AppColors.textFaint : AppColors.text,
                  ),
                ),
                Text(
                  soldOut ? 'Habis' : formatRupiah(product.price),
                  style: TextStyle(
                    fontSize: 12,
                    color: soldOut ? AppColors.ended : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (qty > 0) ...[
            _QtyButton(icon: Icons.remove_rounded, onTap: onRemove),
            SizedBox(
              width: 32,
              child: Text(
                '$qty',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  fontFeatures: tabular,
                ),
              ),
            ),
          ],
          _QtyButton(
            icon: Icons.add_rounded,
            onTap: soldOut ? null : onAdd,
            filled: true,
          ),
        ],
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, this.onTap, this.filled = false});
  final IconData icon;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: filled && enabled ? AppColors.orange : AppColors.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            icon,
            size: 18,
            color: enabled ? Colors.white : AppColors.textFaint,
          ),
        ),
      ),
    );
  }
}

class _HelpTab extends ConsumerStatefulWidget {
  const _HelpTab({required this.session});
  final Session session;

  @override
  ConsumerState<_HelpTab> createState() => _HelpTabState();
}

class _HelpTabState extends ConsumerState<_HelpTab> {
  final _message = TextEditingController();

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final ok = await ref
        .read(callControllerProvider.notifier)
        .help(_message.text);
    if (ok) _message.clear();
  }

  @override
  Widget build(BuildContext context) {
    final sending = ref.watch(callControllerProvider);
    final orders = widget.session.orders;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        TextField(
          controller: _message,
          maxLength: AppConfig.callMessageMax,
          maxLines: 2,
          minLines: 1,
          textInputAction: TextInputAction.send,
          onSubmitted: (_) => sending ? null : _send(),
          decoration: const InputDecoration(
            hintText: 'Pesan untuk kasir (opsional)',
            counterText: '',
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: sending ? null : _send,
          icon: const Icon(Icons.support_agent_rounded),
          label: Text(sending ? 'Mengirim…' : 'Panggil kasir'),
        ),
        if (orders.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text(
            'SUDAH MASUK TAGIHAN',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textFaint,
            ),
          ),
          const SizedBox(height: 6),
          for (final o in orders)
            MoneyRow(
              label: '${o.qty}x ${o.productName}',
              amount: o.subtotal,
              fontSize: 13,
            ),
        ],
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.action,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String trailing;
  final String action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '$subtitle · $trailing',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: onTap,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(72, 36),
              side: const BorderSide(color: AppColors.orange),
              foregroundColor: AppColors.orange,
            ),
            child: Text(action),
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: AppColors.textFaint),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

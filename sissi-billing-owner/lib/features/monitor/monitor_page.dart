import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/storage/local_store.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_helpers.dart';
import 'package:sissi_billing_owner/features/monitor/station_card.dart';
import 'package:sissi_billing_owner/features/monitor/station_detail.dart';
import 'package:sissi_billing_owner/features/settings/qr_links_sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/live.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';

/// Monitor semua stasiun. `/monitor?station=<id>` langsung membuka panelnya.
class MonitorPage extends ConsumerStatefulWidget {
  const MonitorPage({super.key});

  @override
  ConsumerState<MonitorPage> createState() => _MonitorPageState();
}

class _MonitorPageState extends ConsumerState<MonitorPage> {
  static const _kindKey = 'monitor_kind';
  static const _viewKey = 'monitor_view_mode';

  late final _prefs = ref.read(localStoreProvider).prefs;
  late String _kind = _prefs.getString(_kindKey) ?? 'all';
  late bool _compact = _prefs.getString(_viewKey) == 'list';
  String _filter = 'all';

  /// Stasiun dari tautan yang panelnya sedang dibuka.
  String? _linked;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.maybeOf(context);
    if (router == null) return;
    final id = GoRouterState.of(context).uri.queryParameters['station'];
    if (id == null || id == _linked) return;
    _linked = id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      router.go('/monitor');
      showStationDetail(context, id).whenComplete(() => _linked = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final rt = ref.watch(realtimeProvider);
    final user = ref.watch(authProvider.select((s) => s.user));
    final settings = ref.watch(settingsProvider).value;
    final packages = ref.watch(packagesProvider).value ?? const [];
    final all = rt.sorted
        .where((s) => stationAllowed(s.kind, user, settings))
        .toList();
    final mixed = all.map((s) => s.kind).toSet().length > 1;
    final ofKind = all
        .where((s) => !mixed || _kind == 'all' || s.kind == _kind)
        .toList();
    final stations = ofKind.where((s) => matchesFilter(s, _filter)).toList();
    final warn = (settings?.warnBeforeMinutes ?? 5) * 60;

    return PageBody(
      onRefresh: () => ref.read(realtimeProvider.notifier).refresh(),
      children: [
        if (!rt.loaded)
          const LoadingState(label: 'Memuat stasiun…')
        else if (all.isEmpty)
          const _NoStations()
        else ...[
          _Summary(ofKind),
          if (mixed)
            Segmented(
              value: _kind,
              options: const {
                'all': 'Semua',
                'console': 'PlayStation',
                'pc': 'PC',
              },
              onChanged: (k) {
                setState(() => _kind = k);
                _prefs.setString(_kindKey, k);
              },
            ),
          SplitRow(
            minWidth: 860,
            flex: const [3, 2],
            children: [
              ChipRow(
                children: [
                  for (final f in monitorFilters.entries)
                    ChoiceTag(
                      '${f.value} · ${ofKind.where((s) => matchesFilter(s, f.key)).length}',
                      selected: _filter == f.key,
                      onTap: () => setState(() => _filter = f.key),
                    ),
                ],
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Segmented(
                      value: _compact,
                      options: const {false: 'Kartu', true: 'Ringkas'},
                      onChanged: (v) {
                        setState(() => _compact = v);
                        _prefs.setString(_viewKey, v ? 'list' : 'cards');
                      },
                    ),
                  ),
                  AppButton(
                    'QR Meja',
                    small: true,
                    icon: Icons.qr_code_rounded,
                    kind: ButtonKind.outline,
                    onPressed: () =>
                        showSheet<void>(context, (_) => const QrLinksSheet()),
                  ),
                ],
              ),
            ],
          ),
          if (stations.isEmpty)
            const EmptyState(
              title: 'Tidak ada stasiun di filter ini',
              icon: Icons.tv_rounded,
            )
          else
            // Tombol paket cepat mengikuti jam berlaku paketnya.
            Live(
              every: const Duration(seconds: 15),
              builder: (_, now) => ResponsiveGrid(
                gap: _compact ? 8 : 12,
                children: [
                  for (final s in stations)
                    StationCard(
                      key: ValueKey(s.id),
                      station: s,
                      warnSeconds: warn,
                      compact: _compact,
                      quickPackages: packagesFor(
                        packages,
                        s.consoleType,
                        at: now,
                      ).take(2).toList(),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _NoStations extends ConsumerWidget {
  const _NoStations();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    return AppCard(
      child: EmptyState(
        icon: Icons.sports_esports_outlined,
        title: 'Belum ada stasiun',
        message: owner
            ? 'Tambahkan stasiun pertama (TV + konsol, atau PC warnet) di Stasiun & Tarif, lalu pasangkan TV / PC-nya di Perangkat.'
            : 'Minta pemilik rental menambahkan stasiun di menu Stasiun & Tarif.',
        action: AppButton(
          owner ? 'Tambah stasiun' : 'Buka Stasiun & Tarif',
          onPressed: () => context.go('/stasiun'),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.stations);
  final List<Station> stations;

  @override
  Widget build(BuildContext context) {
    int count(bool Function(Station) t) => stations.where(t).length;
    final usable = count((s) => s.status != 'maintenance');
    final devices = count((s) => s.device != null);
    final online = count((s) => s.device?.online ?? false);
    final pc = stations.any((s) => s.isPc);
    final console = stations.any((s) => !s.isPc);
    return ResponsiveGrid(
      minWidth: 94,
      gap: 8,
      children: [
        _Mini(
          'Terpakai',
          '${count((s) => s.isOccupied)} / $usable',
          AppColors.primaryDark,
        ),
        _Mini(
          'Bermain',
          '${count((s) => s.status == 'running')}',
          AppColors.success,
        ),
        _Mini(
          'Dijeda',
          '${count((s) => s.status == 'paused')}',
          AppColors.warningText,
        ),
        _Mini(
          'Belum bayar',
          '${count((s) => s.status == 'ended')}',
          AppColors.danger,
        ),
        Live(
          builder: (_, now) => _Mini(
            'Tagihan jalan',
            Fmt.rupiahCompact(
              stations.fold(0, (a, s) => a + (s.session?.liveTotal(now) ?? 0)),
            ),
            AppColors.purple,
          ),
        ),
        _Mini(
          !pc
              ? 'TV online'
              : console
              ? 'TV & PC online'
              : 'PC online',
          '$online / $devices',
          online == devices ? AppColors.success : AppColors.danger,
        ),
      ],
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppText.caption.copyWith(color: AppColors.sub, fontSize: 11.5),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: AppText.money.copyWith(fontSize: 18, color: color),
          ),
        ),
      ],
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/package_window.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_parts.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_utils.dart';
import 'package:sissi_billing_owner/features/catalog/package_sheet.dart';
import 'package:sissi_billing_owner/features/catalog/rate_plan_sheet.dart';
import 'package:sissi_billing_owner/features/catalog/rate_rule_sheet.dart';
import 'package:sissi_billing_owner/features/catalog/station_sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

enum _Tab {
  stations('Stasiun', 'Tambah stasiun', Icons.tv_rounded),
  plans(
    'Tarif per jam',
    'Tambah tarif',
    Icons.account_balance_wallet_outlined,
  ),
  packages('Paket waktu', 'Tambah paket', Icons.inventory_2_outlined);

  const _Tab(this.label, this.add, this.icon);
  final String label;
  final String add;
  final IconData icon;
}

/// Stasiun PlayStation & PC warnet, tarif per jam, dan paket waktu. Kasir
/// hanya bisa melihat.
class StationsPricingPage extends ConsumerStatefulWidget {
  const StationsPricingPage({super.key});

  @override
  ConsumerState<StationsPricingPage> createState() =>
      _StationsPricingPageState();
}

class _StationsPricingPageState extends ConsumerState<StationsPricingPage> {
  _Tab tab = _Tab.stations;

  void open(Widget sheet) => showSheet<void>(context, (_) => sheet);

  Future<void> reload() => switch (tab) {
    _Tab.stations => ref.read(realtimeProvider.notifier).refresh(),
    _Tab.plans => ref.refresh(ratePlansProvider.future),
    _Tab.packages => ref.refresh(packagesProvider.future),
  };

  @override
  Widget build(BuildContext context) {
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    return PageBody(
      onRefresh: reload,
      children: [
        SplitRow(
          gap: 12,
          flex: const [3, 2],
          stretch: true,
          children: [
            Segmented(
              value: tab,
              options: {for (final t in _Tab.values) t: t.label},
              icons: {for (final t in _Tab.values) t: t.icon},
              onChanged: (t) => setState(() => tab = t),
            ),
            if (owner)
              AppButton(
                tab.add,
                icon: Icons.add_rounded,
                expand: true,
                onPressed: () => open(switch (tab) {
                  _Tab.stations => const StationSheet(),
                  _Tab.plans => const RatePlanSheet(),
                  _Tab.packages => const PackageSheet(),
                }),
              )
            else
              const NoticeBox(
                'Mode lihat saja. Hanya pemilik yang bisa mengubah data ini.',
                tone: Tone.neutral,
                icon: Icons.lock_outline_rounded,
              ),
          ],
        ),
        switch (tab) {
          _Tab.stations => _stations(owner),
          _Tab.plans => _plans(owner),
          _Tab.packages => _packages(owner),
        },
      ],
    );
  }

  Widget _stations(bool owner) {
    final rt = ref.watch(realtimeProvider);
    if (!rt.loaded) return const LoadingState();
    final stations = rt.sorted;
    if (stations.isEmpty) {
      return EmptyState(
        icon: Icons.tv_rounded,
        title: 'Belum ada stasiun',
        message: owner
            ? 'Tambahkan stasiun pertama untuk mulai mencatat sesi main.'
            : null,
      );
    }
    return ResponsiveGrid(
      equalHeight: true,
      children: [
        for (final s in stations)
          _StationCard(
            s,
            onTap: owner ? () => open(StationSheet(station: s)) : null,
          ),
      ],
    );
  }

  Widget _plans(bool owner) => AsyncView(
    value: ref.watch(ratePlansProvider),
    onRetry: () => ref.invalidate(ratePlansProvider),
    builder: (plans) => plans.isEmpty
        ? const EmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Belum ada tarif',
            message: 'Tarif per jam dipakai argo untuk menghitung tagihan.',
          )
        : ResponsiveGrid(
            equalHeight: true,
            minWidth: 290,
            children: [
              for (final p in plans)
                _PlanCard(
                  p,
                  onTap: owner ? () => open(RatePlanSheet(plan: p)) : null,
                  onRule: owner
                      ? (r) => open(RateRuleSheet(plan: p, rule: r))
                      : null,
                ),
            ],
          ),
  );

  Widget _packages(bool owner) => AsyncView(
    value: ref.watch(packagesProvider),
    onRetry: () => ref.invalidate(packagesProvider),
    builder: (packages) => packages.isEmpty
        ? const EmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'Belum ada paket',
            message: 'Paket waktu tampil di TV dan dialog mulai sesi.',
          )
        : ResponsiveGrid(
            equalHeight: true,
            gap: 10,
            children: [
              for (final p in packages)
                _PackageCard(
                  p,
                  onTap: owner ? () => open(PackageSheet(package: p)) : null,
                ),
            ],
          ),
  );
}

class _StationCard extends StatelessWidget {
  const _StationCard(this.s, {this.onTap});
  final Station s;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: s.isActive ? AppColors.primaryDark : AppColors.muted,
              ),
              child: FittedBox(
                child: Text(
                  s.code.length > 4 ? s.code.substring(0, 4) : s.code,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    spacing: 8,
                    children: [
                      Flexible(
                        child: Text(
                          s.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.title,
                        ),
                      ),
                      Flexible(child: ConsoleChip(s.consoleType)),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text.rich(
                    TextSpan(
                      text: '${s.ratePlanName} · ',
                      children: [
                        TextSpan(
                          text: '${Fmt.rupiah(s.pricePerHour)}/jam',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        if (s.pricePerHour != s.basePricePerHour) ...[
                          const TextSpan(text: ' '),
                          TextSpan(
                            text: Fmt.rupiah(s.basePricePerHour),
                            style: const TextStyle(
                              color: AppColors.muted,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ],
                    ),
                    style: AppText.sub.copyWith(fontSize: 12.5),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Pill(
                        statusLabel(s.status),
                        tone: statusTone(s.status),
                        dot: s.status == 'running',
                      ),
                      if (s.isPc)
                        const Pill('PC', icon: Icons.computer_rounded),
                      Pill(
                        s.device?.name ?? 'Tanpa ${deviceNoun(s.kind)}',
                        icon: s.isPc
                            ? Icons.computer_rounded
                            : Icons.tv_rounded,
                        tone: s.device == null
                            ? Tone.neutral
                            : s.device!.online
                            ? Tone.success
                            : Tone.danger,
                      ),
                      if (s.activeRateName.isNotEmpty)
                        Pill(
                          s.activeRateName,
                          tone: Tone.purple,
                          icon: Icons.auto_awesome_rounded,
                        ),
                      if (s.iotEnabled)
                        Pill(
                          'IoT · ${s.iotProvider}',
                          tone: Tone.info,
                          icon: Icons.bolt_rounded,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            if (onTap != null)
              const Icon(Icons.edit_outlined, size: 18, color: AppColors.muted),
          ],
        ),
        if (s.note.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              s.note,
              style: AppText.caption.copyWith(color: AppColors.sub),
            ),
          ),
      ],
    ),
  );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard(this.p, {this.onTap, this.onRule});
  final RatePlan p;
  final VoidCallback? onTap;

  /// Buka form tarif khusus (null = aturan baru).
  final ValueChanged<RateRule?>? onRule;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: p.isActive ? 1 : .7,
    child: AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 6,
            children: [
              ConsoleChip(p.consoleType),
              const Spacer(),
              if (!p.isActive) const Pill('Nonaktif'),
              Pill(
                '${p.stationCount} stasiun',
                tone: Tone.primary,
                icon: Icons.sports_esports_outlined,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(p.name, style: AppText.title.copyWith(fontSize: 16)),
          Text.rich(
            TextSpan(
              text: Fmt.rupiah(p.pricePerHour),
              children: const [TextSpan(text: ' /jam', style: AppText.sub)],
            ),
            style: AppText.moneyBig.copyWith(color: AppColors.primaryDark),
          ),
          Text(
            'Minimal ${p.minMinutes} mnt · dibulatkan per ${p.roundingMinutes} mnt',
            style: AppText.sub.copyWith(fontSize: 12.5),
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tarif khusus per jam',
                  style: AppText.bold.copyWith(fontSize: 13),
                ),
              ),
              if (onRule != null)
                AppButton(
                  'Tambah',
                  icon: Icons.add_rounded,
                  kind: ButtonKind.soft,
                  small: true,
                  onPressed: () => onRule!(null),
                ),
            ],
          ),
          if (p.rules.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text(
                'Belum ada — harga sama sepanjang hari.',
                style: AppText.caption,
              ),
            ),
          for (final r in p.rules)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _rule(r),
            ),
        ],
      ),
    ),
  );

  Widget _rule(RateRule r) {
    final color = r.isActive ? AppColors.purple : AppColors.muted;
    return Material(
      color: r.isActive ? AppColors.lilac : AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onRule == null ? null : () => onRule!(r),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            spacing: 10,
            children: [
              Icon(Icons.percent_rounded, size: 16, color: color),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.isActive ? r.name : '${r.name} · nonaktif',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bold.copyWith(fontSize: 13),
                    ),
                    Text(
                      '${ruleDaysLabel(r.days)} · ${ruleTimeLabel(r)}',
                      style: AppText.caption.copyWith(color: AppColors.sub),
                    ),
                  ],
                ),
              ),
              Text(
                Fmt.rupiah(r.pricePerHour),
                style: AppText.money.copyWith(fontSize: 13, color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  const _PackageCard(this.p, {this.onTap});
  final RentalPackage p;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: p.isActive ? 1 : .7,
    child: AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ConsoleChip(
                      p.consoleType.isEmpty ? 'SEMUA' : p.consoleType,
                      light: p.consoleType.isEmpty,
                    ),
                    if (p.items.isNotEmpty)
                      const Pill(
                        'Kombo',
                        tone: Tone.purple,
                        icon: Icons.local_cafe_outlined,
                      ),
                    if (!p.isActive) const Pill('Nonaktif'),
                  ],
                ),
                const SizedBox(height: 7),
                Text(
                  p.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title,
                ),
                Text(Fmt.minutes(p.durationMinutes), style: AppText.sub),
                if (p.hasWindow)
                  Text(
                    p.window,
                    style: AppText.caption.copyWith(
                      color: AppColors.info,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (p.items.isNotEmpty)
                  Text(
                    '+ ${p.items.map((i) => '${i.qty}× ${i.productName}').join(', ')}',
                    style: AppText.caption.copyWith(
                      color: AppColors.purple,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Fmt.rupiah(p.price),
                style: AppText.moneyBig.copyWith(
                  fontSize: 18,
                  color: AppColors.primaryDark,
                ),
              ),
              Text(
                '≈ ${Fmt.rupiah(hourlyPrice(p.price, p.durationMinutes))}/jam',
                style: AppText.caption,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

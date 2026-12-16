import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/features/devices/device_data.dart';
import 'package:sissi_billing_owner/features/devices/tv_control.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

const _stepDelay = 800;
const _maxSteps = 10;

void openTvControl(BuildContext context, DeviceEntry entry) =>
    showSheet<void>(context, (_) => TvControlSheet(entry: entry));

/// Cara TV berpindah antara PlayStation dan billing. Aplikasi di Android TV
/// membuka input HDMI sendiri; di STB / TV box lewat alat IR, perintah HTTP,
/// atau HDMI-CEC yang dijalankan aplikasi di STB.
class TvControlSheet extends ConsumerStatefulWidget {
  const TvControlSheet({required this.entry, super.key});
  final DeviceEntry entry;

  @override
  ConsumerState<TvControlSheet> createState() => _TvControlSheetState();
}

class _TvControlSheetState extends ConsumerState<TvControlSheet> {
  /// Server lama belum mengenal kontrol TV eksternal.
  late final supported = widget.entry.control != null;
  late final control = TvControl.fromJson(widget.entry.control ?? const {});
  late final host = TextEditingController(text: control.host);
  late String input = widget.entry.device.hdmiInputId;
  String? token;
  bool saving = false;

  /// Kunci perintah yang sedang dijalankan, mis. `learn:ps`.
  String? busy;
  List<({String host, String name})>? found;

  /// Ikuti perubahan realtime (mis. TV baru melaporkan daftar inputnya).
  Device get device =>
      ref
          .read(deviceEntriesProvider)
          .value
          ?.where((e) => e.device.id == widget.entry.device.id)
          .firstOrNull
          ?.device ??
      widget.entry.device;

  bool get outdated =>
      control.external && !supportsTvControl(device.appVersion);
  bool get ready => device.online && !outdated && busy == null;
  bool get canLearn => ready && control.host.trim().isNotEmpty;

  @override
  void dispose() {
    host.dispose();
    super.dispose();
  }

  void setHost(String v) => setState(() => control.host = host.text = v);

  Future<void> save() async {
    setState(() => saving = true);
    final ok = await runDevice(
      context,
      (api) => api.put('/devices/${device.id}', {
        'name': device.name,
        'hdmi_input_id': input,
        if (supported) 'tv_control': control.payload(token),
      }),
      'Pengaturan ${device.name} disimpan',
    );
    if (!mounted) return;
    setState(() => saving = false);
    if (ok) Navigator.pop(context);
  }

  /// Jalankan lewat aplikasi di STB dan tunggu hasilnya; null = gagal.
  Future<Json?> ask(String action, [String? command]) async {
    setState(() => busy = command == null ? action : '$action:$command');
    try {
      final res = await ref.read(apiProvider).post(
        '/devices/${device.id}/tv-control',
        {
          'action': action,
          'command': ?command,
          if (action != 'discover') 'control': control.payload(token),
        },
      );
      return mounted ? (res as Map?)?.cast() ?? const {} : null;
    } on ApiException catch (e) {
      Toast.error('Gagal', e.message);
      return null;
    } finally {
      if (mounted) setState(() => busy = null);
    }
  }

  Future<void> test(String command, String label) async {
    if (await ask('run', command) != null) {
      Toast.success('$label: terkirim', 'Lihat TV-nya, apakah sudah menurut?');
    }
  }

  Future<void> learn(String command, {required bool append}) async {
    final code = (await ask('learn', command))?['code'] as String? ?? '';
    if (code.isEmpty) return;
    setState(() {
      final steps = control.steps(command);
      if (!append) steps.clear();
      steps.add(TvStep(code: code, delayMs: _stepDelay));
    });
    Toast.success('Tombol terekam', 'Tekan Coba untuk memastikan.');
  }

  Future<void> discover() async {
    final res = await ask('discover');
    if (res == null) return;
    final devices = [
      for (final d in (res['devices'] as List?) ?? const [])
        (
          host: (d as Map)['host'] as String? ?? '',
          name: d['name'] as String? ?? '',
        ),
    ];
    setState(() => found = devices);
    if (devices.length == 1) setHost(devices.first.host);
  }

  Future<void> testInput(String id) async {
    setState(() => busy = 'input:$id');
    await runDevice(
      context,
      (api) => api.post('/devices/${device.id}/test-input', {'input_id': id}),
      '${device.name} sedang pindah ke input itu',
    );
    if (mounted) setState(() => busy = null);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(deviceEntriesProvider);
    final d = device;
    final mode = control.mode;
    final problem = control.problem;
    return AppSheet(
      title: 'Input & kontrol TV',
      subtitle:
          '${d.name} · pindah ke PlayStation saat sesi mulai, kembali ke billing saat waktu habis.',
      icon: Icons.settings_input_hdmi_rounded,
      actions: [
        AppButton(
          'Batal',
          kind: ButtonKind.outline,
          onPressed: () => Navigator.pop(context),
        ),
        AppButton(
          'Simpan',
          loading: saving,
          onPressed: problem != null || busy != null ? null : save,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          if (supported)
            Column(
              spacing: 8,
              children: [
                for (final m in tvModes)
                  _Choice(
                    title: m.title,
                    subtitle: m.text,
                    selected: mode == m.value,
                    onTap: () => setState(() => control.mode = m.value),
                  ),
              ],
            ),
          if (outdated)
            _note(
              'Cara ini butuh aplikasi TV versi 1.2.0 ke atas (terpasang: ${d.appVersion.isEmpty ? 'tidak diketahui' : d.appVersion}). Perbarui dulu lewat billing.sissi.id/tv.',
              warning: true,
            )
          else if (control.external && !d.online)
            _note(
              'STB sedang offline. Nyalakan dulu supaya perintah bisa direkam dan dicoba.',
              warning: true,
            ),
          ...switch (mode) {
            '' => _appInputs(d),
            'manual' => [
              _note(
                'Waktu dan layar Waktu Habis tetap jalan di Sissi. Saat waktu habis, kasir yang memindahkan TV ke input STB.',
              ),
            ],
            'broadlink' => _broadlink(),
            'http' => _http(),
            'cec' => _cec(),
            _ => const <Widget>[],
          },
          if (control.external) ..._commands(),
          if (problem != null)
            Text(
              problem,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.danger,
              ),
            ),
        ],
      ),
    );
  }

  Widget _note(String text, {bool warning = false}) => NoticeBox(
    text,
    tone: warning ? Tone.primary : Tone.neutral,
    icon: Icons.info_outline_rounded,
  );

  /// Input HDMI yang dilaporkan Android TV.
  List<Widget> _appInputs(Device d) {
    final inputs = d.hdmiInputs;
    return [
      const Text('Port tempat PlayStation dicolok', style: AppText.bold),
      for (final (id, label, text) in [
        (
          '',
          'Otomatis',
          inputs.isEmpty
              ? 'Input HDMI pertama di TV'
              : 'Input HDMI pertama (${inputs.first.label})',
        ),
        for (final i in inputs) (i.id, i.label, null),
      ])
        _Choice(
          title: label,
          subtitle: text,
          used: d.hdmiInputId == id,
          selected: input == id,
          onTap: () => setState(() => input = id),
          trailing: AppButton(
            'Coba',
            icon: Icons.play_arrow_rounded,
            small: true,
            kind: ButtonKind.outline,
            loading: busy == 'input:$id',
            onPressed: d.online && busy == null ? () => testInput(id) : null,
          ),
        ),
      if (inputs.isEmpty)
        _note(
          !d.online
              ? 'TV sedang offline. Daftar input HDMI muncul begitu TV tersambung.'
              : supported
              ? 'Perangkat ini tidak punya input HDMI, biasanya karena Sissi terpasang di STB atau TV box. Pilih cara lain di atas.'
              : 'TV ini tidak melaporkan input HDMI. Biasanya karena perangkatnya bukan Android TV dengan port HDMI.',
        ),
    ];
  }

  List<Widget> _broadlink() => [
    Field(
      label: 'Alamat IP alat IR',
      hint:
          'Sambungkan alat ke WiFi lewat aplikasi Broadlink dan matikan Kunci perangkat. Tetapkan IP-nya di router supaya tidak berubah.',
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: AppInput(
              controller: host,
              hint: '192.168.1.60',
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (v) => setState(() => control.host = v),
            ),
          ),
          AppButton(
            'Cari alat',
            icon: Icons.search_rounded,
            kind: ButtonKind.outline,
            loading: busy == 'discover',
            onPressed: ready ? discover : null,
          ),
        ],
      ),
    ),
    if (found != null)
      if (found!.isEmpty)
        const Text(
          'Tidak ditemukan. Pastikan alat menyala dan satu WiFi dengan STB, atau ketik alamatnya.',
          style: AppText.sub,
        )
      else
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final f in found!)
              ChoiceTag(
                '${f.name} · ${f.host}',
                selected: f.host == control.host,
                onTap: () => setHost(f.host),
              ),
          ],
        ),
  ];

  List<Widget> _http() => [
    _note(
      'Perintah dikirim oleh STB, jadi alamat WiFi rental (192.168.x.x) bisa dipakai. Contoh:\n'
      'GET http://192.168.1.60/cm?cmnd=IRSend {"Protocol":"NEC","Bits":32,"Data":"0x20DF10EF"}\n'
      'POST http://192.168.1.61/button/tv_hdmi_1/press',
    ),
    Field(
      label: 'Token (opsional)',
      hint: control.tokenSet && token == null
          ? 'Tersimpan. Kosongkan bila tidak diubah.'
          : 'Dikirim sebagai header Authorization, mis. untuk Home Assistant.',
      child: AppInput(
        obscure: true,
        hint: control.tokenSet ? '••••••••' : null,
        onChanged: (v) => setState(() => token = v.isEmpty ? null : v),
      ),
    ),
  ];

  List<Widget> _cec() => [
    _note(
      'Kebanyakan STB menutup akses HDMI-CEC untuk aplikasi. Tekan Coba di bawah: bila gagal, pakai alat IR. Nyalakan juga CEC di STB dan di TV.',
      warning: true,
    ),
    Row(
      spacing: 12,
      children: [
        for (final (label, value, set) in [
          (
            'PlayStation di',
            control.psPort,
            (int v) => control.psPort = v,
          ),
          ('STB di', control.stbPort, (int v) => control.stbPort = v),
        ])
          Expanded(
            child: Field(
              label: label,
              child: AppSelect(
                value: value,
                hint: 'Pilih port',
                options: {for (var n = 1; n <= 4; n++) n: 'HDMI $n'},
                onChanged: (v) => setState(() => set(v)),
              ),
            ),
          ),
      ],
    ),
  ];

  List<Widget> _commands() => [
    for (final c in tvCommands) _command(c.key, c.label, c.hint),
    Text(
      '${control.mode == 'cec' ? '' : 'Remote punya tombol langsung HDMI 1 / HDMI 2? Pakai itu. Kalau harus lewat menu Source, tambahkan tombolnya satu per satu sesuai urutan. '}'
      'Nyala/mati otomatis diatur di Stasiun & Tarif → stasiun → Kontrol Daya, pilih Lewat TV / STB.',
      style: AppText.caption,
    ),
    if (control.mode != 'cec')
      SwitchRow(
        title: 'Tombol daya remote hanya satu',
        subtitle:
            'Nyala dan mati memakai tombol yang sama. Rekam tombol itu untuk keduanya.',
        value: control.powerToggle,
        onChanged: (v) => setState(() => control.powerToggle = v),
      ),
    Field(
      label: 'Waktu TV menyala sampai siap (detik)',
      hint:
          'Setelah TV dinyalakan, Sissi menunggu selama ini sebelum memilih input.',
      child: AppInput(
        initial: control.wakeDelaySec == 0 ? '' : '${control.wakeDelaySec}',
        hint: '8',
        digitsOnly: true,
        maxLength: 2,
        onChanged: (v) =>
            control.wakeDelaySec = (int.tryParse(v) ?? 0).clamp(0, 60),
      ),
    ),
    _note(
      'Selama TV di input PlayStation, peringatan sisa waktu dari STB tidak terlihat di atas game. Di PS, matikan Tautan Perangkat HDMI supaya PS tidak merebut layar setelah waktu habis.',
    ),
  ];

  Widget _command(String key, String label, String hint) {
    final ir = control.mode == 'broadlink';
    final steps = control.steps(key);
    final learning = busy == 'learn:$key';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: learning ? AppColors.primary : AppColors.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: AppText.bold),
                    Text(
                      learning
                          ? 'Arahkan remote TV ke alat IR, lalu tekan tombolnya…'
                          : hint,
                      style: AppText.caption.copyWith(
                        color: learning ? AppColors.primaryDark : null,
                      ),
                    ),
                  ],
                ),
              ),
              if (ir && steps.isNotEmpty)
                Pill('${steps.length} tombol', tone: Tone.success),
            ],
          ),
          if (control.mode != 'cec')
            for (final (i, s) in steps.indexed)
              if (!ir || steps.length > 1) _step(steps, i, s),
          Row(
            spacing: 8,
            children: [
              if (ir)
                Expanded(
                  child: AppButton(
                    steps.isEmpty ? 'Rekam' : 'Rekam ulang',
                    icon: Icons.settings_remote_outlined,
                    small: true,
                    kind: ButtonKind.outline,
                    loading: learning,
                    onPressed: canLearn
                        ? () => learn(key, append: false)
                        : null,
                  ),
                ),
              Expanded(
                child: AppButton(
                  'Coba',
                  icon: Icons.play_arrow_rounded,
                  small: true,
                  kind: ButtonKind.outline,
                  loading: busy == 'run:$key',
                  onPressed: ready && control.configured(key)
                      ? () => test(key, label)
                      : null,
                ),
              ),
            ],
          ),
          if (control.mode == 'http' || (ir && steps.isNotEmpty))
            AppButton(
              ir
                  ? 'Rekam tombol berikutnya'
                  : steps.isEmpty
                  ? 'Isi perintah'
                  : 'Tambah langkah',
              icon: Icons.add_rounded,
              small: true,
              kind: ButtonKind.soft,
              onPressed: steps.length >= _maxSteps || (ir && !canLearn)
                  ? null
                  : ir
                  ? () => learn(key, append: true)
                  : () => setState(
                      () => steps.add(
                        TvStep(method: 'GET', url: '', delayMs: _stepDelay),
                      ),
                    ),
            ),
        ],
      ),
    );
  }

  Widget _step(List<TvStep> steps, int i, TvStep s) {
    final ir = control.mode == 'broadlink';
    final many = steps.length > 1;
    final method = s.method ?? 'GET';
    return Column(
      key: ObjectKey(s),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            if (ir)
              Expanded(child: Text('Tombol ke-${i + 1}', style: AppText.sub))
            else ...[
              if (many) Text('${i + 1}.', style: AppText.bold),
              SizedBox(
                width: 104,
                child: AppSelect(
                  value: method,
                  options: const {'GET': 'GET', 'POST': 'POST', 'PUT': 'PUT'},
                  onChanged: (v) => setState(() => s.method = v),
                ),
              ),
              const Spacer(),
            ],
            IconButton(
              tooltip: 'Hapus langkah',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.delete_outline_rounded,
                size: 20,
                color: AppColors.danger,
              ),
              onPressed: () => setState(() => steps.remove(s)),
            ),
          ],
        ),
        if (!ir)
          AppInput(
            initial: s.url,
            hint: 'http://192.168.1.60/…',
            keyboard: TextInputType.url,
            onChanged: (v) => setState(() => s.url = v),
          ),
        if (!ir && method != 'GET')
          AppInput(
            initial: s.body,
            hint: 'Isi / JSON (opsional), mis. {"entity_id":"script.tv_ps"}',
            onChanged: (v) => s.body = v,
          ),
        if (many && i < steps.length - 1)
          Row(
            spacing: 8,
            children: [
              const Expanded(
                child: Text(
                  'Jeda sebelum langkah berikutnya',
                  style: AppText.caption,
                ),
              ),
              SizedBox(
                width: 78,
                child: AppInput(
                  initial: '${s.delayMs ?? 0}',
                  digitsOnly: true,
                  maxLength: 5,
                  onChanged: (v) =>
                      s.delayMs = (int.tryParse(v) ?? 0).clamp(0, 10000),
                ),
              ),
              const Text('ms', style: AppText.caption),
            ],
          ),
      ],
    );
  }
}

/// Baris pilihan tunggal dengan bulatan di kiri.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.used = false,
  });
  final String title;
  final String? subtitle;
  final bool selected;

  /// Pilihan yang sedang tersimpan di server.
  final bool used;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    child: Material(
      color: selected ? AppColors.peach : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.line,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            spacing: 10,
            children: [
              Icon(
                selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 20,
                color: selected ? AppColors.primary : AppColors.muted,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        Flexible(child: Text(title, style: AppText.bold)),
                        if (used) const Pill('Dipakai', tone: Tone.success),
                      ],
                    ),
                    if (subtitle != null)
                      Text(subtitle!, style: AppText.caption),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    ),
  );
}

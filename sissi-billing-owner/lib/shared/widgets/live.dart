import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';

/// Membangun ulang tiap [every] dengan jam server — untuk hitung mundur &
/// tagihan berjalan. Pakai sekecil mungkin (hanya teks/cincin yang berubah).
class Live extends StatefulWidget {
  const Live({
    required this.builder,
    this.every = const Duration(seconds: 1),
    super.key,
  });
  final Widget Function(BuildContext context, DateTime now) builder;
  final Duration every;

  @override
  State<Live> createState() => _LiveState();
}

class _LiveState extends State<Live> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.every, (_) {
      if (mounted && TickerMode.valuesOf(context).enabled) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, serverNow());
}

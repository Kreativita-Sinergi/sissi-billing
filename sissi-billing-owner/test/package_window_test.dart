import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/utils/package_window.dart';

DateTime _at(String iso) => DateTime.parse('$iso:00+07:00');

/// Kasus yang sama dengan `packageWindow.test.ts` di web.
void main() {
  const pagi = RentalPackage(
    id: 'p',
    availableDays: [1, 2, 3, 4, 5],
    availableStart: 510,
    availableEnd: 690,
  );
  const malam = RentalPackage(
    id: 'm',
    availableDays: [5],
    availableStart: 1320,
    availableEnd: 120,
  );

  test('jam mulai dibatasi di zona waktu rental', () {
    expect(pagi.isOpenAt(_at('2026-12-14T08:29')), isFalse);
    expect(pagi.isOpenAt(_at('2026-12-14T08:30')), isTrue);
    expect(pagi.isOpenAt(_at('2026-12-18T11:29')), isTrue);
    expect(pagi.isOpenAt(_at('2026-12-18T11:30')), isFalse);
    expect(pagi.isOpenAt(_at('2026-12-19T09:00')), isFalse);
  });

  test('melewati tengah malam', () {
    expect(malam.isOpenAt(_at('2026-12-18T23:00')), isTrue);
    expect(malam.isOpenAt(_at('2026-12-19T01:59')), isTrue);
    expect(malam.isOpenAt(_at('2026-12-18T01:00')), isFalse);
  });

  test('tanpa hari = selalu berlaku', () {
    const p = RentalPackage(id: 'x');
    expect(p.isOpenAt(_at('2026-12-19T03:00')), isTrue);
    expect(p.window, '');
  });

  test('label', () {
    expect(pagi.window, 'Senin–Jumat 08.30–11.30');
    expect(windowLabel([7, 6], 0, 0), 'Sabtu, Minggu');
  });
}

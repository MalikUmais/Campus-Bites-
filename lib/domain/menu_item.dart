import 'package:freezed_annotation/freezed_annotation.dart';

part 'menu_item.freezed.dart';
part 'menu_item.g.dart';

@freezed
abstract class MenuPortion with _$MenuPortion {
  const factory MenuPortion({required String name, required int priceMinor}) =
      _MenuPortion;

  factory MenuPortion.fromJson(Map<String, dynamic> json) =>
      _$MenuPortionFromJson(json);
}

@freezed
abstract class MenuItem with _$MenuItem {
  const factory MenuItem({
    required String id,
    required String name,
    required String category,
    required String description,
    required bool available,
    required bool published,
    required List<MenuPortion> portions,
  }) = _MenuItem;

  factory MenuItem.fromJson(Map<String, dynamic> json) =>
      _$MenuItemFromJson(json);
}

@Freezed(toJson: false)
abstract class MenuSnapshot with _$MenuSnapshot {
  const factory MenuSnapshot({
    required String cafeId,
    required String version,
    required List<MenuItem> items,
  }) = _MenuSnapshot;

  factory MenuSnapshot.fromJson(Map<String, dynamic> json) =>
      _$MenuSnapshotFromJson(json);
}

String formatPrice(int minor) =>
    'PKR ${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}';

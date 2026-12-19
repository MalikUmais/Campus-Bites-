// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'menu_item.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_MenuPortion _$MenuPortionFromJson(Map<String, dynamic> json) => _MenuPortion(
  name: json['name'] as String,
  priceMinor: (json['priceMinor'] as num).toInt(),
);

Map<String, dynamic> _$MenuPortionToJson(_MenuPortion instance) =>
    <String, dynamic>{'name': instance.name, 'priceMinor': instance.priceMinor};

_MenuItem _$MenuItemFromJson(Map<String, dynamic> json) => _MenuItem(
  id: json['id'] as String,
  name: json['name'] as String,
  category: json['category'] as String,
  description: json['description'] as String,
  available: json['available'] as bool,
  published: json['published'] as bool,
  portions: (json['portions'] as List<dynamic>)
      .map((e) => MenuPortion.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$MenuItemToJson(_MenuItem instance) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'category': instance.category,
  'description': instance.description,
  'available': instance.available,
  'published': instance.published,
  'portions': instance.portions,
};

_MenuSnapshot _$MenuSnapshotFromJson(Map<String, dynamic> json) =>
    _MenuSnapshot(
      cafeId: json['cafeId'] as String,
      version: json['version'] as String,
      items: (json['items'] as List<dynamic>)
          .map((e) => MenuItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

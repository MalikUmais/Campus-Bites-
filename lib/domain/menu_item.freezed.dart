// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'menu_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$MenuPortion {

 String get name; int get priceMinor;
/// Create a copy of MenuPortion
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MenuPortionCopyWith<MenuPortion> get copyWith => _$MenuPortionCopyWithImpl<MenuPortion>(this as MenuPortion, _$identity);

  /// Serializes this MenuPortion to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as MenuPortion;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MenuPortion&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.priceMinor, _this.priceMinor) || other.priceMinor == _this.priceMinor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MenuPortion;
  return Object.hash(runtimeType,_this.name,_this.priceMinor);
}

@override
String toString() {
  final _this = this as MenuPortion;
  return 'MenuPortion(name: ${_this.name}, priceMinor: ${_this.priceMinor})';
}


}

/// @nodoc
abstract mixin class $MenuPortionCopyWith<$Res>  {
  factory $MenuPortionCopyWith(MenuPortion value, $Res Function(MenuPortion) _then) = _$MenuPortionCopyWithImpl;
@useResult
$Res call({
 String name, int priceMinor
});




}
/// @nodoc
class _$MenuPortionCopyWithImpl<$Res>
    implements $MenuPortionCopyWith<$Res> {
  _$MenuPortionCopyWithImpl(this._self, this._then);

  final MenuPortion _self;
  final $Res Function(MenuPortion) _then;

/// Create a copy of MenuPortion
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? priceMinor = null,}) {
  return _then(MenuPortion(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,priceMinor: null == priceMinor ? _self.priceMinor : priceMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [MenuPortion].
extension MenuPortionPatterns on MenuPortion {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MenuPortion value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MenuPortion() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MenuPortion value)  $default,){
final _that = this;
switch (_that) {
case _MenuPortion():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MenuPortion value)?  $default,){
final _that = this;
switch (_that) {
case _MenuPortion() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  int priceMinor)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MenuPortion() when $default != null:
return $default(_that.name,_that.priceMinor);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  int priceMinor)  $default,) {final _that = this;
switch (_that) {
case _MenuPortion():
return $default(_that.name,_that.priceMinor);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  int priceMinor)?  $default,) {final _that = this;
switch (_that) {
case _MenuPortion() when $default != null:
return $default(_that.name,_that.priceMinor);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MenuPortion implements MenuPortion {
  const _MenuPortion({required this.name, required this.priceMinor});
  factory _MenuPortion.fromJson(Map<String, dynamic> json) => _$MenuPortionFromJson(json);

@override final  String name;
@override final  int priceMinor;

/// Create a copy of MenuPortion
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MenuPortionCopyWith<_MenuPortion> get copyWith => __$MenuPortionCopyWithImpl<_MenuPortion>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MenuPortionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MenuPortion&&(identical(other.name, name) || other.name == name)&&(identical(other.priceMinor, priceMinor) || other.priceMinor == priceMinor));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,priceMinor);
}

@override
String toString() {
    return 'MenuPortion(name: $name, priceMinor: $priceMinor)';
}


}

/// @nodoc
abstract mixin class _$MenuPortionCopyWith<$Res> implements $MenuPortionCopyWith<$Res> {
  factory _$MenuPortionCopyWith(_MenuPortion value, $Res Function(_MenuPortion) _then) = __$MenuPortionCopyWithImpl;
@override @useResult
$Res call({
 String name, int priceMinor
});




}
/// @nodoc
class __$MenuPortionCopyWithImpl<$Res>
    implements _$MenuPortionCopyWith<$Res> {
  __$MenuPortionCopyWithImpl(this._self, this._then);

  final _MenuPortion _self;
  final $Res Function(_MenuPortion) _then;

/// Create a copy of MenuPortion
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? priceMinor = null,}) {
  return _then(_MenuPortion(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,priceMinor: null == priceMinor ? _self.priceMinor : priceMinor // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$MenuItem {

 String get id; String get name; String get category; String get description; bool get available; bool get published; List<MenuPortion> get portions;
/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MenuItemCopyWith<MenuItem> get copyWith => _$MenuItemCopyWithImpl<MenuItem>(this as MenuItem, _$identity);

  /// Serializes this MenuItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as MenuItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MenuItem&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.category, _this.category) || other.category == _this.category)&&(identical(other.description, _this.description) || other.description == _this.description)&&(identical(other.available, _this.available) || other.available == _this.available)&&(identical(other.published, _this.published) || other.published == _this.published)&&const DeepCollectionEquality().equals(other.portions, _this.portions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MenuItem;
  return Object.hash(runtimeType,_this.id,_this.name,_this.category,_this.description,_this.available,_this.published,const DeepCollectionEquality().hash(_this.portions));
}

@override
String toString() {
  final _this = this as MenuItem;
  return 'MenuItem(id: ${_this.id}, name: ${_this.name}, category: ${_this.category}, description: ${_this.description}, available: ${_this.available}, published: ${_this.published}, portions: ${_this.portions})';
}


}

/// @nodoc
abstract mixin class $MenuItemCopyWith<$Res>  {
  factory $MenuItemCopyWith(MenuItem value, $Res Function(MenuItem) _then) = _$MenuItemCopyWithImpl;
@useResult
$Res call({
 String id, String name, String category, String description, bool available, bool published, List<MenuPortion> portions
});




}
/// @nodoc
class _$MenuItemCopyWithImpl<$Res>
    implements $MenuItemCopyWith<$Res> {
  _$MenuItemCopyWithImpl(this._self, this._then);

  final MenuItem _self;
  final $Res Function(MenuItem) _then;

/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? category = null,Object? description = null,Object? available = null,Object? published = null,Object? portions = null,}) {
  return _then(MenuItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,available: null == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as bool,published: null == published ? _self.published : published // ignore: cast_nullable_to_non_nullable
as bool,portions: null == portions ? _self.portions : portions // ignore: cast_nullable_to_non_nullable
as List<MenuPortion>,
  ));
}

}


/// Adds pattern-matching-related methods to [MenuItem].
extension MenuItemPatterns on MenuItem {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MenuItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MenuItem value)  $default,){
final _that = this;
switch (_that) {
case _MenuItem():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MenuItem value)?  $default,){
final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String category,  String description,  bool available,  bool published,  List<MenuPortion> portions)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
return $default(_that.id,_that.name,_that.category,_that.description,_that.available,_that.published,_that.portions);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String category,  String description,  bool available,  bool published,  List<MenuPortion> portions)  $default,) {final _that = this;
switch (_that) {
case _MenuItem():
return $default(_that.id,_that.name,_that.category,_that.description,_that.available,_that.published,_that.portions);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String category,  String description,  bool available,  bool published,  List<MenuPortion> portions)?  $default,) {final _that = this;
switch (_that) {
case _MenuItem() when $default != null:
return $default(_that.id,_that.name,_that.category,_that.description,_that.available,_that.published,_that.portions);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _MenuItem implements MenuItem {
  const _MenuItem({required this.id, required this.name, required this.category, required this.description, required this.available, required this.published, required  List<MenuPortion> portions}): _portions = portions;
  factory _MenuItem.fromJson(Map<String, dynamic> json) => _$MenuItemFromJson(json);

@override final  String id;
@override final  String name;
@override final  String category;
@override final  String description;
@override final  bool available;
@override final  bool published;
 final  List<MenuPortion> _portions;
@override List<MenuPortion> get portions {
  if (_portions is EqualUnmodifiableListView) return _portions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_portions);
}


/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MenuItemCopyWith<_MenuItem> get copyWith => __$MenuItemCopyWithImpl<_MenuItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MenuItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MenuItem&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.category, category) || other.category == category)&&(identical(other.description, description) || other.description == description)&&(identical(other.available, available) || other.available == available)&&(identical(other.published, published) || other.published == published)&&const DeepCollectionEquality().equals(other.portions, _portions));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,category,description,available,published,const DeepCollectionEquality().hash(_portions));
}

@override
String toString() {
    return 'MenuItem(id: $id, name: $name, category: $category, description: $description, available: $available, published: $published, portions: $portions)';
}


}

/// @nodoc
abstract mixin class _$MenuItemCopyWith<$Res> implements $MenuItemCopyWith<$Res> {
  factory _$MenuItemCopyWith(_MenuItem value, $Res Function(_MenuItem) _then) = __$MenuItemCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String category, String description, bool available, bool published, List<MenuPortion> portions
});




}
/// @nodoc
class __$MenuItemCopyWithImpl<$Res>
    implements _$MenuItemCopyWith<$Res> {
  __$MenuItemCopyWithImpl(this._self, this._then);

  final _MenuItem _self;
  final $Res Function(_MenuItem) _then;

/// Create a copy of MenuItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? category = null,Object? description = null,Object? available = null,Object? published = null,Object? portions = null,}) {
  return _then(_MenuItem(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,category: null == category ? _self.category : category // ignore: cast_nullable_to_non_nullable
as String,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,available: null == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as bool,published: null == published ? _self.published : published // ignore: cast_nullable_to_non_nullable
as bool,portions: null == portions ? _self._portions : portions // ignore: cast_nullable_to_non_nullable
as List<MenuPortion>,
  ));
}


}


/// @nodoc
mixin _$MenuSnapshot {

 String get cafeId; String get version; List<MenuItem> get items;
/// Create a copy of MenuSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MenuSnapshotCopyWith<MenuSnapshot> get copyWith => _$MenuSnapshotCopyWithImpl<MenuSnapshot>(this as MenuSnapshot, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MenuSnapshot;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MenuSnapshot&&(identical(other.cafeId, _this.cafeId) || other.cafeId == _this.cafeId)&&(identical(other.version, _this.version) || other.version == _this.version)&&const DeepCollectionEquality().equals(other.items, _this.items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as MenuSnapshot;
  return Object.hash(runtimeType,_this.cafeId,_this.version,const DeepCollectionEquality().hash(_this.items));
}

@override
String toString() {
  final _this = this as MenuSnapshot;
  return 'MenuSnapshot(cafeId: ${_this.cafeId}, version: ${_this.version}, items: ${_this.items})';
}


}

/// @nodoc
abstract mixin class $MenuSnapshotCopyWith<$Res>  {
  factory $MenuSnapshotCopyWith(MenuSnapshot value, $Res Function(MenuSnapshot) _then) = _$MenuSnapshotCopyWithImpl;
@useResult
$Res call({
 String cafeId, String version, List<MenuItem> items
});




}
/// @nodoc
class _$MenuSnapshotCopyWithImpl<$Res>
    implements $MenuSnapshotCopyWith<$Res> {
  _$MenuSnapshotCopyWithImpl(this._self, this._then);

  final MenuSnapshot _self;
  final $Res Function(MenuSnapshot) _then;

/// Create a copy of MenuSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? cafeId = null,Object? version = null,Object? items = null,}) {
  return _then(MenuSnapshot(
cafeId: null == cafeId ? _self.cafeId : cafeId // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as List<MenuItem>,
  ));
}

}


/// Adds pattern-matching-related methods to [MenuSnapshot].
extension MenuSnapshotPatterns on MenuSnapshot {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _MenuSnapshot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _MenuSnapshot() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _MenuSnapshot value)  $default,){
final _that = this;
switch (_that) {
case _MenuSnapshot():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _MenuSnapshot value)?  $default,){
final _that = this;
switch (_that) {
case _MenuSnapshot() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String cafeId,  String version,  List<MenuItem> items)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _MenuSnapshot() when $default != null:
return $default(_that.cafeId,_that.version,_that.items);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String cafeId,  String version,  List<MenuItem> items)  $default,) {final _that = this;
switch (_that) {
case _MenuSnapshot():
return $default(_that.cafeId,_that.version,_that.items);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String cafeId,  String version,  List<MenuItem> items)?  $default,) {final _that = this;
switch (_that) {
case _MenuSnapshot() when $default != null:
return $default(_that.cafeId,_that.version,_that.items);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable(createToJson: false)

class _MenuSnapshot implements MenuSnapshot {
  const _MenuSnapshot({required this.cafeId, required this.version, required  List<MenuItem> items}): _items = items;
  factory _MenuSnapshot.fromJson(Map<String, dynamic> json) => _$MenuSnapshotFromJson(json);

@override final  String cafeId;
@override final  String version;
 final  List<MenuItem> _items;
@override List<MenuItem> get items {
  if (_items is EqualUnmodifiableListView) return _items;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_items);
}


/// Create a copy of MenuSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MenuSnapshotCopyWith<_MenuSnapshot> get copyWith => __$MenuSnapshotCopyWithImpl<_MenuSnapshot>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _MenuSnapshot&&(identical(other.cafeId, cafeId) || other.cafeId == cafeId)&&(identical(other.version, version) || other.version == version)&&const DeepCollectionEquality().equals(other.items, _items));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,cafeId,version,const DeepCollectionEquality().hash(_items));
}

@override
String toString() {
    return 'MenuSnapshot(cafeId: $cafeId, version: $version, items: $items)';
}


}

/// @nodoc
abstract mixin class _$MenuSnapshotCopyWith<$Res> implements $MenuSnapshotCopyWith<$Res> {
  factory _$MenuSnapshotCopyWith(_MenuSnapshot value, $Res Function(_MenuSnapshot) _then) = __$MenuSnapshotCopyWithImpl;
@override @useResult
$Res call({
 String cafeId, String version, List<MenuItem> items
});




}
/// @nodoc
class __$MenuSnapshotCopyWithImpl<$Res>
    implements _$MenuSnapshotCopyWith<$Res> {
  __$MenuSnapshotCopyWithImpl(this._self, this._then);

  final _MenuSnapshot _self;
  final $Res Function(_MenuSnapshot) _then;

/// Create a copy of MenuSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? cafeId = null,Object? version = null,Object? items = null,}) {
  return _then(_MenuSnapshot(
cafeId: null == cafeId ? _self.cafeId : cafeId // ignore: cast_nullable_to_non_nullable
as String,version: null == version ? _self.version : version // ignore: cast_nullable_to_non_nullable
as String,items: null == items ? _self._items : items // ignore: cast_nullable_to_non_nullable
as List<MenuItem>,
  ));
}


}

// dart format on

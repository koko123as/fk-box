// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of '../core.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SetupParams {

@JsonKey(includeToJson: false, includeFromJson: false) SetupBase? get base;@JsonKey(name: 'selection') Map<String, String> get selectedMap; CoreOptions get options;/// As `config.apply` takes it, since Android hands these params on as they are.
@JsonKey(includeIfNull: false) Map<String, Object?>? get host;
/// Create a copy of SetupParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetupParamsCopyWith<SetupParams> get copyWith => _$SetupParamsCopyWithImpl<SetupParams>(this as SetupParams, _$identity);

  /// Serializes this SetupParams to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as SetupParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetupParams&&(identical(other.base, _this.base) || other.base == _this.base)&&const DeepCollectionEquality().equals(other.selectedMap, _this.selectedMap)&&(identical(other.options, _this.options) || other.options == _this.options)&&const DeepCollectionEquality().equals(other.host, _this.host));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as SetupParams;
  return Object.hash(runtimeType,_this.base,const DeepCollectionEquality().hash(_this.selectedMap),_this.options,const DeepCollectionEquality().hash(_this.host));
}

@override
String toString() {
  final _this = this as SetupParams;
  return 'SetupParams(base: ${_this.base}, selectedMap: ${_this.selectedMap}, options: ${_this.options}, host: ${_this.host})';
}


}

/// @nodoc
abstract mixin class $SetupParamsCopyWith<$Res>  {
  factory $SetupParamsCopyWith(SetupParams value, $Res Function(SetupParams) _then) = _$SetupParamsCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeToJson: false, includeFromJson: false) SetupBase? base,@JsonKey(name: 'selection') Map<String, String> selectedMap, CoreOptions options,@JsonKey(includeIfNull: false) Map<String, Object?>? host
});


$SetupBaseCopyWith<$Res>? get base;$CoreOptionsCopyWith<$Res> get options;

}
/// @nodoc
class _$SetupParamsCopyWithImpl<$Res>
    implements $SetupParamsCopyWith<$Res> {
  _$SetupParamsCopyWithImpl(this._self, this._then);

  final SetupParams _self;
  final $Res Function(SetupParams) _then;

/// Create a copy of SetupParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? base = freezed,Object? selectedMap = null,Object? options = null,Object? host = freezed,}) {
  return _then(SetupParams(
base: freezed == base ? _self.base : base // ignore: cast_nullable_to_non_nullable
as SetupBase?,selectedMap: null == selectedMap ? _self.selectedMap : selectedMap // ignore: cast_nullable_to_non_nullable
as Map<String, String>,options: null == options ? _self.options : options // ignore: cast_nullable_to_non_nullable
as CoreOptions,host: freezed == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,
  ));
}
/// Create a copy of SetupParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SetupBaseCopyWith<$Res>? get base {
    if (_self.base == null) {
    return null;
  }

  return $SetupBaseCopyWith<$Res>(_self.base!, (value) {
    return _then(_self.copyWith(base: value));
  });
}/// Create a copy of SetupParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoreOptionsCopyWith<$Res> get options {
  
  return $CoreOptionsCopyWith<$Res>(_self.options, (value) {
    return _then(_self.copyWith(options: value));
  });
}
}


/// Adds pattern-matching-related methods to [SetupParams].
extension SetupParamsPatterns on SetupParams {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SetupParams value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SetupParams() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SetupParams value)  $default,){
final _that = this;
switch (_that) {
case _SetupParams():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SetupParams value)?  $default,){
final _that = this;
switch (_that) {
case _SetupParams() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false, includeFromJson: false)  SetupBase? base, @JsonKey(name: 'selection')  Map<String, String> selectedMap,  CoreOptions options, @JsonKey(includeIfNull: false)  Map<String, Object?>? host)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SetupParams() when $default != null:
return $default(_that.base,_that.selectedMap,_that.options,_that.host);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false, includeFromJson: false)  SetupBase? base, @JsonKey(name: 'selection')  Map<String, String> selectedMap,  CoreOptions options, @JsonKey(includeIfNull: false)  Map<String, Object?>? host)  $default,) {final _that = this;
switch (_that) {
case _SetupParams():
return $default(_that.base,_that.selectedMap,_that.options,_that.host);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeToJson: false, includeFromJson: false)  SetupBase? base, @JsonKey(name: 'selection')  Map<String, String> selectedMap,  CoreOptions options, @JsonKey(includeIfNull: false)  Map<String, Object?>? host)?  $default,) {final _that = this;
switch (_that) {
case _SetupParams() when $default != null:
return $default(_that.base,_that.selectedMap,_that.options,_that.host);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SetupParams implements SetupParams {
  const _SetupParams({@JsonKey(includeToJson: false, includeFromJson: false) this.base, @JsonKey(name: 'selection') required  Map<String, String> selectedMap, required this.options, @JsonKey(includeIfNull: false)  Map<String, Object?>? host}): _selectedMap = selectedMap,_host = host;
  factory _SetupParams.fromJson(Map<String, dynamic> json) => _$SetupParamsFromJson(json);

@override@JsonKey(includeToJson: false, includeFromJson: false) final  SetupBase? base;
 final  Map<String, String> _selectedMap;
@override@JsonKey(name: 'selection') Map<String, String> get selectedMap {
  if (_selectedMap is EqualUnmodifiableMapView) return _selectedMap;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_selectedMap);
}

@override final  CoreOptions options;
/// As `config.apply` takes it, since Android hands these params on as they are.
 final  Map<String, Object?>? _host;
/// As `config.apply` takes it, since Android hands these params on as they are.
@override@JsonKey(includeIfNull: false) Map<String, Object?>? get host {
  final value = _host;
  if (value == null) return null;
  if (_host is EqualUnmodifiableMapView) return _host;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of SetupParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SetupParamsCopyWith<_SetupParams> get copyWith => __$SetupParamsCopyWithImpl<_SetupParams>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SetupParamsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SetupParams&&(identical(other.base, base) || other.base == base)&&const DeepCollectionEquality().equals(other.selectedMap, _selectedMap)&&(identical(other.options, options) || other.options == options)&&const DeepCollectionEquality().equals(other.host, _host));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,base,const DeepCollectionEquality().hash(_selectedMap),options,const DeepCollectionEquality().hash(_host));
}

@override
String toString() {
    return 'SetupParams(base: $base, selectedMap: $selectedMap, options: $options, host: $host)';
}


}

/// @nodoc
abstract mixin class _$SetupParamsCopyWith<$Res> implements $SetupParamsCopyWith<$Res> {
  factory _$SetupParamsCopyWith(_SetupParams value, $Res Function(_SetupParams) _then) = __$SetupParamsCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeToJson: false, includeFromJson: false) SetupBase? base,@JsonKey(name: 'selection') Map<String, String> selectedMap, CoreOptions options,@JsonKey(includeIfNull: false) Map<String, Object?>? host
});


@override $SetupBaseCopyWith<$Res>? get base;@override $CoreOptionsCopyWith<$Res> get options;

}
/// @nodoc
class __$SetupParamsCopyWithImpl<$Res>
    implements _$SetupParamsCopyWith<$Res> {
  __$SetupParamsCopyWithImpl(this._self, this._then);

  final _SetupParams _self;
  final $Res Function(_SetupParams) _then;

/// Create a copy of SetupParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? base = freezed,Object? selectedMap = null,Object? options = null,Object? host = freezed,}) {
  return _then(_SetupParams(
base: freezed == base ? _self.base : base // ignore: cast_nullable_to_non_nullable
as SetupBase?,selectedMap: null == selectedMap ? _self._selectedMap : selectedMap // ignore: cast_nullable_to_non_nullable
as Map<String, String>,options: null == options ? _self.options : options // ignore: cast_nullable_to_non_nullable
as CoreOptions,host: freezed == host ? _self._host : host // ignore: cast_nullable_to_non_nullable
as Map<String, Object?>?,
  ));
}

/// Create a copy of SetupParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SetupBaseCopyWith<$Res>? get base {
    if (_self.base == null) {
    return null;
  }

  return $SetupBaseCopyWith<$Res>(_self.base!, (value) {
    return _then(_self.copyWith(base: value));
  });
}/// Create a copy of SetupParams
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CoreOptionsCopyWith<$Res> get options {
  
  return $CoreOptionsCopyWith<$Res>(_self.options, (value) {
    return _then(_self.copyWith(options: value));
  });
}
}


/// @nodoc
mixin _$CoreOptions {

 String get testUrl; bool get skipCertVerify; int get delayTestTimeout;
/// Create a copy of CoreOptions
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CoreOptionsCopyWith<CoreOptions> get copyWith => _$CoreOptionsCopyWithImpl<CoreOptions>(this as CoreOptions, _$identity);

  /// Serializes this CoreOptions to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as CoreOptions;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CoreOptions&&(identical(other.testUrl, _this.testUrl) || other.testUrl == _this.testUrl)&&(identical(other.skipCertVerify, _this.skipCertVerify) || other.skipCertVerify == _this.skipCertVerify)&&(identical(other.delayTestTimeout, _this.delayTestTimeout) || other.delayTestTimeout == _this.delayTestTimeout));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as CoreOptions;
  return Object.hash(runtimeType,_this.testUrl,_this.skipCertVerify,_this.delayTestTimeout);
}

@override
String toString() {
  final _this = this as CoreOptions;
  return 'CoreOptions(testUrl: ${_this.testUrl}, skipCertVerify: ${_this.skipCertVerify}, delayTestTimeout: ${_this.delayTestTimeout})';
}


}

/// @nodoc
abstract mixin class $CoreOptionsCopyWith<$Res>  {
  factory $CoreOptionsCopyWith(CoreOptions value, $Res Function(CoreOptions) _then) = _$CoreOptionsCopyWithImpl;
@useResult
$Res call({
 String testUrl, bool skipCertVerify, int delayTestTimeout
});




}
/// @nodoc
class _$CoreOptionsCopyWithImpl<$Res>
    implements $CoreOptionsCopyWith<$Res> {
  _$CoreOptionsCopyWithImpl(this._self, this._then);

  final CoreOptions _self;
  final $Res Function(CoreOptions) _then;

/// Create a copy of CoreOptions
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? testUrl = null,Object? skipCertVerify = null,Object? delayTestTimeout = null,}) {
  return _then(CoreOptions(
testUrl: null == testUrl ? _self.testUrl : testUrl // ignore: cast_nullable_to_non_nullable
as String,skipCertVerify: null == skipCertVerify ? _self.skipCertVerify : skipCertVerify // ignore: cast_nullable_to_non_nullable
as bool,delayTestTimeout: null == delayTestTimeout ? _self.delayTestTimeout : delayTestTimeout // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [CoreOptions].
extension CoreOptionsPatterns on CoreOptions {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CoreOptions value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CoreOptions() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CoreOptions value)  $default,){
final _that = this;
switch (_that) {
case _CoreOptions():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CoreOptions value)?  $default,){
final _that = this;
switch (_that) {
case _CoreOptions() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String testUrl,  bool skipCertVerify,  int delayTestTimeout)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CoreOptions() when $default != null:
return $default(_that.testUrl,_that.skipCertVerify,_that.delayTestTimeout);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String testUrl,  bool skipCertVerify,  int delayTestTimeout)  $default,) {final _that = this;
switch (_that) {
case _CoreOptions():
return $default(_that.testUrl,_that.skipCertVerify,_that.delayTestTimeout);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String testUrl,  bool skipCertVerify,  int delayTestTimeout)?  $default,) {final _that = this;
switch (_that) {
case _CoreOptions() when $default != null:
return $default(_that.testUrl,_that.skipCertVerify,_that.delayTestTimeout);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CoreOptions implements CoreOptions {
  const _CoreOptions({required this.testUrl, this.skipCertVerify = false, this.delayTestTimeout = defaultDelayTestTimeout});
  factory _CoreOptions.fromJson(Map<String, dynamic> json) => _$CoreOptionsFromJson(json);

@override final  String testUrl;
@override@JsonKey() final  bool skipCertVerify;
@override@JsonKey() final  int delayTestTimeout;

/// Create a copy of CoreOptions
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CoreOptionsCopyWith<_CoreOptions> get copyWith => __$CoreOptionsCopyWithImpl<_CoreOptions>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CoreOptionsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CoreOptions&&(identical(other.testUrl, testUrl) || other.testUrl == testUrl)&&(identical(other.skipCertVerify, skipCertVerify) || other.skipCertVerify == skipCertVerify)&&(identical(other.delayTestTimeout, delayTestTimeout) || other.delayTestTimeout == delayTestTimeout));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,testUrl,skipCertVerify,delayTestTimeout);
}

@override
String toString() {
    return 'CoreOptions(testUrl: $testUrl, skipCertVerify: $skipCertVerify, delayTestTimeout: $delayTestTimeout)';
}


}

/// @nodoc
abstract mixin class _$CoreOptionsCopyWith<$Res> implements $CoreOptionsCopyWith<$Res> {
  factory _$CoreOptionsCopyWith(_CoreOptions value, $Res Function(_CoreOptions) _then) = __$CoreOptionsCopyWithImpl;
@override @useResult
$Res call({
 String testUrl, bool skipCertVerify, int delayTestTimeout
});




}
/// @nodoc
class __$CoreOptionsCopyWithImpl<$Res>
    implements _$CoreOptionsCopyWith<$Res> {
  __$CoreOptionsCopyWithImpl(this._self, this._then);

  final _CoreOptions _self;
  final $Res Function(_CoreOptions) _then;

/// Create a copy of CoreOptions
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? testUrl = null,Object? skipCertVerify = null,Object? delayTestTimeout = null,}) {
  return _then(_CoreOptions(
testUrl: null == testUrl ? _self.testUrl : testUrl // ignore: cast_nullable_to_non_nullable
as String,skipCertVerify: null == skipCertVerify ? _self.skipCertVerify : skipCertVerify // ignore: cast_nullable_to_non_nullable
as bool,delayTestTimeout: null == delayTestTimeout ? _self.delayTestTimeout : delayTestTimeout // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$SetupBase {

 String get path; Map<String, dynamic> get overlay;
/// Create a copy of SetupBase
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SetupBaseCopyWith<SetupBase> get copyWith => _$SetupBaseCopyWithImpl<SetupBase>(this as SetupBase, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SetupBase;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SetupBase&&(identical(other.path, _this.path) || other.path == _this.path)&&const DeepCollectionEquality().equals(other.overlay, _this.overlay));
}


@override
int get hashCode {
  final _this = this as SetupBase;
  return Object.hash(runtimeType,_this.path,const DeepCollectionEquality().hash(_this.overlay));
}

@override
String toString() {
  final _this = this as SetupBase;
  return 'SetupBase(path: ${_this.path}, overlay: ${_this.overlay})';
}


}

/// @nodoc
abstract mixin class $SetupBaseCopyWith<$Res>  {
  factory $SetupBaseCopyWith(SetupBase value, $Res Function(SetupBase) _then) = _$SetupBaseCopyWithImpl;
@useResult
$Res call({
 String path, Map<String, dynamic> overlay
});




}
/// @nodoc
class _$SetupBaseCopyWithImpl<$Res>
    implements $SetupBaseCopyWith<$Res> {
  _$SetupBaseCopyWithImpl(this._self, this._then);

  final SetupBase _self;
  final $Res Function(SetupBase) _then;

/// Create a copy of SetupBase
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? path = null,Object? overlay = null,}) {
  return _then(SetupBase(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,overlay: null == overlay ? _self.overlay : overlay // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,
  ));
}

}


/// Adds pattern-matching-related methods to [SetupBase].
extension SetupBasePatterns on SetupBase {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SetupBase value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SetupBase() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SetupBase value)  $default,){
final _that = this;
switch (_that) {
case _SetupBase():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SetupBase value)?  $default,){
final _that = this;
switch (_that) {
case _SetupBase() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String path,  Map<String, dynamic> overlay)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SetupBase() when $default != null:
return $default(_that.path,_that.overlay);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String path,  Map<String, dynamic> overlay)  $default,) {final _that = this;
switch (_that) {
case _SetupBase():
return $default(_that.path,_that.overlay);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String path,  Map<String, dynamic> overlay)?  $default,) {final _that = this;
switch (_that) {
case _SetupBase() when $default != null:
return $default(_that.path,_that.overlay);case _:
  return null;

}
}

}

/// @nodoc


class _SetupBase implements SetupBase {
  const _SetupBase({required this.path, required  Map<String, dynamic> overlay}): _overlay = overlay;
  

@override final  String path;
 final  Map<String, dynamic> _overlay;
@override Map<String, dynamic> get overlay {
  if (_overlay is EqualUnmodifiableMapView) return _overlay;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_overlay);
}


/// Create a copy of SetupBase
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SetupBaseCopyWith<_SetupBase> get copyWith => __$SetupBaseCopyWithImpl<_SetupBase>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SetupBase&&(identical(other.path, path) || other.path == path)&&const DeepCollectionEquality().equals(other.overlay, _overlay));
}


@override
int get hashCode {
    return Object.hash(runtimeType,path,const DeepCollectionEquality().hash(_overlay));
}

@override
String toString() {
    return 'SetupBase(path: $path, overlay: $overlay)';
}


}

/// @nodoc
abstract mixin class _$SetupBaseCopyWith<$Res> implements $SetupBaseCopyWith<$Res> {
  factory _$SetupBaseCopyWith(_SetupBase value, $Res Function(_SetupBase) _then) = __$SetupBaseCopyWithImpl;
@override @useResult
$Res call({
 String path, Map<String, dynamic> overlay
});




}
/// @nodoc
class __$SetupBaseCopyWithImpl<$Res>
    implements _$SetupBaseCopyWith<$Res> {
  __$SetupBaseCopyWithImpl(this._self, this._then);

  final _SetupBase _self;
  final $Res Function(_SetupBase) _then;

/// Create a copy of SetupBase
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? path = null,Object? overlay = null,}) {
  return _then(_SetupBase(
path: null == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String,overlay: null == overlay ? _self._overlay : overlay // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,
  ));
}


}


/// @nodoc
mixin _$ProfileBase {

 Map<String, dynamic> get config; String get digest; List<String> get matchRules; int get proxies; int get proxyGroups; int get rules;
/// Create a copy of ProfileBase
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProfileBaseCopyWith<ProfileBase> get copyWith => _$ProfileBaseCopyWithImpl<ProfileBase>(this as ProfileBase, _$identity);

  /// Serializes this ProfileBase to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ProfileBase;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProfileBase&&const DeepCollectionEquality().equals(other.config, _this.config)&&(identical(other.digest, _this.digest) || other.digest == _this.digest)&&const DeepCollectionEquality().equals(other.matchRules, _this.matchRules)&&(identical(other.proxies, _this.proxies) || other.proxies == _this.proxies)&&(identical(other.proxyGroups, _this.proxyGroups) || other.proxyGroups == _this.proxyGroups)&&(identical(other.rules, _this.rules) || other.rules == _this.rules));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ProfileBase;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.config),_this.digest,const DeepCollectionEquality().hash(_this.matchRules),_this.proxies,_this.proxyGroups,_this.rules);
}

@override
String toString() {
  final _this = this as ProfileBase;
  return 'ProfileBase(config: ${_this.config}, digest: ${_this.digest}, matchRules: ${_this.matchRules}, proxies: ${_this.proxies}, proxyGroups: ${_this.proxyGroups}, rules: ${_this.rules})';
}


}

/// @nodoc
abstract mixin class $ProfileBaseCopyWith<$Res>  {
  factory $ProfileBaseCopyWith(ProfileBase value, $Res Function(ProfileBase) _then) = _$ProfileBaseCopyWithImpl;
@useResult
$Res call({
 Map<String, dynamic> config, String digest, List<String> matchRules, int proxies, int proxyGroups, int rules
});




}
/// @nodoc
class _$ProfileBaseCopyWithImpl<$Res>
    implements $ProfileBaseCopyWith<$Res> {
  _$ProfileBaseCopyWithImpl(this._self, this._then);

  final ProfileBase _self;
  final $Res Function(ProfileBase) _then;

/// Create a copy of ProfileBase
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? config = null,Object? digest = null,Object? matchRules = null,Object? proxies = null,Object? proxyGroups = null,Object? rules = null,}) {
  return _then(ProfileBase(
config: null == config ? _self.config : config // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,digest: null == digest ? _self.digest : digest // ignore: cast_nullable_to_non_nullable
as String,matchRules: null == matchRules ? _self.matchRules : matchRules // ignore: cast_nullable_to_non_nullable
as List<String>,proxies: null == proxies ? _self.proxies : proxies // ignore: cast_nullable_to_non_nullable
as int,proxyGroups: null == proxyGroups ? _self.proxyGroups : proxyGroups // ignore: cast_nullable_to_non_nullable
as int,rules: null == rules ? _self.rules : rules // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ProfileBase].
extension ProfileBasePatterns on ProfileBase {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProfileBase value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProfileBase() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProfileBase value)  $default,){
final _that = this;
switch (_that) {
case _ProfileBase():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProfileBase value)?  $default,){
final _that = this;
switch (_that) {
case _ProfileBase() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Map<String, dynamic> config,  String digest,  List<String> matchRules,  int proxies,  int proxyGroups,  int rules)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProfileBase() when $default != null:
return $default(_that.config,_that.digest,_that.matchRules,_that.proxies,_that.proxyGroups,_that.rules);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Map<String, dynamic> config,  String digest,  List<String> matchRules,  int proxies,  int proxyGroups,  int rules)  $default,) {final _that = this;
switch (_that) {
case _ProfileBase():
return $default(_that.config,_that.digest,_that.matchRules,_that.proxies,_that.proxyGroups,_that.rules);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Map<String, dynamic> config,  String digest,  List<String> matchRules,  int proxies,  int proxyGroups,  int rules)?  $default,) {final _that = this;
switch (_that) {
case _ProfileBase() when $default != null:
return $default(_that.config,_that.digest,_that.matchRules,_that.proxies,_that.proxyGroups,_that.rules);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ProfileBase implements ProfileBase {
  const _ProfileBase({required  Map<String, dynamic> config, required this.digest,  List<String> matchRules = const [], this.proxies = 0, this.proxyGroups = 0, this.rules = 0}): _config = config,_matchRules = matchRules;
  factory _ProfileBase.fromJson(Map<String, dynamic> json) => _$ProfileBaseFromJson(json);

 final  Map<String, dynamic> _config;
@override Map<String, dynamic> get config {
  if (_config is EqualUnmodifiableMapView) return _config;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_config);
}

@override final  String digest;
 final  List<String> _matchRules;
@override@JsonKey() List<String> get matchRules {
  if (_matchRules is EqualUnmodifiableListView) return _matchRules;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_matchRules);
}

@override@JsonKey() final  int proxies;
@override@JsonKey() final  int proxyGroups;
@override@JsonKey() final  int rules;

/// Create a copy of ProfileBase
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProfileBaseCopyWith<_ProfileBase> get copyWith => __$ProfileBaseCopyWithImpl<_ProfileBase>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ProfileBaseToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProfileBase&&const DeepCollectionEquality().equals(other.config, _config)&&(identical(other.digest, digest) || other.digest == digest)&&const DeepCollectionEquality().equals(other.matchRules, _matchRules)&&(identical(other.proxies, proxies) || other.proxies == proxies)&&(identical(other.proxyGroups, proxyGroups) || other.proxyGroups == proxyGroups)&&(identical(other.rules, rules) || other.rules == rules));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_config),digest,const DeepCollectionEquality().hash(_matchRules),proxies,proxyGroups,rules);
}

@override
String toString() {
    return 'ProfileBase(config: $config, digest: $digest, matchRules: $matchRules, proxies: $proxies, proxyGroups: $proxyGroups, rules: $rules)';
}


}

/// @nodoc
abstract mixin class _$ProfileBaseCopyWith<$Res> implements $ProfileBaseCopyWith<$Res> {
  factory _$ProfileBaseCopyWith(_ProfileBase value, $Res Function(_ProfileBase) _then) = __$ProfileBaseCopyWithImpl;
@override @useResult
$Res call({
 Map<String, dynamic> config, String digest, List<String> matchRules, int proxies, int proxyGroups, int rules
});




}
/// @nodoc
class __$ProfileBaseCopyWithImpl<$Res>
    implements _$ProfileBaseCopyWith<$Res> {
  __$ProfileBaseCopyWithImpl(this._self, this._then);

  final _ProfileBase _self;
  final $Res Function(_ProfileBase) _then;

/// Create a copy of ProfileBase
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? config = null,Object? digest = null,Object? matchRules = null,Object? proxies = null,Object? proxyGroups = null,Object? rules = null,}) {
  return _then(_ProfileBase(
config: null == config ? _self._config : config // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>,digest: null == digest ? _self.digest : digest // ignore: cast_nullable_to_non_nullable
as String,matchRules: null == matchRules ? _self._matchRules : matchRules // ignore: cast_nullable_to_non_nullable
as List<String>,proxies: null == proxies ? _self.proxies : proxies // ignore: cast_nullable_to_non_nullable
as int,proxyGroups: null == proxyGroups ? _self.proxyGroups : proxyGroups // ignore: cast_nullable_to_non_nullable
as int,rules: null == rules ? _self.rules : rules // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$VpnOptions {

 bool get enable; int get port; bool get ipv6; bool get dnsHijacking; AccessControlProps get accessControlProps; bool get allowBypass; bool get systemProxy; List<String> get bypassDomain;@JsonKey(name: 'routes') List<String> get routeAddress; int get mtu; String get congestionController;
/// Create a copy of VpnOptions
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VpnOptionsCopyWith<VpnOptions> get copyWith => _$VpnOptionsCopyWithImpl<VpnOptions>(this as VpnOptions, _$identity);

  /// Serializes this VpnOptions to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VpnOptions;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VpnOptions&&(identical(other.enable, _this.enable) || other.enable == _this.enable)&&(identical(other.port, _this.port) || other.port == _this.port)&&(identical(other.ipv6, _this.ipv6) || other.ipv6 == _this.ipv6)&&(identical(other.dnsHijacking, _this.dnsHijacking) || other.dnsHijacking == _this.dnsHijacking)&&(identical(other.accessControlProps, _this.accessControlProps) || other.accessControlProps == _this.accessControlProps)&&(identical(other.allowBypass, _this.allowBypass) || other.allowBypass == _this.allowBypass)&&(identical(other.systemProxy, _this.systemProxy) || other.systemProxy == _this.systemProxy)&&const DeepCollectionEquality().equals(other.bypassDomain, _this.bypassDomain)&&const DeepCollectionEquality().equals(other.routeAddress, _this.routeAddress)&&(identical(other.mtu, _this.mtu) || other.mtu == _this.mtu)&&(identical(other.congestionController, _this.congestionController) || other.congestionController == _this.congestionController));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VpnOptions;
  return Object.hash(runtimeType,_this.enable,_this.port,_this.ipv6,_this.dnsHijacking,_this.accessControlProps,_this.allowBypass,_this.systemProxy,const DeepCollectionEquality().hash(_this.bypassDomain),const DeepCollectionEquality().hash(_this.routeAddress),_this.mtu,_this.congestionController);
}

@override
String toString() {
  final _this = this as VpnOptions;
  return 'VpnOptions(enable: ${_this.enable}, port: ${_this.port}, ipv6: ${_this.ipv6}, dnsHijacking: ${_this.dnsHijacking}, accessControlProps: ${_this.accessControlProps}, allowBypass: ${_this.allowBypass}, systemProxy: ${_this.systemProxy}, bypassDomain: ${_this.bypassDomain}, routeAddress: ${_this.routeAddress}, mtu: ${_this.mtu}, congestionController: ${_this.congestionController})';
}


}

/// @nodoc
abstract mixin class $VpnOptionsCopyWith<$Res>  {
  factory $VpnOptionsCopyWith(VpnOptions value, $Res Function(VpnOptions) _then) = _$VpnOptionsCopyWithImpl;
@useResult
$Res call({
 bool enable, int port, bool ipv6, bool dnsHijacking, AccessControlProps accessControlProps, bool allowBypass, bool systemProxy, List<String> bypassDomain,@JsonKey(name: 'routes') List<String> routeAddress, int mtu, String congestionController
});


$AccessControlPropsCopyWith<$Res> get accessControlProps;

}
/// @nodoc
class _$VpnOptionsCopyWithImpl<$Res>
    implements $VpnOptionsCopyWith<$Res> {
  _$VpnOptionsCopyWithImpl(this._self, this._then);

  final VpnOptions _self;
  final $Res Function(VpnOptions) _then;

/// Create a copy of VpnOptions
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? enable = null,Object? port = null,Object? ipv6 = null,Object? dnsHijacking = null,Object? accessControlProps = null,Object? allowBypass = null,Object? systemProxy = null,Object? bypassDomain = null,Object? routeAddress = null,Object? mtu = null,Object? congestionController = null,}) {
  return _then(VpnOptions(
enable: null == enable ? _self.enable : enable // ignore: cast_nullable_to_non_nullable
as bool,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,ipv6: null == ipv6 ? _self.ipv6 : ipv6 // ignore: cast_nullable_to_non_nullable
as bool,dnsHijacking: null == dnsHijacking ? _self.dnsHijacking : dnsHijacking // ignore: cast_nullable_to_non_nullable
as bool,accessControlProps: null == accessControlProps ? _self.accessControlProps : accessControlProps // ignore: cast_nullable_to_non_nullable
as AccessControlProps,allowBypass: null == allowBypass ? _self.allowBypass : allowBypass // ignore: cast_nullable_to_non_nullable
as bool,systemProxy: null == systemProxy ? _self.systemProxy : systemProxy // ignore: cast_nullable_to_non_nullable
as bool,bypassDomain: null == bypassDomain ? _self.bypassDomain : bypassDomain // ignore: cast_nullable_to_non_nullable
as List<String>,routeAddress: null == routeAddress ? _self.routeAddress : routeAddress // ignore: cast_nullable_to_non_nullable
as List<String>,mtu: null == mtu ? _self.mtu : mtu // ignore: cast_nullable_to_non_nullable
as int,congestionController: null == congestionController ? _self.congestionController : congestionController // ignore: cast_nullable_to_non_nullable
as String,
  ));
}
/// Create a copy of VpnOptions
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccessControlPropsCopyWith<$Res> get accessControlProps {
  
  return $AccessControlPropsCopyWith<$Res>(_self.accessControlProps, (value) {
    return _then(_self.copyWith(accessControlProps: value));
  });
}
}


/// Adds pattern-matching-related methods to [VpnOptions].
extension VpnOptionsPatterns on VpnOptions {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VpnOptions value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VpnOptions() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VpnOptions value)  $default,){
final _that = this;
switch (_that) {
case _VpnOptions():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VpnOptions value)?  $default,){
final _that = this;
switch (_that) {
case _VpnOptions() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool enable,  int port,  bool ipv6,  bool dnsHijacking,  AccessControlProps accessControlProps,  bool allowBypass,  bool systemProxy,  List<String> bypassDomain, @JsonKey(name: 'routes')  List<String> routeAddress,  int mtu,  String congestionController)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VpnOptions() when $default != null:
return $default(_that.enable,_that.port,_that.ipv6,_that.dnsHijacking,_that.accessControlProps,_that.allowBypass,_that.systemProxy,_that.bypassDomain,_that.routeAddress,_that.mtu,_that.congestionController);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool enable,  int port,  bool ipv6,  bool dnsHijacking,  AccessControlProps accessControlProps,  bool allowBypass,  bool systemProxy,  List<String> bypassDomain, @JsonKey(name: 'routes')  List<String> routeAddress,  int mtu,  String congestionController)  $default,) {final _that = this;
switch (_that) {
case _VpnOptions():
return $default(_that.enable,_that.port,_that.ipv6,_that.dnsHijacking,_that.accessControlProps,_that.allowBypass,_that.systemProxy,_that.bypassDomain,_that.routeAddress,_that.mtu,_that.congestionController);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool enable,  int port,  bool ipv6,  bool dnsHijacking,  AccessControlProps accessControlProps,  bool allowBypass,  bool systemProxy,  List<String> bypassDomain, @JsonKey(name: 'routes')  List<String> routeAddress,  int mtu,  String congestionController)?  $default,) {final _that = this;
switch (_that) {
case _VpnOptions() when $default != null:
return $default(_that.enable,_that.port,_that.ipv6,_that.dnsHijacking,_that.accessControlProps,_that.allowBypass,_that.systemProxy,_that.bypassDomain,_that.routeAddress,_that.mtu,_that.congestionController);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VpnOptions implements VpnOptions {
  const _VpnOptions({required this.enable, required this.port, required this.ipv6, required this.dnsHijacking, required this.accessControlProps, required this.allowBypass, required this.systemProxy, required  List<String> bypassDomain, @JsonKey(name: 'routes')  List<String> routeAddress = const [], this.mtu = 0, this.congestionController = ''}): _bypassDomain = bypassDomain,_routeAddress = routeAddress;
  factory _VpnOptions.fromJson(Map<String, dynamic> json) => _$VpnOptionsFromJson(json);

@override final  bool enable;
@override final  int port;
@override final  bool ipv6;
@override final  bool dnsHijacking;
@override final  AccessControlProps accessControlProps;
@override final  bool allowBypass;
@override final  bool systemProxy;
 final  List<String> _bypassDomain;
@override List<String> get bypassDomain {
  if (_bypassDomain is EqualUnmodifiableListView) return _bypassDomain;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_bypassDomain);
}

 final  List<String> _routeAddress;
@override@JsonKey(name: 'routes') List<String> get routeAddress {
  if (_routeAddress is EqualUnmodifiableListView) return _routeAddress;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_routeAddress);
}

@override@JsonKey() final  int mtu;
@override@JsonKey() final  String congestionController;

/// Create a copy of VpnOptions
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VpnOptionsCopyWith<_VpnOptions> get copyWith => __$VpnOptionsCopyWithImpl<_VpnOptions>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VpnOptionsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VpnOptions&&(identical(other.enable, enable) || other.enable == enable)&&(identical(other.port, port) || other.port == port)&&(identical(other.ipv6, ipv6) || other.ipv6 == ipv6)&&(identical(other.dnsHijacking, dnsHijacking) || other.dnsHijacking == dnsHijacking)&&(identical(other.accessControlProps, accessControlProps) || other.accessControlProps == accessControlProps)&&(identical(other.allowBypass, allowBypass) || other.allowBypass == allowBypass)&&(identical(other.systemProxy, systemProxy) || other.systemProxy == systemProxy)&&const DeepCollectionEquality().equals(other.bypassDomain, _bypassDomain)&&const DeepCollectionEquality().equals(other.routeAddress, _routeAddress)&&(identical(other.mtu, mtu) || other.mtu == mtu)&&(identical(other.congestionController, congestionController) || other.congestionController == congestionController));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,enable,port,ipv6,dnsHijacking,accessControlProps,allowBypass,systemProxy,const DeepCollectionEquality().hash(_bypassDomain),const DeepCollectionEquality().hash(_routeAddress),mtu,congestionController);
}

@override
String toString() {
    return 'VpnOptions(enable: $enable, port: $port, ipv6: $ipv6, dnsHijacking: $dnsHijacking, accessControlProps: $accessControlProps, allowBypass: $allowBypass, systemProxy: $systemProxy, bypassDomain: $bypassDomain, routeAddress: $routeAddress, mtu: $mtu, congestionController: $congestionController)';
}


}

/// @nodoc
abstract mixin class _$VpnOptionsCopyWith<$Res> implements $VpnOptionsCopyWith<$Res> {
  factory _$VpnOptionsCopyWith(_VpnOptions value, $Res Function(_VpnOptions) _then) = __$VpnOptionsCopyWithImpl;
@override @useResult
$Res call({
 bool enable, int port, bool ipv6, bool dnsHijacking, AccessControlProps accessControlProps, bool allowBypass, bool systemProxy, List<String> bypassDomain,@JsonKey(name: 'routes') List<String> routeAddress, int mtu, String congestionController
});


@override $AccessControlPropsCopyWith<$Res> get accessControlProps;

}
/// @nodoc
class __$VpnOptionsCopyWithImpl<$Res>
    implements _$VpnOptionsCopyWith<$Res> {
  __$VpnOptionsCopyWithImpl(this._self, this._then);

  final _VpnOptions _self;
  final $Res Function(_VpnOptions) _then;

/// Create a copy of VpnOptions
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? enable = null,Object? port = null,Object? ipv6 = null,Object? dnsHijacking = null,Object? accessControlProps = null,Object? allowBypass = null,Object? systemProxy = null,Object? bypassDomain = null,Object? routeAddress = null,Object? mtu = null,Object? congestionController = null,}) {
  return _then(_VpnOptions(
enable: null == enable ? _self.enable : enable // ignore: cast_nullable_to_non_nullable
as bool,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,ipv6: null == ipv6 ? _self.ipv6 : ipv6 // ignore: cast_nullable_to_non_nullable
as bool,dnsHijacking: null == dnsHijacking ? _self.dnsHijacking : dnsHijacking // ignore: cast_nullable_to_non_nullable
as bool,accessControlProps: null == accessControlProps ? _self.accessControlProps : accessControlProps // ignore: cast_nullable_to_non_nullable
as AccessControlProps,allowBypass: null == allowBypass ? _self.allowBypass : allowBypass // ignore: cast_nullable_to_non_nullable
as bool,systemProxy: null == systemProxy ? _self.systemProxy : systemProxy // ignore: cast_nullable_to_non_nullable
as bool,bypassDomain: null == bypassDomain ? _self._bypassDomain : bypassDomain // ignore: cast_nullable_to_non_nullable
as List<String>,routeAddress: null == routeAddress ? _self._routeAddress : routeAddress // ignore: cast_nullable_to_non_nullable
as List<String>,mtu: null == mtu ? _self.mtu : mtu // ignore: cast_nullable_to_non_nullable
as int,congestionController: null == congestionController ? _self.congestionController : congestionController // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

/// Create a copy of VpnOptions
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AccessControlPropsCopyWith<$Res> get accessControlProps {
  
  return $AccessControlPropsCopyWith<$Res>(_self.accessControlProps, (value) {
    return _then(_self.copyWith(accessControlProps: value));
  });
}
}

/// @nodoc
mixin _$RouteSnapshot {

 int get coreEpoch; int get routeVersion; bool get running;
/// Create a copy of RouteSnapshot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RouteSnapshotCopyWith<RouteSnapshot> get copyWith => _$RouteSnapshotCopyWithImpl<RouteSnapshot>(this as RouteSnapshot, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as RouteSnapshot;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RouteSnapshot&&(identical(other.coreEpoch, _this.coreEpoch) || other.coreEpoch == _this.coreEpoch)&&(identical(other.routeVersion, _this.routeVersion) || other.routeVersion == _this.routeVersion)&&(identical(other.running, _this.running) || other.running == _this.running));
}


@override
int get hashCode {
  final _this = this as RouteSnapshot;
  return Object.hash(runtimeType,_this.coreEpoch,_this.routeVersion,_this.running);
}

@override
String toString() {
  final _this = this as RouteSnapshot;
  return 'RouteSnapshot(coreEpoch: ${_this.coreEpoch}, routeVersion: ${_this.routeVersion}, running: ${_this.running})';
}


}

/// @nodoc
abstract mixin class $RouteSnapshotCopyWith<$Res>  {
  factory $RouteSnapshotCopyWith(RouteSnapshot value, $Res Function(RouteSnapshot) _then) = _$RouteSnapshotCopyWithImpl;
@useResult
$Res call({
 int coreEpoch, int routeVersion, bool running
});




}
/// @nodoc
class _$RouteSnapshotCopyWithImpl<$Res>
    implements $RouteSnapshotCopyWith<$Res> {
  _$RouteSnapshotCopyWithImpl(this._self, this._then);

  final RouteSnapshot _self;
  final $Res Function(RouteSnapshot) _then;

/// Create a copy of RouteSnapshot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? coreEpoch = null,Object? routeVersion = null,Object? running = null,}) {
  return _then(RouteSnapshot(
coreEpoch: null == coreEpoch ? _self.coreEpoch : coreEpoch // ignore: cast_nullable_to_non_nullable
as int,routeVersion: null == routeVersion ? _self.routeVersion : routeVersion // ignore: cast_nullable_to_non_nullable
as int,running: null == running ? _self.running : running // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [RouteSnapshot].
extension RouteSnapshotPatterns on RouteSnapshot {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RouteSnapshot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RouteSnapshot() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RouteSnapshot value)  $default,){
final _that = this;
switch (_that) {
case _RouteSnapshot():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RouteSnapshot value)?  $default,){
final _that = this;
switch (_that) {
case _RouteSnapshot() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int coreEpoch,  int routeVersion,  bool running)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RouteSnapshot() when $default != null:
return $default(_that.coreEpoch,_that.routeVersion,_that.running);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int coreEpoch,  int routeVersion,  bool running)  $default,) {final _that = this;
switch (_that) {
case _RouteSnapshot():
return $default(_that.coreEpoch,_that.routeVersion,_that.running);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int coreEpoch,  int routeVersion,  bool running)?  $default,) {final _that = this;
switch (_that) {
case _RouteSnapshot() when $default != null:
return $default(_that.coreEpoch,_that.routeVersion,_that.running);case _:
  return null;

}
}

}

/// @nodoc


class _RouteSnapshot implements RouteSnapshot {
  const _RouteSnapshot({this.coreEpoch = 0, this.routeVersion = 0, this.running = false});
  

@override@JsonKey() final  int coreEpoch;
@override@JsonKey() final  int routeVersion;
@override@JsonKey() final  bool running;

/// Create a copy of RouteSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RouteSnapshotCopyWith<_RouteSnapshot> get copyWith => __$RouteSnapshotCopyWithImpl<_RouteSnapshot>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RouteSnapshot&&(identical(other.coreEpoch, coreEpoch) || other.coreEpoch == coreEpoch)&&(identical(other.routeVersion, routeVersion) || other.routeVersion == routeVersion)&&(identical(other.running, running) || other.running == running));
}


@override
int get hashCode {
    return Object.hash(runtimeType,coreEpoch,routeVersion,running);
}

@override
String toString() {
    return 'RouteSnapshot(coreEpoch: $coreEpoch, routeVersion: $routeVersion, running: $running)';
}


}

/// @nodoc
abstract mixin class _$RouteSnapshotCopyWith<$Res> implements $RouteSnapshotCopyWith<$Res> {
  factory _$RouteSnapshotCopyWith(_RouteSnapshot value, $Res Function(_RouteSnapshot) _then) = __$RouteSnapshotCopyWithImpl;
@override @useResult
$Res call({
 int coreEpoch, int routeVersion, bool running
});




}
/// @nodoc
class __$RouteSnapshotCopyWithImpl<$Res>
    implements _$RouteSnapshotCopyWith<$Res> {
  __$RouteSnapshotCopyWithImpl(this._self, this._then);

  final _RouteSnapshot _self;
  final $Res Function(_RouteSnapshot) _then;

/// Create a copy of RouteSnapshot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? coreEpoch = null,Object? routeVersion = null,Object? running = null,}) {
  return _then(_RouteSnapshot(
coreEpoch: null == coreEpoch ? _self.coreEpoch : coreEpoch // ignore: cast_nullable_to_non_nullable
as int,routeVersion: null == routeVersion ? _self.routeVersion : routeVersion // ignore: cast_nullable_to_non_nullable
as int,running: null == running ? _self.running : running // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Delay {

 String get name; String get url; int? get value;
/// Create a copy of Delay
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DelayCopyWith<Delay> get copyWith => _$DelayCopyWithImpl<Delay>(this as Delay, _$identity);

  /// Serializes this Delay to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Delay;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Delay&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.value, _this.value) || other.value == _this.value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Delay;
  return Object.hash(runtimeType,_this.name,_this.url,_this.value);
}

@override
String toString() {
  final _this = this as Delay;
  return 'Delay(name: ${_this.name}, url: ${_this.url}, value: ${_this.value})';
}


}

/// @nodoc
abstract mixin class $DelayCopyWith<$Res>  {
  factory $DelayCopyWith(Delay value, $Res Function(Delay) _then) = _$DelayCopyWithImpl;
@useResult
$Res call({
 String name, String url, int? value
});




}
/// @nodoc
class _$DelayCopyWithImpl<$Res>
    implements $DelayCopyWith<$Res> {
  _$DelayCopyWithImpl(this._self, this._then);

  final Delay _self;
  final $Res Function(Delay) _then;

/// Create a copy of Delay
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? url = null,Object? value = freezed,}) {
  return _then(Delay(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [Delay].
extension DelayPatterns on Delay {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Delay value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Delay() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Delay value)  $default,){
final _that = this;
switch (_that) {
case _Delay():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Delay value)?  $default,){
final _that = this;
switch (_that) {
case _Delay() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String url,  int? value)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Delay() when $default != null:
return $default(_that.name,_that.url,_that.value);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String url,  int? value)  $default,) {final _that = this;
switch (_that) {
case _Delay():
return $default(_that.name,_that.url,_that.value);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String url,  int? value)?  $default,) {final _that = this;
switch (_that) {
case _Delay() when $default != null:
return $default(_that.name,_that.url,_that.value);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Delay implements Delay {
  const _Delay({required this.name, required this.url, this.value});
  factory _Delay.fromJson(Map<String, dynamic> json) => _$DelayFromJson(json);

@override final  String name;
@override final  String url;
@override final  int? value;

/// Create a copy of Delay
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DelayCopyWith<_Delay> get copyWith => __$DelayCopyWithImpl<_Delay>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DelayToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Delay&&(identical(other.name, name) || other.name == name)&&(identical(other.url, url) || other.url == url)&&(identical(other.value, value) || other.value == value));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,url,value);
}

@override
String toString() {
    return 'Delay(name: $name, url: $url, value: $value)';
}


}

/// @nodoc
abstract mixin class _$DelayCopyWith<$Res> implements $DelayCopyWith<$Res> {
  factory _$DelayCopyWith(_Delay value, $Res Function(_Delay) _then) = __$DelayCopyWithImpl;
@override @useResult
$Res call({
 String name, String url, int? value
});




}
/// @nodoc
class __$DelayCopyWithImpl<$Res>
    implements _$DelayCopyWith<$Res> {
  __$DelayCopyWithImpl(this._self, this._then);

  final _Delay _self;
  final $Res Function(_Delay) _then;

/// Create a copy of Delay
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? url = null,Object? value = freezed,}) {
  return _then(_Delay(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,value: freezed == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$OutboundIpParams {

@JsonKey(name: 'proxy-name') String get proxyName; List<String> get urls; int get timeout;
/// Create a copy of OutboundIpParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OutboundIpParamsCopyWith<OutboundIpParams> get copyWith => _$OutboundIpParamsCopyWithImpl<OutboundIpParams>(this as OutboundIpParams, _$identity);

  /// Serializes this OutboundIpParams to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OutboundIpParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OutboundIpParams&&(identical(other.proxyName, _this.proxyName) || other.proxyName == _this.proxyName)&&const DeepCollectionEquality().equals(other.urls, _this.urls)&&(identical(other.timeout, _this.timeout) || other.timeout == _this.timeout));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OutboundIpParams;
  return Object.hash(runtimeType,_this.proxyName,const DeepCollectionEquality().hash(_this.urls),_this.timeout);
}

@override
String toString() {
  final _this = this as OutboundIpParams;
  return 'OutboundIpParams(proxyName: ${_this.proxyName}, urls: ${_this.urls}, timeout: ${_this.timeout})';
}


}

/// @nodoc
abstract mixin class $OutboundIpParamsCopyWith<$Res>  {
  factory $OutboundIpParamsCopyWith(OutboundIpParams value, $Res Function(OutboundIpParams) _then) = _$OutboundIpParamsCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'proxy-name') String proxyName, List<String> urls, int timeout
});




}
/// @nodoc
class _$OutboundIpParamsCopyWithImpl<$Res>
    implements $OutboundIpParamsCopyWith<$Res> {
  _$OutboundIpParamsCopyWithImpl(this._self, this._then);

  final OutboundIpParams _self;
  final $Res Function(OutboundIpParams) _then;

/// Create a copy of OutboundIpParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? proxyName = null,Object? urls = null,Object? timeout = null,}) {
  return _then(OutboundIpParams(
proxyName: null == proxyName ? _self.proxyName : proxyName // ignore: cast_nullable_to_non_nullable
as String,urls: null == urls ? _self.urls : urls // ignore: cast_nullable_to_non_nullable
as List<String>,timeout: null == timeout ? _self.timeout : timeout // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [OutboundIpParams].
extension OutboundIpParamsPatterns on OutboundIpParams {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OutboundIpParams value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OutboundIpParams() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OutboundIpParams value)  $default,){
final _that = this;
switch (_that) {
case _OutboundIpParams():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OutboundIpParams value)?  $default,){
final _that = this;
switch (_that) {
case _OutboundIpParams() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'proxy-name')  String proxyName,  List<String> urls,  int timeout)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OutboundIpParams() when $default != null:
return $default(_that.proxyName,_that.urls,_that.timeout);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'proxy-name')  String proxyName,  List<String> urls,  int timeout)  $default,) {final _that = this;
switch (_that) {
case _OutboundIpParams():
return $default(_that.proxyName,_that.urls,_that.timeout);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'proxy-name')  String proxyName,  List<String> urls,  int timeout)?  $default,) {final _that = this;
switch (_that) {
case _OutboundIpParams() when $default != null:
return $default(_that.proxyName,_that.urls,_that.timeout);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OutboundIpParams implements OutboundIpParams {
  const _OutboundIpParams({@JsonKey(name: 'proxy-name') this.proxyName = '',  List<String> urls = const [], required this.timeout}): _urls = urls;
  factory _OutboundIpParams.fromJson(Map<String, dynamic> json) => _$OutboundIpParamsFromJson(json);

@override@JsonKey(name: 'proxy-name') final  String proxyName;
 final  List<String> _urls;
@override@JsonKey() List<String> get urls {
  if (_urls is EqualUnmodifiableListView) return _urls;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_urls);
}

@override final  int timeout;

/// Create a copy of OutboundIpParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OutboundIpParamsCopyWith<_OutboundIpParams> get copyWith => __$OutboundIpParamsCopyWithImpl<_OutboundIpParams>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OutboundIpParamsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OutboundIpParams&&(identical(other.proxyName, proxyName) || other.proxyName == proxyName)&&const DeepCollectionEquality().equals(other.urls, _urls)&&(identical(other.timeout, timeout) || other.timeout == timeout));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,proxyName,const DeepCollectionEquality().hash(_urls),timeout);
}

@override
String toString() {
    return 'OutboundIpParams(proxyName: $proxyName, urls: $urls, timeout: $timeout)';
}


}

/// @nodoc
abstract mixin class _$OutboundIpParamsCopyWith<$Res> implements $OutboundIpParamsCopyWith<$Res> {
  factory _$OutboundIpParamsCopyWith(_OutboundIpParams value, $Res Function(_OutboundIpParams) _then) = __$OutboundIpParamsCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'proxy-name') String proxyName, List<String> urls, int timeout
});




}
/// @nodoc
class __$OutboundIpParamsCopyWithImpl<$Res>
    implements _$OutboundIpParamsCopyWith<$Res> {
  __$OutboundIpParamsCopyWithImpl(this._self, this._then);

  final _OutboundIpParams _self;
  final $Res Function(_OutboundIpParams) _then;

/// Create a copy of OutboundIpParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? proxyName = null,Object? urls = null,Object? timeout = null,}) {
  return _then(_OutboundIpParams(
proxyName: null == proxyName ? _self.proxyName : proxyName // ignore: cast_nullable_to_non_nullable
as String,urls: null == urls ? _self._urls : urls // ignore: cast_nullable_to_non_nullable
as List<String>,timeout: null == timeout ? _self.timeout : timeout // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$OutboundIpResult {

 String get url; String get body; int get delay; List<String> get chains; String? get error;@JsonKey(name: 'core-epoch') int get coreEpoch;@JsonKey(name: 'route-version') int get routeVersion;
/// Create a copy of OutboundIpResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OutboundIpResultCopyWith<OutboundIpResult> get copyWith => _$OutboundIpResultCopyWithImpl<OutboundIpResult>(this as OutboundIpResult, _$identity);

  /// Serializes this OutboundIpResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as OutboundIpResult;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is OutboundIpResult&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.body, _this.body) || other.body == _this.body)&&(identical(other.delay, _this.delay) || other.delay == _this.delay)&&const DeepCollectionEquality().equals(other.chains, _this.chains)&&(identical(other.error, _this.error) || other.error == _this.error)&&(identical(other.coreEpoch, _this.coreEpoch) || other.coreEpoch == _this.coreEpoch)&&(identical(other.routeVersion, _this.routeVersion) || other.routeVersion == _this.routeVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as OutboundIpResult;
  return Object.hash(runtimeType,_this.url,_this.body,_this.delay,const DeepCollectionEquality().hash(_this.chains),_this.error,_this.coreEpoch,_this.routeVersion);
}

@override
String toString() {
  final _this = this as OutboundIpResult;
  return 'OutboundIpResult(url: ${_this.url}, body: ${_this.body}, delay: ${_this.delay}, chains: ${_this.chains}, error: ${_this.error}, coreEpoch: ${_this.coreEpoch}, routeVersion: ${_this.routeVersion})';
}


}

/// @nodoc
abstract mixin class $OutboundIpResultCopyWith<$Res>  {
  factory $OutboundIpResultCopyWith(OutboundIpResult value, $Res Function(OutboundIpResult) _then) = _$OutboundIpResultCopyWithImpl;
@useResult
$Res call({
 String url, String body, int delay, List<String> chains, String? error,@JsonKey(name: 'core-epoch') int coreEpoch,@JsonKey(name: 'route-version') int routeVersion
});




}
/// @nodoc
class _$OutboundIpResultCopyWithImpl<$Res>
    implements $OutboundIpResultCopyWith<$Res> {
  _$OutboundIpResultCopyWithImpl(this._self, this._then);

  final OutboundIpResult _self;
  final $Res Function(OutboundIpResult) _then;

/// Create a copy of OutboundIpResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? url = null,Object? body = null,Object? delay = null,Object? chains = null,Object? error = freezed,Object? coreEpoch = null,Object? routeVersion = null,}) {
  return _then(OutboundIpResult(
url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,delay: null == delay ? _self.delay : delay // ignore: cast_nullable_to_non_nullable
as int,chains: null == chains ? _self.chains : chains // ignore: cast_nullable_to_non_nullable
as List<String>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,coreEpoch: null == coreEpoch ? _self.coreEpoch : coreEpoch // ignore: cast_nullable_to_non_nullable
as int,routeVersion: null == routeVersion ? _self.routeVersion : routeVersion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [OutboundIpResult].
extension OutboundIpResultPatterns on OutboundIpResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _OutboundIpResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _OutboundIpResult() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _OutboundIpResult value)  $default,){
final _that = this;
switch (_that) {
case _OutboundIpResult():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _OutboundIpResult value)?  $default,){
final _that = this;
switch (_that) {
case _OutboundIpResult() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String url,  String body,  int delay,  List<String> chains,  String? error, @JsonKey(name: 'core-epoch')  int coreEpoch, @JsonKey(name: 'route-version')  int routeVersion)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _OutboundIpResult() when $default != null:
return $default(_that.url,_that.body,_that.delay,_that.chains,_that.error,_that.coreEpoch,_that.routeVersion);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String url,  String body,  int delay,  List<String> chains,  String? error, @JsonKey(name: 'core-epoch')  int coreEpoch, @JsonKey(name: 'route-version')  int routeVersion)  $default,) {final _that = this;
switch (_that) {
case _OutboundIpResult():
return $default(_that.url,_that.body,_that.delay,_that.chains,_that.error,_that.coreEpoch,_that.routeVersion);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String url,  String body,  int delay,  List<String> chains,  String? error, @JsonKey(name: 'core-epoch')  int coreEpoch, @JsonKey(name: 'route-version')  int routeVersion)?  $default,) {final _that = this;
switch (_that) {
case _OutboundIpResult() when $default != null:
return $default(_that.url,_that.body,_that.delay,_that.chains,_that.error,_that.coreEpoch,_that.routeVersion);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _OutboundIpResult implements OutboundIpResult {
  const _OutboundIpResult({this.url = '', this.body = '', this.delay = 0,  List<String> chains = const [], this.error, @JsonKey(name: 'core-epoch') this.coreEpoch = 0, @JsonKey(name: 'route-version') this.routeVersion = 0}): _chains = chains;
  factory _OutboundIpResult.fromJson(Map<String, dynamic> json) => _$OutboundIpResultFromJson(json);

@override@JsonKey() final  String url;
@override@JsonKey() final  String body;
@override@JsonKey() final  int delay;
 final  List<String> _chains;
@override@JsonKey() List<String> get chains {
  if (_chains is EqualUnmodifiableListView) return _chains;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_chains);
}

@override final  String? error;
@override@JsonKey(name: 'core-epoch') final  int coreEpoch;
@override@JsonKey(name: 'route-version') final  int routeVersion;

/// Create a copy of OutboundIpResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OutboundIpResultCopyWith<_OutboundIpResult> get copyWith => __$OutboundIpResultCopyWithImpl<_OutboundIpResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OutboundIpResultToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OutboundIpResult&&(identical(other.url, url) || other.url == url)&&(identical(other.body, body) || other.body == body)&&(identical(other.delay, delay) || other.delay == delay)&&const DeepCollectionEquality().equals(other.chains, _chains)&&(identical(other.error, error) || other.error == error)&&(identical(other.coreEpoch, coreEpoch) || other.coreEpoch == coreEpoch)&&(identical(other.routeVersion, routeVersion) || other.routeVersion == routeVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,url,body,delay,const DeepCollectionEquality().hash(_chains),error,coreEpoch,routeVersion);
}

@override
String toString() {
    return 'OutboundIpResult(url: $url, body: $body, delay: $delay, chains: $chains, error: $error, coreEpoch: $coreEpoch, routeVersion: $routeVersion)';
}


}

/// @nodoc
abstract mixin class _$OutboundIpResultCopyWith<$Res> implements $OutboundIpResultCopyWith<$Res> {
  factory _$OutboundIpResultCopyWith(_OutboundIpResult value, $Res Function(_OutboundIpResult) _then) = __$OutboundIpResultCopyWithImpl;
@override @useResult
$Res call({
 String url, String body, int delay, List<String> chains, String? error,@JsonKey(name: 'core-epoch') int coreEpoch,@JsonKey(name: 'route-version') int routeVersion
});




}
/// @nodoc
class __$OutboundIpResultCopyWithImpl<$Res>
    implements _$OutboundIpResultCopyWith<$Res> {
  __$OutboundIpResultCopyWithImpl(this._self, this._then);

  final _OutboundIpResult _self;
  final $Res Function(_OutboundIpResult) _then;

/// Create a copy of OutboundIpResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? url = null,Object? body = null,Object? delay = null,Object? chains = null,Object? error = freezed,Object? coreEpoch = null,Object? routeVersion = null,}) {
  return _then(_OutboundIpResult(
url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,delay: null == delay ? _self.delay : delay // ignore: cast_nullable_to_non_nullable
as int,chains: null == chains ? _self._chains : chains // ignore: cast_nullable_to_non_nullable
as List<String>,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,coreEpoch: null == coreEpoch ? _self.coreEpoch : coreEpoch // ignore: cast_nullable_to_non_nullable
as int,routeVersion: null == routeVersion ? _self.routeVersion : routeVersion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$ServiceCheckParams {

@JsonKey(name: 'proxy-name') String get proxyName; List<String> get names; int get timeout;
/// Create a copy of ServiceCheckParams
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ServiceCheckParamsCopyWith<ServiceCheckParams> get copyWith => _$ServiceCheckParamsCopyWithImpl<ServiceCheckParams>(this as ServiceCheckParams, _$identity);

  /// Serializes this ServiceCheckParams to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ServiceCheckParams;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ServiceCheckParams&&(identical(other.proxyName, _this.proxyName) || other.proxyName == _this.proxyName)&&const DeepCollectionEquality().equals(other.names, _this.names)&&(identical(other.timeout, _this.timeout) || other.timeout == _this.timeout));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ServiceCheckParams;
  return Object.hash(runtimeType,_this.proxyName,const DeepCollectionEquality().hash(_this.names),_this.timeout);
}

@override
String toString() {
  final _this = this as ServiceCheckParams;
  return 'ServiceCheckParams(proxyName: ${_this.proxyName}, names: ${_this.names}, timeout: ${_this.timeout})';
}


}

/// @nodoc
abstract mixin class $ServiceCheckParamsCopyWith<$Res>  {
  factory $ServiceCheckParamsCopyWith(ServiceCheckParams value, $Res Function(ServiceCheckParams) _then) = _$ServiceCheckParamsCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'proxy-name') String proxyName, List<String> names, int timeout
});




}
/// @nodoc
class _$ServiceCheckParamsCopyWithImpl<$Res>
    implements $ServiceCheckParamsCopyWith<$Res> {
  _$ServiceCheckParamsCopyWithImpl(this._self, this._then);

  final ServiceCheckParams _self;
  final $Res Function(ServiceCheckParams) _then;

/// Create a copy of ServiceCheckParams
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? proxyName = null,Object? names = null,Object? timeout = null,}) {
  return _then(ServiceCheckParams(
proxyName: null == proxyName ? _self.proxyName : proxyName // ignore: cast_nullable_to_non_nullable
as String,names: null == names ? _self.names : names // ignore: cast_nullable_to_non_nullable
as List<String>,timeout: null == timeout ? _self.timeout : timeout // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ServiceCheckParams].
extension ServiceCheckParamsPatterns on ServiceCheckParams {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ServiceCheckParams value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ServiceCheckParams() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ServiceCheckParams value)  $default,){
final _that = this;
switch (_that) {
case _ServiceCheckParams():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ServiceCheckParams value)?  $default,){
final _that = this;
switch (_that) {
case _ServiceCheckParams() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'proxy-name')  String proxyName,  List<String> names,  int timeout)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ServiceCheckParams() when $default != null:
return $default(_that.proxyName,_that.names,_that.timeout);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'proxy-name')  String proxyName,  List<String> names,  int timeout)  $default,) {final _that = this;
switch (_that) {
case _ServiceCheckParams():
return $default(_that.proxyName,_that.names,_that.timeout);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'proxy-name')  String proxyName,  List<String> names,  int timeout)?  $default,) {final _that = this;
switch (_that) {
case _ServiceCheckParams() when $default != null:
return $default(_that.proxyName,_that.names,_that.timeout);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ServiceCheckParams implements ServiceCheckParams {
  const _ServiceCheckParams({@JsonKey(name: 'proxy-name') this.proxyName = '',  List<String> names = const [], required this.timeout}): _names = names;
  factory _ServiceCheckParams.fromJson(Map<String, dynamic> json) => _$ServiceCheckParamsFromJson(json);

@override@JsonKey(name: 'proxy-name') final  String proxyName;
 final  List<String> _names;
@override@JsonKey() List<String> get names {
  if (_names is EqualUnmodifiableListView) return _names;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_names);
}

@override final  int timeout;

/// Create a copy of ServiceCheckParams
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ServiceCheckParamsCopyWith<_ServiceCheckParams> get copyWith => __$ServiceCheckParamsCopyWithImpl<_ServiceCheckParams>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ServiceCheckParamsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ServiceCheckParams&&(identical(other.proxyName, proxyName) || other.proxyName == proxyName)&&const DeepCollectionEquality().equals(other.names, _names)&&(identical(other.timeout, timeout) || other.timeout == timeout));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,proxyName,const DeepCollectionEquality().hash(_names),timeout);
}

@override
String toString() {
    return 'ServiceCheckParams(proxyName: $proxyName, names: $names, timeout: $timeout)';
}


}

/// @nodoc
abstract mixin class _$ServiceCheckParamsCopyWith<$Res> implements $ServiceCheckParamsCopyWith<$Res> {
  factory _$ServiceCheckParamsCopyWith(_ServiceCheckParams value, $Res Function(_ServiceCheckParams) _then) = __$ServiceCheckParamsCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'proxy-name') String proxyName, List<String> names, int timeout
});




}
/// @nodoc
class __$ServiceCheckParamsCopyWithImpl<$Res>
    implements _$ServiceCheckParamsCopyWith<$Res> {
  __$ServiceCheckParamsCopyWithImpl(this._self, this._then);

  final _ServiceCheckParams _self;
  final $Res Function(_ServiceCheckParams) _then;

/// Create a copy of ServiceCheckParams
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? proxyName = null,Object? names = null,Object? timeout = null,}) {
  return _then(_ServiceCheckParams(
proxyName: null == proxyName ? _self.proxyName : proxyName // ignore: cast_nullable_to_non_nullable
as String,names: null == names ? _self._names : names // ignore: cast_nullable_to_non_nullable
as List<String>,timeout: null == timeout ? _self.timeout : timeout // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$ServiceCheckItem {

 String get name; String get status; String get region; String get ip; int get delay; List<String> get chains;@JsonKey(name: 'checked-at') int get checkedAt;@JsonKey(name: 'core-epoch') int get coreEpoch;@JsonKey(name: 'route-version') int get routeVersion;
/// Create a copy of ServiceCheckItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ServiceCheckItemCopyWith<ServiceCheckItem> get copyWith => _$ServiceCheckItemCopyWithImpl<ServiceCheckItem>(this as ServiceCheckItem, _$identity);

  /// Serializes this ServiceCheckItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ServiceCheckItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ServiceCheckItem&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.region, _this.region) || other.region == _this.region)&&(identical(other.ip, _this.ip) || other.ip == _this.ip)&&(identical(other.delay, _this.delay) || other.delay == _this.delay)&&const DeepCollectionEquality().equals(other.chains, _this.chains)&&(identical(other.checkedAt, _this.checkedAt) || other.checkedAt == _this.checkedAt)&&(identical(other.coreEpoch, _this.coreEpoch) || other.coreEpoch == _this.coreEpoch)&&(identical(other.routeVersion, _this.routeVersion) || other.routeVersion == _this.routeVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ServiceCheckItem;
  return Object.hash(runtimeType,_this.name,_this.status,_this.region,_this.ip,_this.delay,const DeepCollectionEquality().hash(_this.chains),_this.checkedAt,_this.coreEpoch,_this.routeVersion);
}

@override
String toString() {
  final _this = this as ServiceCheckItem;
  return 'ServiceCheckItem(name: ${_this.name}, status: ${_this.status}, region: ${_this.region}, ip: ${_this.ip}, delay: ${_this.delay}, chains: ${_this.chains}, checkedAt: ${_this.checkedAt}, coreEpoch: ${_this.coreEpoch}, routeVersion: ${_this.routeVersion})';
}


}

/// @nodoc
abstract mixin class $ServiceCheckItemCopyWith<$Res>  {
  factory $ServiceCheckItemCopyWith(ServiceCheckItem value, $Res Function(ServiceCheckItem) _then) = _$ServiceCheckItemCopyWithImpl;
@useResult
$Res call({
 String name, String status, String region, String ip, int delay, List<String> chains,@JsonKey(name: 'checked-at') int checkedAt,@JsonKey(name: 'core-epoch') int coreEpoch,@JsonKey(name: 'route-version') int routeVersion
});




}
/// @nodoc
class _$ServiceCheckItemCopyWithImpl<$Res>
    implements $ServiceCheckItemCopyWith<$Res> {
  _$ServiceCheckItemCopyWithImpl(this._self, this._then);

  final ServiceCheckItem _self;
  final $Res Function(ServiceCheckItem) _then;

/// Create a copy of ServiceCheckItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? status = null,Object? region = null,Object? ip = null,Object? delay = null,Object? chains = null,Object? checkedAt = null,Object? coreEpoch = null,Object? routeVersion = null,}) {
  return _then(ServiceCheckItem(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,region: null == region ? _self.region : region // ignore: cast_nullable_to_non_nullable
as String,ip: null == ip ? _self.ip : ip // ignore: cast_nullable_to_non_nullable
as String,delay: null == delay ? _self.delay : delay // ignore: cast_nullable_to_non_nullable
as int,chains: null == chains ? _self.chains : chains // ignore: cast_nullable_to_non_nullable
as List<String>,checkedAt: null == checkedAt ? _self.checkedAt : checkedAt // ignore: cast_nullable_to_non_nullable
as int,coreEpoch: null == coreEpoch ? _self.coreEpoch : coreEpoch // ignore: cast_nullable_to_non_nullable
as int,routeVersion: null == routeVersion ? _self.routeVersion : routeVersion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [ServiceCheckItem].
extension ServiceCheckItemPatterns on ServiceCheckItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ServiceCheckItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ServiceCheckItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ServiceCheckItem value)  $default,){
final _that = this;
switch (_that) {
case _ServiceCheckItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ServiceCheckItem value)?  $default,){
final _that = this;
switch (_that) {
case _ServiceCheckItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String status,  String region,  String ip,  int delay,  List<String> chains, @JsonKey(name: 'checked-at')  int checkedAt, @JsonKey(name: 'core-epoch')  int coreEpoch, @JsonKey(name: 'route-version')  int routeVersion)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ServiceCheckItem() when $default != null:
return $default(_that.name,_that.status,_that.region,_that.ip,_that.delay,_that.chains,_that.checkedAt,_that.coreEpoch,_that.routeVersion);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String status,  String region,  String ip,  int delay,  List<String> chains, @JsonKey(name: 'checked-at')  int checkedAt, @JsonKey(name: 'core-epoch')  int coreEpoch, @JsonKey(name: 'route-version')  int routeVersion)  $default,) {final _that = this;
switch (_that) {
case _ServiceCheckItem():
return $default(_that.name,_that.status,_that.region,_that.ip,_that.delay,_that.chains,_that.checkedAt,_that.coreEpoch,_that.routeVersion);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String status,  String region,  String ip,  int delay,  List<String> chains, @JsonKey(name: 'checked-at')  int checkedAt, @JsonKey(name: 'core-epoch')  int coreEpoch, @JsonKey(name: 'route-version')  int routeVersion)?  $default,) {final _that = this;
switch (_that) {
case _ServiceCheckItem() when $default != null:
return $default(_that.name,_that.status,_that.region,_that.ip,_that.delay,_that.chains,_that.checkedAt,_that.coreEpoch,_that.routeVersion);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ServiceCheckItem implements ServiceCheckItem {
  const _ServiceCheckItem({this.name = '', this.status = '', this.region = '', this.ip = '', this.delay = 0,  List<String> chains = const [], @JsonKey(name: 'checked-at') this.checkedAt = 0, @JsonKey(name: 'core-epoch') this.coreEpoch = 0, @JsonKey(name: 'route-version') this.routeVersion = 0}): _chains = chains;
  factory _ServiceCheckItem.fromJson(Map<String, dynamic> json) => _$ServiceCheckItemFromJson(json);

@override@JsonKey() final  String name;
@override@JsonKey() final  String status;
@override@JsonKey() final  String region;
@override@JsonKey() final  String ip;
@override@JsonKey() final  int delay;
 final  List<String> _chains;
@override@JsonKey() List<String> get chains {
  if (_chains is EqualUnmodifiableListView) return _chains;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_chains);
}

@override@JsonKey(name: 'checked-at') final  int checkedAt;
@override@JsonKey(name: 'core-epoch') final  int coreEpoch;
@override@JsonKey(name: 'route-version') final  int routeVersion;

/// Create a copy of ServiceCheckItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ServiceCheckItemCopyWith<_ServiceCheckItem> get copyWith => __$ServiceCheckItemCopyWithImpl<_ServiceCheckItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ServiceCheckItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ServiceCheckItem&&(identical(other.name, name) || other.name == name)&&(identical(other.status, status) || other.status == status)&&(identical(other.region, region) || other.region == region)&&(identical(other.ip, ip) || other.ip == ip)&&(identical(other.delay, delay) || other.delay == delay)&&const DeepCollectionEquality().equals(other.chains, _chains)&&(identical(other.checkedAt, checkedAt) || other.checkedAt == checkedAt)&&(identical(other.coreEpoch, coreEpoch) || other.coreEpoch == coreEpoch)&&(identical(other.routeVersion, routeVersion) || other.routeVersion == routeVersion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,status,region,ip,delay,const DeepCollectionEquality().hash(_chains),checkedAt,coreEpoch,routeVersion);
}

@override
String toString() {
    return 'ServiceCheckItem(name: $name, status: $status, region: $region, ip: $ip, delay: $delay, chains: $chains, checkedAt: $checkedAt, coreEpoch: $coreEpoch, routeVersion: $routeVersion)';
}


}

/// @nodoc
abstract mixin class _$ServiceCheckItemCopyWith<$Res> implements $ServiceCheckItemCopyWith<$Res> {
  factory _$ServiceCheckItemCopyWith(_ServiceCheckItem value, $Res Function(_ServiceCheckItem) _then) = __$ServiceCheckItemCopyWithImpl;
@override @useResult
$Res call({
 String name, String status, String region, String ip, int delay, List<String> chains,@JsonKey(name: 'checked-at') int checkedAt,@JsonKey(name: 'core-epoch') int coreEpoch,@JsonKey(name: 'route-version') int routeVersion
});




}
/// @nodoc
class __$ServiceCheckItemCopyWithImpl<$Res>
    implements _$ServiceCheckItemCopyWith<$Res> {
  __$ServiceCheckItemCopyWithImpl(this._self, this._then);

  final _ServiceCheckItem _self;
  final $Res Function(_ServiceCheckItem) _then;

/// Create a copy of ServiceCheckItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? status = null,Object? region = null,Object? ip = null,Object? delay = null,Object? chains = null,Object? checkedAt = null,Object? coreEpoch = null,Object? routeVersion = null,}) {
  return _then(_ServiceCheckItem(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,region: null == region ? _self.region : region // ignore: cast_nullable_to_non_nullable
as String,ip: null == ip ? _self.ip : ip // ignore: cast_nullable_to_non_nullable
as String,delay: null == delay ? _self.delay : delay // ignore: cast_nullable_to_non_nullable
as int,chains: null == chains ? _self._chains : chains // ignore: cast_nullable_to_non_nullable
as List<String>,checkedAt: null == checkedAt ? _self.checkedAt : checkedAt // ignore: cast_nullable_to_non_nullable
as int,coreEpoch: null == coreEpoch ? _self.coreEpoch : coreEpoch // ignore: cast_nullable_to_non_nullable
as int,routeVersion: null == routeVersion ? _self.routeVersion : routeVersion // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc
mixin _$CoreMemoryStats {

 int get rss; int? get sharedIdleBytes; ({int limit, int used,})? get bodyBytes; ({int limit, int used,})? get captureBytes; ({int limit, int used,})? get quickJsBytes; ({int limit, int used,})? get quickJsSlots; ({int limit, int used,})? get jqTreeBytes; ({int limit, int used,})? get jqSlots; ({int? natSlots, int? open, int? udpFlows,})? get connections; ({int limit, int used,})? get mainCache; int? get mainCount; int? get mainTableBytes; int? get programEstimatedBytes; int? get providerCount; int? get providerEstimatedBytes; int? get cachedLeafCount; int? get cachedLeafDerBytes; int? get recordEstimatedBytes; int? get udpStateEstimatedBytes; int? get cacheEntries; int? get cacheStorageEstimatedBytes; ({int limit, int used,})? get fakeIpV4; ({int limit, int used,})? get fakeIpV6; int? get fakeIpStorageEstimatedBytes; int? get ipSourceBytes; int? get asnSourceBytes; int? get siteEstimatedBytes; int? get siteCount; int? get rssAnonBytes; int? get rssFileBytes; int? get rssShmemBytes; int? get physicalFootprintBytes; int? get privateCommitBytes; int? get nativeHeapInUseBytes; int? get nativeHeapReservedBytes; int? get goBytes; ({int? aliveTasks, int? globalQueueDepth, int? workers,})? get runtime; ({int? dnsHijacked, int? icmpEcho, int? rxDropped, int? rxPackets, int? tcpAccepted, int? tcpActive, int? tcpRefused, int? txErrors, int? udpOversize, int? udpPackets, int? udpReplies, int? udpSessions,})? get tun;
/// Create a copy of CoreMemoryStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CoreMemoryStatsCopyWith<CoreMemoryStats> get copyWith => _$CoreMemoryStatsCopyWithImpl<CoreMemoryStats>(this as CoreMemoryStats, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as CoreMemoryStats;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CoreMemoryStats&&(identical(other.rss, _this.rss) || other.rss == _this.rss)&&(identical(other.sharedIdleBytes, _this.sharedIdleBytes) || other.sharedIdleBytes == _this.sharedIdleBytes)&&(identical(other.bodyBytes, _this.bodyBytes) || other.bodyBytes == _this.bodyBytes)&&(identical(other.captureBytes, _this.captureBytes) || other.captureBytes == _this.captureBytes)&&(identical(other.quickJsBytes, _this.quickJsBytes) || other.quickJsBytes == _this.quickJsBytes)&&(identical(other.quickJsSlots, _this.quickJsSlots) || other.quickJsSlots == _this.quickJsSlots)&&(identical(other.jqTreeBytes, _this.jqTreeBytes) || other.jqTreeBytes == _this.jqTreeBytes)&&(identical(other.jqSlots, _this.jqSlots) || other.jqSlots == _this.jqSlots)&&(identical(other.connections, _this.connections) || other.connections == _this.connections)&&(identical(other.mainCache, _this.mainCache) || other.mainCache == _this.mainCache)&&(identical(other.mainCount, _this.mainCount) || other.mainCount == _this.mainCount)&&(identical(other.mainTableBytes, _this.mainTableBytes) || other.mainTableBytes == _this.mainTableBytes)&&(identical(other.programEstimatedBytes, _this.programEstimatedBytes) || other.programEstimatedBytes == _this.programEstimatedBytes)&&(identical(other.providerCount, _this.providerCount) || other.providerCount == _this.providerCount)&&(identical(other.providerEstimatedBytes, _this.providerEstimatedBytes) || other.providerEstimatedBytes == _this.providerEstimatedBytes)&&(identical(other.cachedLeafCount, _this.cachedLeafCount) || other.cachedLeafCount == _this.cachedLeafCount)&&(identical(other.cachedLeafDerBytes, _this.cachedLeafDerBytes) || other.cachedLeafDerBytes == _this.cachedLeafDerBytes)&&(identical(other.recordEstimatedBytes, _this.recordEstimatedBytes) || other.recordEstimatedBytes == _this.recordEstimatedBytes)&&(identical(other.udpStateEstimatedBytes, _this.udpStateEstimatedBytes) || other.udpStateEstimatedBytes == _this.udpStateEstimatedBytes)&&(identical(other.cacheEntries, _this.cacheEntries) || other.cacheEntries == _this.cacheEntries)&&(identical(other.cacheStorageEstimatedBytes, _this.cacheStorageEstimatedBytes) || other.cacheStorageEstimatedBytes == _this.cacheStorageEstimatedBytes)&&(identical(other.fakeIpV4, _this.fakeIpV4) || other.fakeIpV4 == _this.fakeIpV4)&&(identical(other.fakeIpV6, _this.fakeIpV6) || other.fakeIpV6 == _this.fakeIpV6)&&(identical(other.fakeIpStorageEstimatedBytes, _this.fakeIpStorageEstimatedBytes) || other.fakeIpStorageEstimatedBytes == _this.fakeIpStorageEstimatedBytes)&&(identical(other.ipSourceBytes, _this.ipSourceBytes) || other.ipSourceBytes == _this.ipSourceBytes)&&(identical(other.asnSourceBytes, _this.asnSourceBytes) || other.asnSourceBytes == _this.asnSourceBytes)&&(identical(other.siteEstimatedBytes, _this.siteEstimatedBytes) || other.siteEstimatedBytes == _this.siteEstimatedBytes)&&(identical(other.siteCount, _this.siteCount) || other.siteCount == _this.siteCount)&&(identical(other.rssAnonBytes, _this.rssAnonBytes) || other.rssAnonBytes == _this.rssAnonBytes)&&(identical(other.rssFileBytes, _this.rssFileBytes) || other.rssFileBytes == _this.rssFileBytes)&&(identical(other.rssShmemBytes, _this.rssShmemBytes) || other.rssShmemBytes == _this.rssShmemBytes)&&(identical(other.physicalFootprintBytes, _this.physicalFootprintBytes) || other.physicalFootprintBytes == _this.physicalFootprintBytes)&&(identical(other.privateCommitBytes, _this.privateCommitBytes) || other.privateCommitBytes == _this.privateCommitBytes)&&(identical(other.nativeHeapInUseBytes, _this.nativeHeapInUseBytes) || other.nativeHeapInUseBytes == _this.nativeHeapInUseBytes)&&(identical(other.nativeHeapReservedBytes, _this.nativeHeapReservedBytes) || other.nativeHeapReservedBytes == _this.nativeHeapReservedBytes)&&(identical(other.goBytes, _this.goBytes) || other.goBytes == _this.goBytes)&&(identical(other.runtime, _this.runtime) || other.runtime == _this.runtime)&&(identical(other.tun, _this.tun) || other.tun == _this.tun));
}


@override
int get hashCode {
  final _this = this as CoreMemoryStats;
  return Object.hashAll([runtimeType,_this.rss,_this.sharedIdleBytes,_this.bodyBytes,_this.captureBytes,_this.quickJsBytes,_this.quickJsSlots,_this.jqTreeBytes,_this.jqSlots,_this.connections,_this.mainCache,_this.mainCount,_this.mainTableBytes,_this.programEstimatedBytes,_this.providerCount,_this.providerEstimatedBytes,_this.cachedLeafCount,_this.cachedLeafDerBytes,_this.recordEstimatedBytes,_this.udpStateEstimatedBytes,_this.cacheEntries,_this.cacheStorageEstimatedBytes,_this.fakeIpV4,_this.fakeIpV6,_this.fakeIpStorageEstimatedBytes,_this.ipSourceBytes,_this.asnSourceBytes,_this.siteEstimatedBytes,_this.siteCount,_this.rssAnonBytes,_this.rssFileBytes,_this.rssShmemBytes,_this.physicalFootprintBytes,_this.privateCommitBytes,_this.nativeHeapInUseBytes,_this.nativeHeapReservedBytes,_this.goBytes,_this.runtime,_this.tun]);
}

@override
String toString() {
  final _this = this as CoreMemoryStats;
  return 'CoreMemoryStats(rss: ${_this.rss}, sharedIdleBytes: ${_this.sharedIdleBytes}, bodyBytes: ${_this.bodyBytes}, captureBytes: ${_this.captureBytes}, quickJsBytes: ${_this.quickJsBytes}, quickJsSlots: ${_this.quickJsSlots}, jqTreeBytes: ${_this.jqTreeBytes}, jqSlots: ${_this.jqSlots}, connections: ${_this.connections}, mainCache: ${_this.mainCache}, mainCount: ${_this.mainCount}, mainTableBytes: ${_this.mainTableBytes}, programEstimatedBytes: ${_this.programEstimatedBytes}, providerCount: ${_this.providerCount}, providerEstimatedBytes: ${_this.providerEstimatedBytes}, cachedLeafCount: ${_this.cachedLeafCount}, cachedLeafDerBytes: ${_this.cachedLeafDerBytes}, recordEstimatedBytes: ${_this.recordEstimatedBytes}, udpStateEstimatedBytes: ${_this.udpStateEstimatedBytes}, cacheEntries: ${_this.cacheEntries}, cacheStorageEstimatedBytes: ${_this.cacheStorageEstimatedBytes}, fakeIpV4: ${_this.fakeIpV4}, fakeIpV6: ${_this.fakeIpV6}, fakeIpStorageEstimatedBytes: ${_this.fakeIpStorageEstimatedBytes}, ipSourceBytes: ${_this.ipSourceBytes}, asnSourceBytes: ${_this.asnSourceBytes}, siteEstimatedBytes: ${_this.siteEstimatedBytes}, siteCount: ${_this.siteCount}, rssAnonBytes: ${_this.rssAnonBytes}, rssFileBytes: ${_this.rssFileBytes}, rssShmemBytes: ${_this.rssShmemBytes}, physicalFootprintBytes: ${_this.physicalFootprintBytes}, privateCommitBytes: ${_this.privateCommitBytes}, nativeHeapInUseBytes: ${_this.nativeHeapInUseBytes}, nativeHeapReservedBytes: ${_this.nativeHeapReservedBytes}, goBytes: ${_this.goBytes}, runtime: ${_this.runtime}, tun: ${_this.tun})';
}


}

/// @nodoc
abstract mixin class $CoreMemoryStatsCopyWith<$Res>  {
  factory $CoreMemoryStatsCopyWith(CoreMemoryStats value, $Res Function(CoreMemoryStats) _then) = _$CoreMemoryStatsCopyWithImpl;
@useResult
$Res call({
 int rss, int? sharedIdleBytes, ({int limit, int used,})? bodyBytes, ({int limit, int used,})? captureBytes, ({int limit, int used,})? quickJsBytes, ({int limit, int used,})? quickJsSlots, ({int limit, int used,})? jqTreeBytes, ({int limit, int used,})? jqSlots, ({int? natSlots, int? open, int? udpFlows,})? connections, ({int limit, int used,})? mainCache, int? mainCount, int? mainTableBytes, int? programEstimatedBytes, int? providerCount, int? providerEstimatedBytes, int? cachedLeafCount, int? cachedLeafDerBytes, int? recordEstimatedBytes, int? udpStateEstimatedBytes, int? cacheEntries, int? cacheStorageEstimatedBytes, ({int limit, int used,})? fakeIpV4, ({int limit, int used,})? fakeIpV6, int? fakeIpStorageEstimatedBytes, int? ipSourceBytes, int? asnSourceBytes, int? siteEstimatedBytes, int? siteCount, int? rssAnonBytes, int? rssFileBytes, int? rssShmemBytes, int? physicalFootprintBytes, int? privateCommitBytes, int? nativeHeapInUseBytes, int? nativeHeapReservedBytes, int? goBytes, ({int? aliveTasks, int? globalQueueDepth, int? workers,})? runtime, ({int? dnsHijacked, int? icmpEcho, int? rxDropped, int? rxPackets, int? tcpAccepted, int? tcpActive, int? tcpRefused, int? txErrors, int? udpOversize, int? udpPackets, int? udpReplies, int? udpSessions,})? tun
});




}
/// @nodoc
class _$CoreMemoryStatsCopyWithImpl<$Res>
    implements $CoreMemoryStatsCopyWith<$Res> {
  _$CoreMemoryStatsCopyWithImpl(this._self, this._then);

  final CoreMemoryStats _self;
  final $Res Function(CoreMemoryStats) _then;

/// Create a copy of CoreMemoryStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? rss = null,Object? sharedIdleBytes = freezed,Object? bodyBytes = freezed,Object? captureBytes = freezed,Object? quickJsBytes = freezed,Object? quickJsSlots = freezed,Object? jqTreeBytes = freezed,Object? jqSlots = freezed,Object? connections = freezed,Object? mainCache = freezed,Object? mainCount = freezed,Object? mainTableBytes = freezed,Object? programEstimatedBytes = freezed,Object? providerCount = freezed,Object? providerEstimatedBytes = freezed,Object? cachedLeafCount = freezed,Object? cachedLeafDerBytes = freezed,Object? recordEstimatedBytes = freezed,Object? udpStateEstimatedBytes = freezed,Object? cacheEntries = freezed,Object? cacheStorageEstimatedBytes = freezed,Object? fakeIpV4 = freezed,Object? fakeIpV6 = freezed,Object? fakeIpStorageEstimatedBytes = freezed,Object? ipSourceBytes = freezed,Object? asnSourceBytes = freezed,Object? siteEstimatedBytes = freezed,Object? siteCount = freezed,Object? rssAnonBytes = freezed,Object? rssFileBytes = freezed,Object? rssShmemBytes = freezed,Object? physicalFootprintBytes = freezed,Object? privateCommitBytes = freezed,Object? nativeHeapInUseBytes = freezed,Object? nativeHeapReservedBytes = freezed,Object? goBytes = freezed,Object? runtime = freezed,Object? tun = freezed,}) {
  return _then(CoreMemoryStats(
rss: null == rss ? _self.rss : rss // ignore: cast_nullable_to_non_nullable
as int,sharedIdleBytes: freezed == sharedIdleBytes ? _self.sharedIdleBytes : sharedIdleBytes // ignore: cast_nullable_to_non_nullable
as int?,bodyBytes: freezed == bodyBytes ? _self.bodyBytes : bodyBytes // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,captureBytes: freezed == captureBytes ? _self.captureBytes : captureBytes // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,quickJsBytes: freezed == quickJsBytes ? _self.quickJsBytes : quickJsBytes // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,quickJsSlots: freezed == quickJsSlots ? _self.quickJsSlots : quickJsSlots // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,jqTreeBytes: freezed == jqTreeBytes ? _self.jqTreeBytes : jqTreeBytes // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,jqSlots: freezed == jqSlots ? _self.jqSlots : jqSlots // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,connections: freezed == connections ? _self.connections : connections // ignore: cast_nullable_to_non_nullable
as ({int? natSlots, int? open, int? udpFlows,})?,mainCache: freezed == mainCache ? _self.mainCache : mainCache // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,mainCount: freezed == mainCount ? _self.mainCount : mainCount // ignore: cast_nullable_to_non_nullable
as int?,mainTableBytes: freezed == mainTableBytes ? _self.mainTableBytes : mainTableBytes // ignore: cast_nullable_to_non_nullable
as int?,programEstimatedBytes: freezed == programEstimatedBytes ? _self.programEstimatedBytes : programEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,providerCount: freezed == providerCount ? _self.providerCount : providerCount // ignore: cast_nullable_to_non_nullable
as int?,providerEstimatedBytes: freezed == providerEstimatedBytes ? _self.providerEstimatedBytes : providerEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,cachedLeafCount: freezed == cachedLeafCount ? _self.cachedLeafCount : cachedLeafCount // ignore: cast_nullable_to_non_nullable
as int?,cachedLeafDerBytes: freezed == cachedLeafDerBytes ? _self.cachedLeafDerBytes : cachedLeafDerBytes // ignore: cast_nullable_to_non_nullable
as int?,recordEstimatedBytes: freezed == recordEstimatedBytes ? _self.recordEstimatedBytes : recordEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,udpStateEstimatedBytes: freezed == udpStateEstimatedBytes ? _self.udpStateEstimatedBytes : udpStateEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,cacheEntries: freezed == cacheEntries ? _self.cacheEntries : cacheEntries // ignore: cast_nullable_to_non_nullable
as int?,cacheStorageEstimatedBytes: freezed == cacheStorageEstimatedBytes ? _self.cacheStorageEstimatedBytes : cacheStorageEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,fakeIpV4: freezed == fakeIpV4 ? _self.fakeIpV4 : fakeIpV4 // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,fakeIpV6: freezed == fakeIpV6 ? _self.fakeIpV6 : fakeIpV6 // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,fakeIpStorageEstimatedBytes: freezed == fakeIpStorageEstimatedBytes ? _self.fakeIpStorageEstimatedBytes : fakeIpStorageEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,ipSourceBytes: freezed == ipSourceBytes ? _self.ipSourceBytes : ipSourceBytes // ignore: cast_nullable_to_non_nullable
as int?,asnSourceBytes: freezed == asnSourceBytes ? _self.asnSourceBytes : asnSourceBytes // ignore: cast_nullable_to_non_nullable
as int?,siteEstimatedBytes: freezed == siteEstimatedBytes ? _self.siteEstimatedBytes : siteEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,siteCount: freezed == siteCount ? _self.siteCount : siteCount // ignore: cast_nullable_to_non_nullable
as int?,rssAnonBytes: freezed == rssAnonBytes ? _self.rssAnonBytes : rssAnonBytes // ignore: cast_nullable_to_non_nullable
as int?,rssFileBytes: freezed == rssFileBytes ? _self.rssFileBytes : rssFileBytes // ignore: cast_nullable_to_non_nullable
as int?,rssShmemBytes: freezed == rssShmemBytes ? _self.rssShmemBytes : rssShmemBytes // ignore: cast_nullable_to_non_nullable
as int?,physicalFootprintBytes: freezed == physicalFootprintBytes ? _self.physicalFootprintBytes : physicalFootprintBytes // ignore: cast_nullable_to_non_nullable
as int?,privateCommitBytes: freezed == privateCommitBytes ? _self.privateCommitBytes : privateCommitBytes // ignore: cast_nullable_to_non_nullable
as int?,nativeHeapInUseBytes: freezed == nativeHeapInUseBytes ? _self.nativeHeapInUseBytes : nativeHeapInUseBytes // ignore: cast_nullable_to_non_nullable
as int?,nativeHeapReservedBytes: freezed == nativeHeapReservedBytes ? _self.nativeHeapReservedBytes : nativeHeapReservedBytes // ignore: cast_nullable_to_non_nullable
as int?,goBytes: freezed == goBytes ? _self.goBytes : goBytes // ignore: cast_nullable_to_non_nullable
as int?,runtime: freezed == runtime ? _self.runtime : runtime // ignore: cast_nullable_to_non_nullable
as ({int? aliveTasks, int? globalQueueDepth, int? workers,})?,tun: freezed == tun ? _self.tun : tun // ignore: cast_nullable_to_non_nullable
as ({int? dnsHijacked, int? icmpEcho, int? rxDropped, int? rxPackets, int? tcpAccepted, int? tcpActive, int? tcpRefused, int? txErrors, int? udpOversize, int? udpPackets, int? udpReplies, int? udpSessions,})?,
  ));
}

}


/// Adds pattern-matching-related methods to [CoreMemoryStats].
extension CoreMemoryStatsPatterns on CoreMemoryStats {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CoreMemoryStats value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CoreMemoryStats() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CoreMemoryStats value)  $default,){
final _that = this;
switch (_that) {
case _CoreMemoryStats():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CoreMemoryStats value)?  $default,){
final _that = this;
switch (_that) {
case _CoreMemoryStats() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int rss,  int? sharedIdleBytes,  ({int limit, int used,})? bodyBytes,  ({int limit, int used,})? captureBytes,  ({int limit, int used,})? quickJsBytes,  ({int limit, int used,})? quickJsSlots,  ({int limit, int used,})? jqTreeBytes,  ({int limit, int used,})? jqSlots,  ({int? natSlots, int? open, int? udpFlows,})? connections,  ({int limit, int used,})? mainCache,  int? mainCount,  int? mainTableBytes,  int? programEstimatedBytes,  int? providerCount,  int? providerEstimatedBytes,  int? cachedLeafCount,  int? cachedLeafDerBytes,  int? recordEstimatedBytes,  int? udpStateEstimatedBytes,  int? cacheEntries,  int? cacheStorageEstimatedBytes,  ({int limit, int used,})? fakeIpV4,  ({int limit, int used,})? fakeIpV6,  int? fakeIpStorageEstimatedBytes,  int? ipSourceBytes,  int? asnSourceBytes,  int? siteEstimatedBytes,  int? siteCount,  int? rssAnonBytes,  int? rssFileBytes,  int? rssShmemBytes,  int? physicalFootprintBytes,  int? privateCommitBytes,  int? nativeHeapInUseBytes,  int? nativeHeapReservedBytes,  int? goBytes,  ({int? aliveTasks, int? globalQueueDepth, int? workers,})? runtime,  ({int? dnsHijacked, int? icmpEcho, int? rxDropped, int? rxPackets, int? tcpAccepted, int? tcpActive, int? tcpRefused, int? txErrors, int? udpOversize, int? udpPackets, int? udpReplies, int? udpSessions,})? tun)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CoreMemoryStats() when $default != null:
return $default(_that.rss,_that.sharedIdleBytes,_that.bodyBytes,_that.captureBytes,_that.quickJsBytes,_that.quickJsSlots,_that.jqTreeBytes,_that.jqSlots,_that.connections,_that.mainCache,_that.mainCount,_that.mainTableBytes,_that.programEstimatedBytes,_that.providerCount,_that.providerEstimatedBytes,_that.cachedLeafCount,_that.cachedLeafDerBytes,_that.recordEstimatedBytes,_that.udpStateEstimatedBytes,_that.cacheEntries,_that.cacheStorageEstimatedBytes,_that.fakeIpV4,_that.fakeIpV6,_that.fakeIpStorageEstimatedBytes,_that.ipSourceBytes,_that.asnSourceBytes,_that.siteEstimatedBytes,_that.siteCount,_that.rssAnonBytes,_that.rssFileBytes,_that.rssShmemBytes,_that.physicalFootprintBytes,_that.privateCommitBytes,_that.nativeHeapInUseBytes,_that.nativeHeapReservedBytes,_that.goBytes,_that.runtime,_that.tun);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int rss,  int? sharedIdleBytes,  ({int limit, int used,})? bodyBytes,  ({int limit, int used,})? captureBytes,  ({int limit, int used,})? quickJsBytes,  ({int limit, int used,})? quickJsSlots,  ({int limit, int used,})? jqTreeBytes,  ({int limit, int used,})? jqSlots,  ({int? natSlots, int? open, int? udpFlows,})? connections,  ({int limit, int used,})? mainCache,  int? mainCount,  int? mainTableBytes,  int? programEstimatedBytes,  int? providerCount,  int? providerEstimatedBytes,  int? cachedLeafCount,  int? cachedLeafDerBytes,  int? recordEstimatedBytes,  int? udpStateEstimatedBytes,  int? cacheEntries,  int? cacheStorageEstimatedBytes,  ({int limit, int used,})? fakeIpV4,  ({int limit, int used,})? fakeIpV6,  int? fakeIpStorageEstimatedBytes,  int? ipSourceBytes,  int? asnSourceBytes,  int? siteEstimatedBytes,  int? siteCount,  int? rssAnonBytes,  int? rssFileBytes,  int? rssShmemBytes,  int? physicalFootprintBytes,  int? privateCommitBytes,  int? nativeHeapInUseBytes,  int? nativeHeapReservedBytes,  int? goBytes,  ({int? aliveTasks, int? globalQueueDepth, int? workers,})? runtime,  ({int? dnsHijacked, int? icmpEcho, int? rxDropped, int? rxPackets, int? tcpAccepted, int? tcpActive, int? tcpRefused, int? txErrors, int? udpOversize, int? udpPackets, int? udpReplies, int? udpSessions,})? tun)  $default,) {final _that = this;
switch (_that) {
case _CoreMemoryStats():
return $default(_that.rss,_that.sharedIdleBytes,_that.bodyBytes,_that.captureBytes,_that.quickJsBytes,_that.quickJsSlots,_that.jqTreeBytes,_that.jqSlots,_that.connections,_that.mainCache,_that.mainCount,_that.mainTableBytes,_that.programEstimatedBytes,_that.providerCount,_that.providerEstimatedBytes,_that.cachedLeafCount,_that.cachedLeafDerBytes,_that.recordEstimatedBytes,_that.udpStateEstimatedBytes,_that.cacheEntries,_that.cacheStorageEstimatedBytes,_that.fakeIpV4,_that.fakeIpV6,_that.fakeIpStorageEstimatedBytes,_that.ipSourceBytes,_that.asnSourceBytes,_that.siteEstimatedBytes,_that.siteCount,_that.rssAnonBytes,_that.rssFileBytes,_that.rssShmemBytes,_that.physicalFootprintBytes,_that.privateCommitBytes,_that.nativeHeapInUseBytes,_that.nativeHeapReservedBytes,_that.goBytes,_that.runtime,_that.tun);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int rss,  int? sharedIdleBytes,  ({int limit, int used,})? bodyBytes,  ({int limit, int used,})? captureBytes,  ({int limit, int used,})? quickJsBytes,  ({int limit, int used,})? quickJsSlots,  ({int limit, int used,})? jqTreeBytes,  ({int limit, int used,})? jqSlots,  ({int? natSlots, int? open, int? udpFlows,})? connections,  ({int limit, int used,})? mainCache,  int? mainCount,  int? mainTableBytes,  int? programEstimatedBytes,  int? providerCount,  int? providerEstimatedBytes,  int? cachedLeafCount,  int? cachedLeafDerBytes,  int? recordEstimatedBytes,  int? udpStateEstimatedBytes,  int? cacheEntries,  int? cacheStorageEstimatedBytes,  ({int limit, int used,})? fakeIpV4,  ({int limit, int used,})? fakeIpV6,  int? fakeIpStorageEstimatedBytes,  int? ipSourceBytes,  int? asnSourceBytes,  int? siteEstimatedBytes,  int? siteCount,  int? rssAnonBytes,  int? rssFileBytes,  int? rssShmemBytes,  int? physicalFootprintBytes,  int? privateCommitBytes,  int? nativeHeapInUseBytes,  int? nativeHeapReservedBytes,  int? goBytes,  ({int? aliveTasks, int? globalQueueDepth, int? workers,})? runtime,  ({int? dnsHijacked, int? icmpEcho, int? rxDropped, int? rxPackets, int? tcpAccepted, int? tcpActive, int? tcpRefused, int? txErrors, int? udpOversize, int? udpPackets, int? udpReplies, int? udpSessions,})? tun)?  $default,) {final _that = this;
switch (_that) {
case _CoreMemoryStats() when $default != null:
return $default(_that.rss,_that.sharedIdleBytes,_that.bodyBytes,_that.captureBytes,_that.quickJsBytes,_that.quickJsSlots,_that.jqTreeBytes,_that.jqSlots,_that.connections,_that.mainCache,_that.mainCount,_that.mainTableBytes,_that.programEstimatedBytes,_that.providerCount,_that.providerEstimatedBytes,_that.cachedLeafCount,_that.cachedLeafDerBytes,_that.recordEstimatedBytes,_that.udpStateEstimatedBytes,_that.cacheEntries,_that.cacheStorageEstimatedBytes,_that.fakeIpV4,_that.fakeIpV6,_that.fakeIpStorageEstimatedBytes,_that.ipSourceBytes,_that.asnSourceBytes,_that.siteEstimatedBytes,_that.siteCount,_that.rssAnonBytes,_that.rssFileBytes,_that.rssShmemBytes,_that.physicalFootprintBytes,_that.privateCommitBytes,_that.nativeHeapInUseBytes,_that.nativeHeapReservedBytes,_that.goBytes,_that.runtime,_that.tun);case _:
  return null;

}
}

}

/// @nodoc


class _CoreMemoryStats implements CoreMemoryStats {
  const _CoreMemoryStats({this.rss = 0, this.sharedIdleBytes, this.bodyBytes, this.captureBytes, this.quickJsBytes, this.quickJsSlots, this.jqTreeBytes, this.jqSlots, this.connections, this.mainCache, this.mainCount, this.mainTableBytes, this.programEstimatedBytes, this.providerCount, this.providerEstimatedBytes, this.cachedLeafCount, this.cachedLeafDerBytes, this.recordEstimatedBytes, this.udpStateEstimatedBytes, this.cacheEntries, this.cacheStorageEstimatedBytes, this.fakeIpV4, this.fakeIpV6, this.fakeIpStorageEstimatedBytes, this.ipSourceBytes, this.asnSourceBytes, this.siteEstimatedBytes, this.siteCount, this.rssAnonBytes, this.rssFileBytes, this.rssShmemBytes, this.physicalFootprintBytes, this.privateCommitBytes, this.nativeHeapInUseBytes, this.nativeHeapReservedBytes, this.goBytes, this.runtime, this.tun});
  

@override@JsonKey() final  int rss;
@override final  int? sharedIdleBytes;
@override final  ({int limit, int used,})? bodyBytes;
@override final  ({int limit, int used,})? captureBytes;
@override final  ({int limit, int used,})? quickJsBytes;
@override final  ({int limit, int used,})? quickJsSlots;
@override final  ({int limit, int used,})? jqTreeBytes;
@override final  ({int limit, int used,})? jqSlots;
@override final  ({int? natSlots, int? open, int? udpFlows,})? connections;
@override final  ({int limit, int used,})? mainCache;
@override final  int? mainCount;
@override final  int? mainTableBytes;
@override final  int? programEstimatedBytes;
@override final  int? providerCount;
@override final  int? providerEstimatedBytes;
@override final  int? cachedLeafCount;
@override final  int? cachedLeafDerBytes;
@override final  int? recordEstimatedBytes;
@override final  int? udpStateEstimatedBytes;
@override final  int? cacheEntries;
@override final  int? cacheStorageEstimatedBytes;
@override final  ({int limit, int used,})? fakeIpV4;
@override final  ({int limit, int used,})? fakeIpV6;
@override final  int? fakeIpStorageEstimatedBytes;
@override final  int? ipSourceBytes;
@override final  int? asnSourceBytes;
@override final  int? siteEstimatedBytes;
@override final  int? siteCount;
@override final  int? rssAnonBytes;
@override final  int? rssFileBytes;
@override final  int? rssShmemBytes;
@override final  int? physicalFootprintBytes;
@override final  int? privateCommitBytes;
@override final  int? nativeHeapInUseBytes;
@override final  int? nativeHeapReservedBytes;
@override final  int? goBytes;
@override final  ({int? aliveTasks, int? globalQueueDepth, int? workers,})? runtime;
@override final  ({int? dnsHijacked, int? icmpEcho, int? rxDropped, int? rxPackets, int? tcpAccepted, int? tcpActive, int? tcpRefused, int? txErrors, int? udpOversize, int? udpPackets, int? udpReplies, int? udpSessions,})? tun;

/// Create a copy of CoreMemoryStats
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CoreMemoryStatsCopyWith<_CoreMemoryStats> get copyWith => __$CoreMemoryStatsCopyWithImpl<_CoreMemoryStats>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _CoreMemoryStats&&(identical(other.rss, rss) || other.rss == rss)&&(identical(other.sharedIdleBytes, sharedIdleBytes) || other.sharedIdleBytes == sharedIdleBytes)&&(identical(other.bodyBytes, bodyBytes) || other.bodyBytes == bodyBytes)&&(identical(other.captureBytes, captureBytes) || other.captureBytes == captureBytes)&&(identical(other.quickJsBytes, quickJsBytes) || other.quickJsBytes == quickJsBytes)&&(identical(other.quickJsSlots, quickJsSlots) || other.quickJsSlots == quickJsSlots)&&(identical(other.jqTreeBytes, jqTreeBytes) || other.jqTreeBytes == jqTreeBytes)&&(identical(other.jqSlots, jqSlots) || other.jqSlots == jqSlots)&&(identical(other.connections, connections) || other.connections == connections)&&(identical(other.mainCache, mainCache) || other.mainCache == mainCache)&&(identical(other.mainCount, mainCount) || other.mainCount == mainCount)&&(identical(other.mainTableBytes, mainTableBytes) || other.mainTableBytes == mainTableBytes)&&(identical(other.programEstimatedBytes, programEstimatedBytes) || other.programEstimatedBytes == programEstimatedBytes)&&(identical(other.providerCount, providerCount) || other.providerCount == providerCount)&&(identical(other.providerEstimatedBytes, providerEstimatedBytes) || other.providerEstimatedBytes == providerEstimatedBytes)&&(identical(other.cachedLeafCount, cachedLeafCount) || other.cachedLeafCount == cachedLeafCount)&&(identical(other.cachedLeafDerBytes, cachedLeafDerBytes) || other.cachedLeafDerBytes == cachedLeafDerBytes)&&(identical(other.recordEstimatedBytes, recordEstimatedBytes) || other.recordEstimatedBytes == recordEstimatedBytes)&&(identical(other.udpStateEstimatedBytes, udpStateEstimatedBytes) || other.udpStateEstimatedBytes == udpStateEstimatedBytes)&&(identical(other.cacheEntries, cacheEntries) || other.cacheEntries == cacheEntries)&&(identical(other.cacheStorageEstimatedBytes, cacheStorageEstimatedBytes) || other.cacheStorageEstimatedBytes == cacheStorageEstimatedBytes)&&(identical(other.fakeIpV4, fakeIpV4) || other.fakeIpV4 == fakeIpV4)&&(identical(other.fakeIpV6, fakeIpV6) || other.fakeIpV6 == fakeIpV6)&&(identical(other.fakeIpStorageEstimatedBytes, fakeIpStorageEstimatedBytes) || other.fakeIpStorageEstimatedBytes == fakeIpStorageEstimatedBytes)&&(identical(other.ipSourceBytes, ipSourceBytes) || other.ipSourceBytes == ipSourceBytes)&&(identical(other.asnSourceBytes, asnSourceBytes) || other.asnSourceBytes == asnSourceBytes)&&(identical(other.siteEstimatedBytes, siteEstimatedBytes) || other.siteEstimatedBytes == siteEstimatedBytes)&&(identical(other.siteCount, siteCount) || other.siteCount == siteCount)&&(identical(other.rssAnonBytes, rssAnonBytes) || other.rssAnonBytes == rssAnonBytes)&&(identical(other.rssFileBytes, rssFileBytes) || other.rssFileBytes == rssFileBytes)&&(identical(other.rssShmemBytes, rssShmemBytes) || other.rssShmemBytes == rssShmemBytes)&&(identical(other.physicalFootprintBytes, physicalFootprintBytes) || other.physicalFootprintBytes == physicalFootprintBytes)&&(identical(other.privateCommitBytes, privateCommitBytes) || other.privateCommitBytes == privateCommitBytes)&&(identical(other.nativeHeapInUseBytes, nativeHeapInUseBytes) || other.nativeHeapInUseBytes == nativeHeapInUseBytes)&&(identical(other.nativeHeapReservedBytes, nativeHeapReservedBytes) || other.nativeHeapReservedBytes == nativeHeapReservedBytes)&&(identical(other.goBytes, goBytes) || other.goBytes == goBytes)&&(identical(other.runtime, runtime) || other.runtime == runtime)&&(identical(other.tun, tun) || other.tun == tun));
}


@override
int get hashCode {
    return Object.hashAll([runtimeType,rss,sharedIdleBytes,bodyBytes,captureBytes,quickJsBytes,quickJsSlots,jqTreeBytes,jqSlots,connections,mainCache,mainCount,mainTableBytes,programEstimatedBytes,providerCount,providerEstimatedBytes,cachedLeafCount,cachedLeafDerBytes,recordEstimatedBytes,udpStateEstimatedBytes,cacheEntries,cacheStorageEstimatedBytes,fakeIpV4,fakeIpV6,fakeIpStorageEstimatedBytes,ipSourceBytes,asnSourceBytes,siteEstimatedBytes,siteCount,rssAnonBytes,rssFileBytes,rssShmemBytes,physicalFootprintBytes,privateCommitBytes,nativeHeapInUseBytes,nativeHeapReservedBytes,goBytes,runtime,tun]);
}

@override
String toString() {
    return 'CoreMemoryStats(rss: $rss, sharedIdleBytes: $sharedIdleBytes, bodyBytes: $bodyBytes, captureBytes: $captureBytes, quickJsBytes: $quickJsBytes, quickJsSlots: $quickJsSlots, jqTreeBytes: $jqTreeBytes, jqSlots: $jqSlots, connections: $connections, mainCache: $mainCache, mainCount: $mainCount, mainTableBytes: $mainTableBytes, programEstimatedBytes: $programEstimatedBytes, providerCount: $providerCount, providerEstimatedBytes: $providerEstimatedBytes, cachedLeafCount: $cachedLeafCount, cachedLeafDerBytes: $cachedLeafDerBytes, recordEstimatedBytes: $recordEstimatedBytes, udpStateEstimatedBytes: $udpStateEstimatedBytes, cacheEntries: $cacheEntries, cacheStorageEstimatedBytes: $cacheStorageEstimatedBytes, fakeIpV4: $fakeIpV4, fakeIpV6: $fakeIpV6, fakeIpStorageEstimatedBytes: $fakeIpStorageEstimatedBytes, ipSourceBytes: $ipSourceBytes, asnSourceBytes: $asnSourceBytes, siteEstimatedBytes: $siteEstimatedBytes, siteCount: $siteCount, rssAnonBytes: $rssAnonBytes, rssFileBytes: $rssFileBytes, rssShmemBytes: $rssShmemBytes, physicalFootprintBytes: $physicalFootprintBytes, privateCommitBytes: $privateCommitBytes, nativeHeapInUseBytes: $nativeHeapInUseBytes, nativeHeapReservedBytes: $nativeHeapReservedBytes, goBytes: $goBytes, runtime: $runtime, tun: $tun)';
}


}

/// @nodoc
abstract mixin class _$CoreMemoryStatsCopyWith<$Res> implements $CoreMemoryStatsCopyWith<$Res> {
  factory _$CoreMemoryStatsCopyWith(_CoreMemoryStats value, $Res Function(_CoreMemoryStats) _then) = __$CoreMemoryStatsCopyWithImpl;
@override @useResult
$Res call({
 int rss, int? sharedIdleBytes, ({int limit, int used,})? bodyBytes, ({int limit, int used,})? captureBytes, ({int limit, int used,})? quickJsBytes, ({int limit, int used,})? quickJsSlots, ({int limit, int used,})? jqTreeBytes, ({int limit, int used,})? jqSlots, ({int? natSlots, int? open, int? udpFlows,})? connections, ({int limit, int used,})? mainCache, int? mainCount, int? mainTableBytes, int? programEstimatedBytes, int? providerCount, int? providerEstimatedBytes, int? cachedLeafCount, int? cachedLeafDerBytes, int? recordEstimatedBytes, int? udpStateEstimatedBytes, int? cacheEntries, int? cacheStorageEstimatedBytes, ({int limit, int used,})? fakeIpV4, ({int limit, int used,})? fakeIpV6, int? fakeIpStorageEstimatedBytes, int? ipSourceBytes, int? asnSourceBytes, int? siteEstimatedBytes, int? siteCount, int? rssAnonBytes, int? rssFileBytes, int? rssShmemBytes, int? physicalFootprintBytes, int? privateCommitBytes, int? nativeHeapInUseBytes, int? nativeHeapReservedBytes, int? goBytes, ({int? aliveTasks, int? globalQueueDepth, int? workers,})? runtime, ({int? dnsHijacked, int? icmpEcho, int? rxDropped, int? rxPackets, int? tcpAccepted, int? tcpActive, int? tcpRefused, int? txErrors, int? udpOversize, int? udpPackets, int? udpReplies, int? udpSessions,})? tun
});




}
/// @nodoc
class __$CoreMemoryStatsCopyWithImpl<$Res>
    implements _$CoreMemoryStatsCopyWith<$Res> {
  __$CoreMemoryStatsCopyWithImpl(this._self, this._then);

  final _CoreMemoryStats _self;
  final $Res Function(_CoreMemoryStats) _then;

/// Create a copy of CoreMemoryStats
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? rss = null,Object? sharedIdleBytes = freezed,Object? bodyBytes = freezed,Object? captureBytes = freezed,Object? quickJsBytes = freezed,Object? quickJsSlots = freezed,Object? jqTreeBytes = freezed,Object? jqSlots = freezed,Object? connections = freezed,Object? mainCache = freezed,Object? mainCount = freezed,Object? mainTableBytes = freezed,Object? programEstimatedBytes = freezed,Object? providerCount = freezed,Object? providerEstimatedBytes = freezed,Object? cachedLeafCount = freezed,Object? cachedLeafDerBytes = freezed,Object? recordEstimatedBytes = freezed,Object? udpStateEstimatedBytes = freezed,Object? cacheEntries = freezed,Object? cacheStorageEstimatedBytes = freezed,Object? fakeIpV4 = freezed,Object? fakeIpV6 = freezed,Object? fakeIpStorageEstimatedBytes = freezed,Object? ipSourceBytes = freezed,Object? asnSourceBytes = freezed,Object? siteEstimatedBytes = freezed,Object? siteCount = freezed,Object? rssAnonBytes = freezed,Object? rssFileBytes = freezed,Object? rssShmemBytes = freezed,Object? physicalFootprintBytes = freezed,Object? privateCommitBytes = freezed,Object? nativeHeapInUseBytes = freezed,Object? nativeHeapReservedBytes = freezed,Object? goBytes = freezed,Object? runtime = freezed,Object? tun = freezed,}) {
  return _then(_CoreMemoryStats(
rss: null == rss ? _self.rss : rss // ignore: cast_nullable_to_non_nullable
as int,sharedIdleBytes: freezed == sharedIdleBytes ? _self.sharedIdleBytes : sharedIdleBytes // ignore: cast_nullable_to_non_nullable
as int?,bodyBytes: freezed == bodyBytes ? _self.bodyBytes : bodyBytes // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,captureBytes: freezed == captureBytes ? _self.captureBytes : captureBytes // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,quickJsBytes: freezed == quickJsBytes ? _self.quickJsBytes : quickJsBytes // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,quickJsSlots: freezed == quickJsSlots ? _self.quickJsSlots : quickJsSlots // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,jqTreeBytes: freezed == jqTreeBytes ? _self.jqTreeBytes : jqTreeBytes // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,jqSlots: freezed == jqSlots ? _self.jqSlots : jqSlots // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,connections: freezed == connections ? _self.connections : connections // ignore: cast_nullable_to_non_nullable
as ({int? natSlots, int? open, int? udpFlows,})?,mainCache: freezed == mainCache ? _self.mainCache : mainCache // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,mainCount: freezed == mainCount ? _self.mainCount : mainCount // ignore: cast_nullable_to_non_nullable
as int?,mainTableBytes: freezed == mainTableBytes ? _self.mainTableBytes : mainTableBytes // ignore: cast_nullable_to_non_nullable
as int?,programEstimatedBytes: freezed == programEstimatedBytes ? _self.programEstimatedBytes : programEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,providerCount: freezed == providerCount ? _self.providerCount : providerCount // ignore: cast_nullable_to_non_nullable
as int?,providerEstimatedBytes: freezed == providerEstimatedBytes ? _self.providerEstimatedBytes : providerEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,cachedLeafCount: freezed == cachedLeafCount ? _self.cachedLeafCount : cachedLeafCount // ignore: cast_nullable_to_non_nullable
as int?,cachedLeafDerBytes: freezed == cachedLeafDerBytes ? _self.cachedLeafDerBytes : cachedLeafDerBytes // ignore: cast_nullable_to_non_nullable
as int?,recordEstimatedBytes: freezed == recordEstimatedBytes ? _self.recordEstimatedBytes : recordEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,udpStateEstimatedBytes: freezed == udpStateEstimatedBytes ? _self.udpStateEstimatedBytes : udpStateEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,cacheEntries: freezed == cacheEntries ? _self.cacheEntries : cacheEntries // ignore: cast_nullable_to_non_nullable
as int?,cacheStorageEstimatedBytes: freezed == cacheStorageEstimatedBytes ? _self.cacheStorageEstimatedBytes : cacheStorageEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,fakeIpV4: freezed == fakeIpV4 ? _self.fakeIpV4 : fakeIpV4 // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,fakeIpV6: freezed == fakeIpV6 ? _self.fakeIpV6 : fakeIpV6 // ignore: cast_nullable_to_non_nullable
as ({int limit, int used,})?,fakeIpStorageEstimatedBytes: freezed == fakeIpStorageEstimatedBytes ? _self.fakeIpStorageEstimatedBytes : fakeIpStorageEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,ipSourceBytes: freezed == ipSourceBytes ? _self.ipSourceBytes : ipSourceBytes // ignore: cast_nullable_to_non_nullable
as int?,asnSourceBytes: freezed == asnSourceBytes ? _self.asnSourceBytes : asnSourceBytes // ignore: cast_nullable_to_non_nullable
as int?,siteEstimatedBytes: freezed == siteEstimatedBytes ? _self.siteEstimatedBytes : siteEstimatedBytes // ignore: cast_nullable_to_non_nullable
as int?,siteCount: freezed == siteCount ? _self.siteCount : siteCount // ignore: cast_nullable_to_non_nullable
as int?,rssAnonBytes: freezed == rssAnonBytes ? _self.rssAnonBytes : rssAnonBytes // ignore: cast_nullable_to_non_nullable
as int?,rssFileBytes: freezed == rssFileBytes ? _self.rssFileBytes : rssFileBytes // ignore: cast_nullable_to_non_nullable
as int?,rssShmemBytes: freezed == rssShmemBytes ? _self.rssShmemBytes : rssShmemBytes // ignore: cast_nullable_to_non_nullable
as int?,physicalFootprintBytes: freezed == physicalFootprintBytes ? _self.physicalFootprintBytes : physicalFootprintBytes // ignore: cast_nullable_to_non_nullable
as int?,privateCommitBytes: freezed == privateCommitBytes ? _self.privateCommitBytes : privateCommitBytes // ignore: cast_nullable_to_non_nullable
as int?,nativeHeapInUseBytes: freezed == nativeHeapInUseBytes ? _self.nativeHeapInUseBytes : nativeHeapInUseBytes // ignore: cast_nullable_to_non_nullable
as int?,nativeHeapReservedBytes: freezed == nativeHeapReservedBytes ? _self.nativeHeapReservedBytes : nativeHeapReservedBytes // ignore: cast_nullable_to_non_nullable
as int?,goBytes: freezed == goBytes ? _self.goBytes : goBytes // ignore: cast_nullable_to_non_nullable
as int?,runtime: freezed == runtime ? _self.runtime : runtime // ignore: cast_nullable_to_non_nullable
as ({int? aliveTasks, int? globalQueueDepth, int? workers,})?,tun: freezed == tun ? _self.tun : tun // ignore: cast_nullable_to_non_nullable
as ({int? dnsHijacked, int? icmpEcho, int? rxDropped, int? rxPackets, int? tcpAccepted, int? tcpActive, int? tcpRefused, int? txErrors, int? udpOversize, int? udpPackets, int? udpReplies, int? udpSessions,})?,
  ));
}


}


/// @nodoc
mixin _$ExternalProvider {

 String get name; String get type; String? get path; int get count;@JsonKey(name: 'subscription-info', fromJson: subscriptionInfoFormCore) SubscriptionInfo? get subscriptionInfo;@JsonKey(name: 'vehicle-type') String get vehicleType;@JsonKey(name: 'update-at') DateTime get updateAt;
/// Create a copy of ExternalProvider
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ExternalProviderCopyWith<ExternalProvider> get copyWith => _$ExternalProviderCopyWithImpl<ExternalProvider>(this as ExternalProvider, _$identity);

  /// Serializes this ExternalProvider to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as ExternalProvider;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ExternalProvider&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.path, _this.path) || other.path == _this.path)&&(identical(other.count, _this.count) || other.count == _this.count)&&(identical(other.subscriptionInfo, _this.subscriptionInfo) || other.subscriptionInfo == _this.subscriptionInfo)&&(identical(other.vehicleType, _this.vehicleType) || other.vehicleType == _this.vehicleType)&&(identical(other.updateAt, _this.updateAt) || other.updateAt == _this.updateAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as ExternalProvider;
  return Object.hash(runtimeType,_this.name,_this.type,_this.path,_this.count,_this.subscriptionInfo,_this.vehicleType,_this.updateAt);
}

@override
String toString() {
  final _this = this as ExternalProvider;
  return 'ExternalProvider(name: ${_this.name}, type: ${_this.type}, path: ${_this.path}, count: ${_this.count}, subscriptionInfo: ${_this.subscriptionInfo}, vehicleType: ${_this.vehicleType}, updateAt: ${_this.updateAt})';
}


}

/// @nodoc
abstract mixin class $ExternalProviderCopyWith<$Res>  {
  factory $ExternalProviderCopyWith(ExternalProvider value, $Res Function(ExternalProvider) _then) = _$ExternalProviderCopyWithImpl;
@useResult
$Res call({
 String name, String type, String? path, int count,@JsonKey(name: 'subscription-info', fromJson: subscriptionInfoFormCore) SubscriptionInfo? subscriptionInfo,@JsonKey(name: 'vehicle-type') String vehicleType,@JsonKey(name: 'update-at') DateTime updateAt
});


$SubscriptionInfoCopyWith<$Res>? get subscriptionInfo;

}
/// @nodoc
class _$ExternalProviderCopyWithImpl<$Res>
    implements $ExternalProviderCopyWith<$Res> {
  _$ExternalProviderCopyWithImpl(this._self, this._then);

  final ExternalProvider _self;
  final $Res Function(ExternalProvider) _then;

/// Create a copy of ExternalProvider
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? type = null,Object? path = freezed,Object? count = null,Object? subscriptionInfo = freezed,Object? vehicleType = null,Object? updateAt = null,}) {
  return _then(ExternalProvider(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,path: freezed == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String?,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,subscriptionInfo: freezed == subscriptionInfo ? _self.subscriptionInfo : subscriptionInfo // ignore: cast_nullable_to_non_nullable
as SubscriptionInfo?,vehicleType: null == vehicleType ? _self.vehicleType : vehicleType // ignore: cast_nullable_to_non_nullable
as String,updateAt: null == updateAt ? _self.updateAt : updateAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}
/// Create a copy of ExternalProvider
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SubscriptionInfoCopyWith<$Res>? get subscriptionInfo {
    if (_self.subscriptionInfo == null) {
    return null;
  }

  return $SubscriptionInfoCopyWith<$Res>(_self.subscriptionInfo!, (value) {
    return _then(_self.copyWith(subscriptionInfo: value));
  });
}
}


/// Adds pattern-matching-related methods to [ExternalProvider].
extension ExternalProviderPatterns on ExternalProvider {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ExternalProvider value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ExternalProvider() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ExternalProvider value)  $default,){
final _that = this;
switch (_that) {
case _ExternalProvider():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ExternalProvider value)?  $default,){
final _that = this;
switch (_that) {
case _ExternalProvider() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name,  String type,  String? path,  int count, @JsonKey(name: 'subscription-info', fromJson: subscriptionInfoFormCore)  SubscriptionInfo? subscriptionInfo, @JsonKey(name: 'vehicle-type')  String vehicleType, @JsonKey(name: 'update-at')  DateTime updateAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ExternalProvider() when $default != null:
return $default(_that.name,_that.type,_that.path,_that.count,_that.subscriptionInfo,_that.vehicleType,_that.updateAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name,  String type,  String? path,  int count, @JsonKey(name: 'subscription-info', fromJson: subscriptionInfoFormCore)  SubscriptionInfo? subscriptionInfo, @JsonKey(name: 'vehicle-type')  String vehicleType, @JsonKey(name: 'update-at')  DateTime updateAt)  $default,) {final _that = this;
switch (_that) {
case _ExternalProvider():
return $default(_that.name,_that.type,_that.path,_that.count,_that.subscriptionInfo,_that.vehicleType,_that.updateAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name,  String type,  String? path,  int count, @JsonKey(name: 'subscription-info', fromJson: subscriptionInfoFormCore)  SubscriptionInfo? subscriptionInfo, @JsonKey(name: 'vehicle-type')  String vehicleType, @JsonKey(name: 'update-at')  DateTime updateAt)?  $default,) {final _that = this;
switch (_that) {
case _ExternalProvider() when $default != null:
return $default(_that.name,_that.type,_that.path,_that.count,_that.subscriptionInfo,_that.vehicleType,_that.updateAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ExternalProvider implements ExternalProvider {
  const _ExternalProvider({required this.name, required this.type, this.path, required this.count, @JsonKey(name: 'subscription-info', fromJson: subscriptionInfoFormCore) this.subscriptionInfo, @JsonKey(name: 'vehicle-type') required this.vehicleType, @JsonKey(name: 'update-at') required this.updateAt});
  factory _ExternalProvider.fromJson(Map<String, dynamic> json) => _$ExternalProviderFromJson(json);

@override final  String name;
@override final  String type;
@override final  String? path;
@override final  int count;
@override@JsonKey(name: 'subscription-info', fromJson: subscriptionInfoFormCore) final  SubscriptionInfo? subscriptionInfo;
@override@JsonKey(name: 'vehicle-type') final  String vehicleType;
@override@JsonKey(name: 'update-at') final  DateTime updateAt;

/// Create a copy of ExternalProvider
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ExternalProviderCopyWith<_ExternalProvider> get copyWith => __$ExternalProviderCopyWithImpl<_ExternalProvider>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ExternalProviderToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ExternalProvider&&(identical(other.name, name) || other.name == name)&&(identical(other.type, type) || other.type == type)&&(identical(other.path, path) || other.path == path)&&(identical(other.count, count) || other.count == count)&&(identical(other.subscriptionInfo, subscriptionInfo) || other.subscriptionInfo == subscriptionInfo)&&(identical(other.vehicleType, vehicleType) || other.vehicleType == vehicleType)&&(identical(other.updateAt, updateAt) || other.updateAt == updateAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,type,path,count,subscriptionInfo,vehicleType,updateAt);
}

@override
String toString() {
    return 'ExternalProvider(name: $name, type: $type, path: $path, count: $count, subscriptionInfo: $subscriptionInfo, vehicleType: $vehicleType, updateAt: $updateAt)';
}


}

/// @nodoc
abstract mixin class _$ExternalProviderCopyWith<$Res> implements $ExternalProviderCopyWith<$Res> {
  factory _$ExternalProviderCopyWith(_ExternalProvider value, $Res Function(_ExternalProvider) _then) = __$ExternalProviderCopyWithImpl;
@override @useResult
$Res call({
 String name, String type, String? path, int count,@JsonKey(name: 'subscription-info', fromJson: subscriptionInfoFormCore) SubscriptionInfo? subscriptionInfo,@JsonKey(name: 'vehicle-type') String vehicleType,@JsonKey(name: 'update-at') DateTime updateAt
});


@override $SubscriptionInfoCopyWith<$Res>? get subscriptionInfo;

}
/// @nodoc
class __$ExternalProviderCopyWithImpl<$Res>
    implements _$ExternalProviderCopyWith<$Res> {
  __$ExternalProviderCopyWithImpl(this._self, this._then);

  final _ExternalProvider _self;
  final $Res Function(_ExternalProvider) _then;

/// Create a copy of ExternalProvider
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? type = null,Object? path = freezed,Object? count = null,Object? subscriptionInfo = freezed,Object? vehicleType = null,Object? updateAt = null,}) {
  return _then(_ExternalProvider(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,path: freezed == path ? _self.path : path // ignore: cast_nullable_to_non_nullable
as String?,count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,subscriptionInfo: freezed == subscriptionInfo ? _self.subscriptionInfo : subscriptionInfo // ignore: cast_nullable_to_non_nullable
as SubscriptionInfo?,vehicleType: null == vehicleType ? _self.vehicleType : vehicleType // ignore: cast_nullable_to_non_nullable
as String,updateAt: null == updateAt ? _self.updateAt : updateAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

/// Create a copy of ExternalProvider
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$SubscriptionInfoCopyWith<$Res>? get subscriptionInfo {
    if (_self.subscriptionInfo == null) {
    return null;
  }

  return $SubscriptionInfoCopyWith<$Res>(_self.subscriptionInfo!, (value) {
    return _then(_self.copyWith(subscriptionInfo: value));
  });
}
}

// dart format on

// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'installment_ledger.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$InstallmentLedger {

@JsonKey(name: 'goal_id') String get goalId;@JsonKey(name: 'scheme_type') String get schemeType;@JsonKey(name: 'open_ended') bool get openEnded; InstallmentSummary get summary; List<LedgerInstallment> get installments; List<LedgerReceipt> get receipts;
/// Create a copy of InstallmentLedger
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InstallmentLedgerCopyWith<InstallmentLedger> get copyWith => _$InstallmentLedgerCopyWithImpl<InstallmentLedger>(this as InstallmentLedger, _$identity);

  /// Serializes this InstallmentLedger to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InstallmentLedger&&(identical(other.goalId, goalId) || other.goalId == goalId)&&(identical(other.schemeType, schemeType) || other.schemeType == schemeType)&&(identical(other.openEnded, openEnded) || other.openEnded == openEnded)&&(identical(other.summary, summary) || other.summary == summary)&&const DeepCollectionEquality().equals(other.installments, installments)&&const DeepCollectionEquality().equals(other.receipts, receipts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,goalId,schemeType,openEnded,summary,const DeepCollectionEquality().hash(installments),const DeepCollectionEquality().hash(receipts));

@override
String toString() {
  return 'InstallmentLedger(goalId: $goalId, schemeType: $schemeType, openEnded: $openEnded, summary: $summary, installments: $installments, receipts: $receipts)';
}


}

/// @nodoc
abstract mixin class $InstallmentLedgerCopyWith<$Res>  {
  factory $InstallmentLedgerCopyWith(InstallmentLedger value, $Res Function(InstallmentLedger) _then) = _$InstallmentLedgerCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'goal_id') String goalId,@JsonKey(name: 'scheme_type') String schemeType,@JsonKey(name: 'open_ended') bool openEnded, InstallmentSummary summary, List<LedgerInstallment> installments, List<LedgerReceipt> receipts
});


$InstallmentSummaryCopyWith<$Res> get summary;

}
/// @nodoc
class _$InstallmentLedgerCopyWithImpl<$Res>
    implements $InstallmentLedgerCopyWith<$Res> {
  _$InstallmentLedgerCopyWithImpl(this._self, this._then);

  final InstallmentLedger _self;
  final $Res Function(InstallmentLedger) _then;

/// Create a copy of InstallmentLedger
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? goalId = null,Object? schemeType = null,Object? openEnded = null,Object? summary = null,Object? installments = null,Object? receipts = null,}) {
  return _then(_self.copyWith(
goalId: null == goalId ? _self.goalId : goalId // ignore: cast_nullable_to_non_nullable
as String,schemeType: null == schemeType ? _self.schemeType : schemeType // ignore: cast_nullable_to_non_nullable
as String,openEnded: null == openEnded ? _self.openEnded : openEnded // ignore: cast_nullable_to_non_nullable
as bool,summary: null == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as InstallmentSummary,installments: null == installments ? _self.installments : installments // ignore: cast_nullable_to_non_nullable
as List<LedgerInstallment>,receipts: null == receipts ? _self.receipts : receipts // ignore: cast_nullable_to_non_nullable
as List<LedgerReceipt>,
  ));
}
/// Create a copy of InstallmentLedger
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InstallmentSummaryCopyWith<$Res> get summary {
  
  return $InstallmentSummaryCopyWith<$Res>(_self.summary, (value) {
    return _then(_self.copyWith(summary: value));
  });
}
}


/// Adds pattern-matching-related methods to [InstallmentLedger].
extension InstallmentLedgerPatterns on InstallmentLedger {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InstallmentLedger value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InstallmentLedger() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InstallmentLedger value)  $default,){
final _that = this;
switch (_that) {
case _InstallmentLedger():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InstallmentLedger value)?  $default,){
final _that = this;
switch (_that) {
case _InstallmentLedger() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'goal_id')  String goalId, @JsonKey(name: 'scheme_type')  String schemeType, @JsonKey(name: 'open_ended')  bool openEnded,  InstallmentSummary summary,  List<LedgerInstallment> installments,  List<LedgerReceipt> receipts)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InstallmentLedger() when $default != null:
return $default(_that.goalId,_that.schemeType,_that.openEnded,_that.summary,_that.installments,_that.receipts);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'goal_id')  String goalId, @JsonKey(name: 'scheme_type')  String schemeType, @JsonKey(name: 'open_ended')  bool openEnded,  InstallmentSummary summary,  List<LedgerInstallment> installments,  List<LedgerReceipt> receipts)  $default,) {final _that = this;
switch (_that) {
case _InstallmentLedger():
return $default(_that.goalId,_that.schemeType,_that.openEnded,_that.summary,_that.installments,_that.receipts);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'goal_id')  String goalId, @JsonKey(name: 'scheme_type')  String schemeType, @JsonKey(name: 'open_ended')  bool openEnded,  InstallmentSummary summary,  List<LedgerInstallment> installments,  List<LedgerReceipt> receipts)?  $default,) {final _that = this;
switch (_that) {
case _InstallmentLedger() when $default != null:
return $default(_that.goalId,_that.schemeType,_that.openEnded,_that.summary,_that.installments,_that.receipts);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _InstallmentLedger implements InstallmentLedger {
  const _InstallmentLedger({@JsonKey(name: 'goal_id') required this.goalId, @JsonKey(name: 'scheme_type') required this.schemeType, @JsonKey(name: 'open_ended') this.openEnded = false, required this.summary, final  List<LedgerInstallment> installments = const <LedgerInstallment>[], final  List<LedgerReceipt> receipts = const <LedgerReceipt>[]}): _installments = installments,_receipts = receipts;
  factory _InstallmentLedger.fromJson(Map<String, dynamic> json) => _$InstallmentLedgerFromJson(json);

@override@JsonKey(name: 'goal_id') final  String goalId;
@override@JsonKey(name: 'scheme_type') final  String schemeType;
@override@JsonKey(name: 'open_ended') final  bool openEnded;
@override final  InstallmentSummary summary;
 final  List<LedgerInstallment> _installments;
@override@JsonKey() List<LedgerInstallment> get installments {
  if (_installments is EqualUnmodifiableListView) return _installments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_installments);
}

 final  List<LedgerReceipt> _receipts;
@override@JsonKey() List<LedgerReceipt> get receipts {
  if (_receipts is EqualUnmodifiableListView) return _receipts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_receipts);
}


/// Create a copy of InstallmentLedger
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InstallmentLedgerCopyWith<_InstallmentLedger> get copyWith => __$InstallmentLedgerCopyWithImpl<_InstallmentLedger>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InstallmentLedgerToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InstallmentLedger&&(identical(other.goalId, goalId) || other.goalId == goalId)&&(identical(other.schemeType, schemeType) || other.schemeType == schemeType)&&(identical(other.openEnded, openEnded) || other.openEnded == openEnded)&&(identical(other.summary, summary) || other.summary == summary)&&const DeepCollectionEquality().equals(other._installments, _installments)&&const DeepCollectionEquality().equals(other._receipts, _receipts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,goalId,schemeType,openEnded,summary,const DeepCollectionEquality().hash(_installments),const DeepCollectionEquality().hash(_receipts));

@override
String toString() {
  return 'InstallmentLedger(goalId: $goalId, schemeType: $schemeType, openEnded: $openEnded, summary: $summary, installments: $installments, receipts: $receipts)';
}


}

/// @nodoc
abstract mixin class _$InstallmentLedgerCopyWith<$Res> implements $InstallmentLedgerCopyWith<$Res> {
  factory _$InstallmentLedgerCopyWith(_InstallmentLedger value, $Res Function(_InstallmentLedger) _then) = __$InstallmentLedgerCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'goal_id') String goalId,@JsonKey(name: 'scheme_type') String schemeType,@JsonKey(name: 'open_ended') bool openEnded, InstallmentSummary summary, List<LedgerInstallment> installments, List<LedgerReceipt> receipts
});


@override $InstallmentSummaryCopyWith<$Res> get summary;

}
/// @nodoc
class __$InstallmentLedgerCopyWithImpl<$Res>
    implements _$InstallmentLedgerCopyWith<$Res> {
  __$InstallmentLedgerCopyWithImpl(this._self, this._then);

  final _InstallmentLedger _self;
  final $Res Function(_InstallmentLedger) _then;

/// Create a copy of InstallmentLedger
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? goalId = null,Object? schemeType = null,Object? openEnded = null,Object? summary = null,Object? installments = null,Object? receipts = null,}) {
  return _then(_InstallmentLedger(
goalId: null == goalId ? _self.goalId : goalId // ignore: cast_nullable_to_non_nullable
as String,schemeType: null == schemeType ? _self.schemeType : schemeType // ignore: cast_nullable_to_non_nullable
as String,openEnded: null == openEnded ? _self.openEnded : openEnded // ignore: cast_nullable_to_non_nullable
as bool,summary: null == summary ? _self.summary : summary // ignore: cast_nullable_to_non_nullable
as InstallmentSummary,installments: null == installments ? _self._installments : installments // ignore: cast_nullable_to_non_nullable
as List<LedgerInstallment>,receipts: null == receipts ? _self._receipts : receipts // ignore: cast_nullable_to_non_nullable
as List<LedgerReceipt>,
  ));
}

/// Create a copy of InstallmentLedger
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InstallmentSummaryCopyWith<$Res> get summary {
  
  return $InstallmentSummaryCopyWith<$Res>(_self.summary, (value) {
    return _then(_self.copyWith(summary: value));
  });
}
}


/// @nodoc
mixin _$InstallmentSummary {

@JsonKey(name: 'total_installments') int? get totalInstallments;@JsonKey(name: 'paid_count') int get paidCount;@JsonKey(name: 'remaining_count') int? get remainingCount;@JsonKey(name: 'paid_amount_paise') int get paidAmountPaise;@JsonKey(name: 'grams_paid') String get gramsPaid;@JsonKey(name: 'next_due_date') String? get nextDueDate;@JsonKey(name: 'overdue_count') int get overdueCount;@JsonKey(name: 'has_payment_processing') bool get hasPaymentProcessing;@JsonKey(name: 'plan_status') String get planStatus;
/// Create a copy of InstallmentSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InstallmentSummaryCopyWith<InstallmentSummary> get copyWith => _$InstallmentSummaryCopyWithImpl<InstallmentSummary>(this as InstallmentSummary, _$identity);

  /// Serializes this InstallmentSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InstallmentSummary&&(identical(other.totalInstallments, totalInstallments) || other.totalInstallments == totalInstallments)&&(identical(other.paidCount, paidCount) || other.paidCount == paidCount)&&(identical(other.remainingCount, remainingCount) || other.remainingCount == remainingCount)&&(identical(other.paidAmountPaise, paidAmountPaise) || other.paidAmountPaise == paidAmountPaise)&&(identical(other.gramsPaid, gramsPaid) || other.gramsPaid == gramsPaid)&&(identical(other.nextDueDate, nextDueDate) || other.nextDueDate == nextDueDate)&&(identical(other.overdueCount, overdueCount) || other.overdueCount == overdueCount)&&(identical(other.hasPaymentProcessing, hasPaymentProcessing) || other.hasPaymentProcessing == hasPaymentProcessing)&&(identical(other.planStatus, planStatus) || other.planStatus == planStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,totalInstallments,paidCount,remainingCount,paidAmountPaise,gramsPaid,nextDueDate,overdueCount,hasPaymentProcessing,planStatus);

@override
String toString() {
  return 'InstallmentSummary(totalInstallments: $totalInstallments, paidCount: $paidCount, remainingCount: $remainingCount, paidAmountPaise: $paidAmountPaise, gramsPaid: $gramsPaid, nextDueDate: $nextDueDate, overdueCount: $overdueCount, hasPaymentProcessing: $hasPaymentProcessing, planStatus: $planStatus)';
}


}

/// @nodoc
abstract mixin class $InstallmentSummaryCopyWith<$Res>  {
  factory $InstallmentSummaryCopyWith(InstallmentSummary value, $Res Function(InstallmentSummary) _then) = _$InstallmentSummaryCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'total_installments') int? totalInstallments,@JsonKey(name: 'paid_count') int paidCount,@JsonKey(name: 'remaining_count') int? remainingCount,@JsonKey(name: 'paid_amount_paise') int paidAmountPaise,@JsonKey(name: 'grams_paid') String gramsPaid,@JsonKey(name: 'next_due_date') String? nextDueDate,@JsonKey(name: 'overdue_count') int overdueCount,@JsonKey(name: 'has_payment_processing') bool hasPaymentProcessing,@JsonKey(name: 'plan_status') String planStatus
});




}
/// @nodoc
class _$InstallmentSummaryCopyWithImpl<$Res>
    implements $InstallmentSummaryCopyWith<$Res> {
  _$InstallmentSummaryCopyWithImpl(this._self, this._then);

  final InstallmentSummary _self;
  final $Res Function(InstallmentSummary) _then;

/// Create a copy of InstallmentSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? totalInstallments = freezed,Object? paidCount = null,Object? remainingCount = freezed,Object? paidAmountPaise = null,Object? gramsPaid = null,Object? nextDueDate = freezed,Object? overdueCount = null,Object? hasPaymentProcessing = null,Object? planStatus = null,}) {
  return _then(_self.copyWith(
totalInstallments: freezed == totalInstallments ? _self.totalInstallments : totalInstallments // ignore: cast_nullable_to_non_nullable
as int?,paidCount: null == paidCount ? _self.paidCount : paidCount // ignore: cast_nullable_to_non_nullable
as int,remainingCount: freezed == remainingCount ? _self.remainingCount : remainingCount // ignore: cast_nullable_to_non_nullable
as int?,paidAmountPaise: null == paidAmountPaise ? _self.paidAmountPaise : paidAmountPaise // ignore: cast_nullable_to_non_nullable
as int,gramsPaid: null == gramsPaid ? _self.gramsPaid : gramsPaid // ignore: cast_nullable_to_non_nullable
as String,nextDueDate: freezed == nextDueDate ? _self.nextDueDate : nextDueDate // ignore: cast_nullable_to_non_nullable
as String?,overdueCount: null == overdueCount ? _self.overdueCount : overdueCount // ignore: cast_nullable_to_non_nullable
as int,hasPaymentProcessing: null == hasPaymentProcessing ? _self.hasPaymentProcessing : hasPaymentProcessing // ignore: cast_nullable_to_non_nullable
as bool,planStatus: null == planStatus ? _self.planStatus : planStatus // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [InstallmentSummary].
extension InstallmentSummaryPatterns on InstallmentSummary {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InstallmentSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InstallmentSummary() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InstallmentSummary value)  $default,){
final _that = this;
switch (_that) {
case _InstallmentSummary():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InstallmentSummary value)?  $default,){
final _that = this;
switch (_that) {
case _InstallmentSummary() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'total_installments')  int? totalInstallments, @JsonKey(name: 'paid_count')  int paidCount, @JsonKey(name: 'remaining_count')  int? remainingCount, @JsonKey(name: 'paid_amount_paise')  int paidAmountPaise, @JsonKey(name: 'grams_paid')  String gramsPaid, @JsonKey(name: 'next_due_date')  String? nextDueDate, @JsonKey(name: 'overdue_count')  int overdueCount, @JsonKey(name: 'has_payment_processing')  bool hasPaymentProcessing, @JsonKey(name: 'plan_status')  String planStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InstallmentSummary() when $default != null:
return $default(_that.totalInstallments,_that.paidCount,_that.remainingCount,_that.paidAmountPaise,_that.gramsPaid,_that.nextDueDate,_that.overdueCount,_that.hasPaymentProcessing,_that.planStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'total_installments')  int? totalInstallments, @JsonKey(name: 'paid_count')  int paidCount, @JsonKey(name: 'remaining_count')  int? remainingCount, @JsonKey(name: 'paid_amount_paise')  int paidAmountPaise, @JsonKey(name: 'grams_paid')  String gramsPaid, @JsonKey(name: 'next_due_date')  String? nextDueDate, @JsonKey(name: 'overdue_count')  int overdueCount, @JsonKey(name: 'has_payment_processing')  bool hasPaymentProcessing, @JsonKey(name: 'plan_status')  String planStatus)  $default,) {final _that = this;
switch (_that) {
case _InstallmentSummary():
return $default(_that.totalInstallments,_that.paidCount,_that.remainingCount,_that.paidAmountPaise,_that.gramsPaid,_that.nextDueDate,_that.overdueCount,_that.hasPaymentProcessing,_that.planStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'total_installments')  int? totalInstallments, @JsonKey(name: 'paid_count')  int paidCount, @JsonKey(name: 'remaining_count')  int? remainingCount, @JsonKey(name: 'paid_amount_paise')  int paidAmountPaise, @JsonKey(name: 'grams_paid')  String gramsPaid, @JsonKey(name: 'next_due_date')  String? nextDueDate, @JsonKey(name: 'overdue_count')  int overdueCount, @JsonKey(name: 'has_payment_processing')  bool hasPaymentProcessing, @JsonKey(name: 'plan_status')  String planStatus)?  $default,) {final _that = this;
switch (_that) {
case _InstallmentSummary() when $default != null:
return $default(_that.totalInstallments,_that.paidCount,_that.remainingCount,_that.paidAmountPaise,_that.gramsPaid,_that.nextDueDate,_that.overdueCount,_that.hasPaymentProcessing,_that.planStatus);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _InstallmentSummary implements InstallmentSummary {
  const _InstallmentSummary({@JsonKey(name: 'total_installments') this.totalInstallments, @JsonKey(name: 'paid_count') this.paidCount = 0, @JsonKey(name: 'remaining_count') this.remainingCount, @JsonKey(name: 'paid_amount_paise') this.paidAmountPaise = 0, @JsonKey(name: 'grams_paid') this.gramsPaid = '0.0000', @JsonKey(name: 'next_due_date') this.nextDueDate, @JsonKey(name: 'overdue_count') this.overdueCount = 0, @JsonKey(name: 'has_payment_processing') this.hasPaymentProcessing = false, @JsonKey(name: 'plan_status') this.planStatus = 'active'});
  factory _InstallmentSummary.fromJson(Map<String, dynamic> json) => _$InstallmentSummaryFromJson(json);

@override@JsonKey(name: 'total_installments') final  int? totalInstallments;
@override@JsonKey(name: 'paid_count') final  int paidCount;
@override@JsonKey(name: 'remaining_count') final  int? remainingCount;
@override@JsonKey(name: 'paid_amount_paise') final  int paidAmountPaise;
@override@JsonKey(name: 'grams_paid') final  String gramsPaid;
@override@JsonKey(name: 'next_due_date') final  String? nextDueDate;
@override@JsonKey(name: 'overdue_count') final  int overdueCount;
@override@JsonKey(name: 'has_payment_processing') final  bool hasPaymentProcessing;
@override@JsonKey(name: 'plan_status') final  String planStatus;

/// Create a copy of InstallmentSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InstallmentSummaryCopyWith<_InstallmentSummary> get copyWith => __$InstallmentSummaryCopyWithImpl<_InstallmentSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InstallmentSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InstallmentSummary&&(identical(other.totalInstallments, totalInstallments) || other.totalInstallments == totalInstallments)&&(identical(other.paidCount, paidCount) || other.paidCount == paidCount)&&(identical(other.remainingCount, remainingCount) || other.remainingCount == remainingCount)&&(identical(other.paidAmountPaise, paidAmountPaise) || other.paidAmountPaise == paidAmountPaise)&&(identical(other.gramsPaid, gramsPaid) || other.gramsPaid == gramsPaid)&&(identical(other.nextDueDate, nextDueDate) || other.nextDueDate == nextDueDate)&&(identical(other.overdueCount, overdueCount) || other.overdueCount == overdueCount)&&(identical(other.hasPaymentProcessing, hasPaymentProcessing) || other.hasPaymentProcessing == hasPaymentProcessing)&&(identical(other.planStatus, planStatus) || other.planStatus == planStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,totalInstallments,paidCount,remainingCount,paidAmountPaise,gramsPaid,nextDueDate,overdueCount,hasPaymentProcessing,planStatus);

@override
String toString() {
  return 'InstallmentSummary(totalInstallments: $totalInstallments, paidCount: $paidCount, remainingCount: $remainingCount, paidAmountPaise: $paidAmountPaise, gramsPaid: $gramsPaid, nextDueDate: $nextDueDate, overdueCount: $overdueCount, hasPaymentProcessing: $hasPaymentProcessing, planStatus: $planStatus)';
}


}

/// @nodoc
abstract mixin class _$InstallmentSummaryCopyWith<$Res> implements $InstallmentSummaryCopyWith<$Res> {
  factory _$InstallmentSummaryCopyWith(_InstallmentSummary value, $Res Function(_InstallmentSummary) _then) = __$InstallmentSummaryCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'total_installments') int? totalInstallments,@JsonKey(name: 'paid_count') int paidCount,@JsonKey(name: 'remaining_count') int? remainingCount,@JsonKey(name: 'paid_amount_paise') int paidAmountPaise,@JsonKey(name: 'grams_paid') String gramsPaid,@JsonKey(name: 'next_due_date') String? nextDueDate,@JsonKey(name: 'overdue_count') int overdueCount,@JsonKey(name: 'has_payment_processing') bool hasPaymentProcessing,@JsonKey(name: 'plan_status') String planStatus
});




}
/// @nodoc
class __$InstallmentSummaryCopyWithImpl<$Res>
    implements _$InstallmentSummaryCopyWith<$Res> {
  __$InstallmentSummaryCopyWithImpl(this._self, this._then);

  final _InstallmentSummary _self;
  final $Res Function(_InstallmentSummary) _then;

/// Create a copy of InstallmentSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? totalInstallments = freezed,Object? paidCount = null,Object? remainingCount = freezed,Object? paidAmountPaise = null,Object? gramsPaid = null,Object? nextDueDate = freezed,Object? overdueCount = null,Object? hasPaymentProcessing = null,Object? planStatus = null,}) {
  return _then(_InstallmentSummary(
totalInstallments: freezed == totalInstallments ? _self.totalInstallments : totalInstallments // ignore: cast_nullable_to_non_nullable
as int?,paidCount: null == paidCount ? _self.paidCount : paidCount // ignore: cast_nullable_to_non_nullable
as int,remainingCount: freezed == remainingCount ? _self.remainingCount : remainingCount // ignore: cast_nullable_to_non_nullable
as int?,paidAmountPaise: null == paidAmountPaise ? _self.paidAmountPaise : paidAmountPaise // ignore: cast_nullable_to_non_nullable
as int,gramsPaid: null == gramsPaid ? _self.gramsPaid : gramsPaid // ignore: cast_nullable_to_non_nullable
as String,nextDueDate: freezed == nextDueDate ? _self.nextDueDate : nextDueDate // ignore: cast_nullable_to_non_nullable
as String?,overdueCount: null == overdueCount ? _self.overdueCount : overdueCount // ignore: cast_nullable_to_non_nullable
as int,hasPaymentProcessing: null == hasPaymentProcessing ? _self.hasPaymentProcessing : hasPaymentProcessing // ignore: cast_nullable_to_non_nullable
as bool,planStatus: null == planStatus ? _self.planStatus : planStatus // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$LedgerInstallment {

 int get number;@JsonKey(name: 'due_date') String get dueDate; String get status;@JsonKey(name: 'amount_due_paise') int get amountDuePaise;@JsonKey(name: 'amount_paid_paise') int get amountPaidPaise;@JsonKey(name: 'days_overdue') int get daysOverdue; List<LedgerReceipt> get receipts;@JsonKey(name: 'last_failure') LedgerFailure? get lastFailure;
/// Create a copy of LedgerInstallment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LedgerInstallmentCopyWith<LedgerInstallment> get copyWith => _$LedgerInstallmentCopyWithImpl<LedgerInstallment>(this as LedgerInstallment, _$identity);

  /// Serializes this LedgerInstallment to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LedgerInstallment&&(identical(other.number, number) || other.number == number)&&(identical(other.dueDate, dueDate) || other.dueDate == dueDate)&&(identical(other.status, status) || other.status == status)&&(identical(other.amountDuePaise, amountDuePaise) || other.amountDuePaise == amountDuePaise)&&(identical(other.amountPaidPaise, amountPaidPaise) || other.amountPaidPaise == amountPaidPaise)&&(identical(other.daysOverdue, daysOverdue) || other.daysOverdue == daysOverdue)&&const DeepCollectionEquality().equals(other.receipts, receipts)&&(identical(other.lastFailure, lastFailure) || other.lastFailure == lastFailure));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,number,dueDate,status,amountDuePaise,amountPaidPaise,daysOverdue,const DeepCollectionEquality().hash(receipts),lastFailure);

@override
String toString() {
  return 'LedgerInstallment(number: $number, dueDate: $dueDate, status: $status, amountDuePaise: $amountDuePaise, amountPaidPaise: $amountPaidPaise, daysOverdue: $daysOverdue, receipts: $receipts, lastFailure: $lastFailure)';
}


}

/// @nodoc
abstract mixin class $LedgerInstallmentCopyWith<$Res>  {
  factory $LedgerInstallmentCopyWith(LedgerInstallment value, $Res Function(LedgerInstallment) _then) = _$LedgerInstallmentCopyWithImpl;
@useResult
$Res call({
 int number,@JsonKey(name: 'due_date') String dueDate, String status,@JsonKey(name: 'amount_due_paise') int amountDuePaise,@JsonKey(name: 'amount_paid_paise') int amountPaidPaise,@JsonKey(name: 'days_overdue') int daysOverdue, List<LedgerReceipt> receipts,@JsonKey(name: 'last_failure') LedgerFailure? lastFailure
});


$LedgerFailureCopyWith<$Res>? get lastFailure;

}
/// @nodoc
class _$LedgerInstallmentCopyWithImpl<$Res>
    implements $LedgerInstallmentCopyWith<$Res> {
  _$LedgerInstallmentCopyWithImpl(this._self, this._then);

  final LedgerInstallment _self;
  final $Res Function(LedgerInstallment) _then;

/// Create a copy of LedgerInstallment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? number = null,Object? dueDate = null,Object? status = null,Object? amountDuePaise = null,Object? amountPaidPaise = null,Object? daysOverdue = null,Object? receipts = null,Object? lastFailure = freezed,}) {
  return _then(_self.copyWith(
number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,dueDate: null == dueDate ? _self.dueDate : dueDate // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,amountDuePaise: null == amountDuePaise ? _self.amountDuePaise : amountDuePaise // ignore: cast_nullable_to_non_nullable
as int,amountPaidPaise: null == amountPaidPaise ? _self.amountPaidPaise : amountPaidPaise // ignore: cast_nullable_to_non_nullable
as int,daysOverdue: null == daysOverdue ? _self.daysOverdue : daysOverdue // ignore: cast_nullable_to_non_nullable
as int,receipts: null == receipts ? _self.receipts : receipts // ignore: cast_nullable_to_non_nullable
as List<LedgerReceipt>,lastFailure: freezed == lastFailure ? _self.lastFailure : lastFailure // ignore: cast_nullable_to_non_nullable
as LedgerFailure?,
  ));
}
/// Create a copy of LedgerInstallment
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LedgerFailureCopyWith<$Res>? get lastFailure {
    if (_self.lastFailure == null) {
    return null;
  }

  return $LedgerFailureCopyWith<$Res>(_self.lastFailure!, (value) {
    return _then(_self.copyWith(lastFailure: value));
  });
}
}


/// Adds pattern-matching-related methods to [LedgerInstallment].
extension LedgerInstallmentPatterns on LedgerInstallment {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LedgerInstallment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LedgerInstallment() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LedgerInstallment value)  $default,){
final _that = this;
switch (_that) {
case _LedgerInstallment():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LedgerInstallment value)?  $default,){
final _that = this;
switch (_that) {
case _LedgerInstallment() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int number, @JsonKey(name: 'due_date')  String dueDate,  String status, @JsonKey(name: 'amount_due_paise')  int amountDuePaise, @JsonKey(name: 'amount_paid_paise')  int amountPaidPaise, @JsonKey(name: 'days_overdue')  int daysOverdue,  List<LedgerReceipt> receipts, @JsonKey(name: 'last_failure')  LedgerFailure? lastFailure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LedgerInstallment() when $default != null:
return $default(_that.number,_that.dueDate,_that.status,_that.amountDuePaise,_that.amountPaidPaise,_that.daysOverdue,_that.receipts,_that.lastFailure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int number, @JsonKey(name: 'due_date')  String dueDate,  String status, @JsonKey(name: 'amount_due_paise')  int amountDuePaise, @JsonKey(name: 'amount_paid_paise')  int amountPaidPaise, @JsonKey(name: 'days_overdue')  int daysOverdue,  List<LedgerReceipt> receipts, @JsonKey(name: 'last_failure')  LedgerFailure? lastFailure)  $default,) {final _that = this;
switch (_that) {
case _LedgerInstallment():
return $default(_that.number,_that.dueDate,_that.status,_that.amountDuePaise,_that.amountPaidPaise,_that.daysOverdue,_that.receipts,_that.lastFailure);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int number, @JsonKey(name: 'due_date')  String dueDate,  String status, @JsonKey(name: 'amount_due_paise')  int amountDuePaise, @JsonKey(name: 'amount_paid_paise')  int amountPaidPaise, @JsonKey(name: 'days_overdue')  int daysOverdue,  List<LedgerReceipt> receipts, @JsonKey(name: 'last_failure')  LedgerFailure? lastFailure)?  $default,) {final _that = this;
switch (_that) {
case _LedgerInstallment() when $default != null:
return $default(_that.number,_that.dueDate,_that.status,_that.amountDuePaise,_that.amountPaidPaise,_that.daysOverdue,_that.receipts,_that.lastFailure);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LedgerInstallment implements LedgerInstallment {
  const _LedgerInstallment({required this.number, @JsonKey(name: 'due_date') required this.dueDate, required this.status, @JsonKey(name: 'amount_due_paise') required this.amountDuePaise, @JsonKey(name: 'amount_paid_paise') this.amountPaidPaise = 0, @JsonKey(name: 'days_overdue') this.daysOverdue = 0, final  List<LedgerReceipt> receipts = const <LedgerReceipt>[], @JsonKey(name: 'last_failure') this.lastFailure}): _receipts = receipts;
  factory _LedgerInstallment.fromJson(Map<String, dynamic> json) => _$LedgerInstallmentFromJson(json);

@override final  int number;
@override@JsonKey(name: 'due_date') final  String dueDate;
@override final  String status;
@override@JsonKey(name: 'amount_due_paise') final  int amountDuePaise;
@override@JsonKey(name: 'amount_paid_paise') final  int amountPaidPaise;
@override@JsonKey(name: 'days_overdue') final  int daysOverdue;
 final  List<LedgerReceipt> _receipts;
@override@JsonKey() List<LedgerReceipt> get receipts {
  if (_receipts is EqualUnmodifiableListView) return _receipts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_receipts);
}

@override@JsonKey(name: 'last_failure') final  LedgerFailure? lastFailure;

/// Create a copy of LedgerInstallment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LedgerInstallmentCopyWith<_LedgerInstallment> get copyWith => __$LedgerInstallmentCopyWithImpl<_LedgerInstallment>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LedgerInstallmentToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LedgerInstallment&&(identical(other.number, number) || other.number == number)&&(identical(other.dueDate, dueDate) || other.dueDate == dueDate)&&(identical(other.status, status) || other.status == status)&&(identical(other.amountDuePaise, amountDuePaise) || other.amountDuePaise == amountDuePaise)&&(identical(other.amountPaidPaise, amountPaidPaise) || other.amountPaidPaise == amountPaidPaise)&&(identical(other.daysOverdue, daysOverdue) || other.daysOverdue == daysOverdue)&&const DeepCollectionEquality().equals(other._receipts, _receipts)&&(identical(other.lastFailure, lastFailure) || other.lastFailure == lastFailure));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,number,dueDate,status,amountDuePaise,amountPaidPaise,daysOverdue,const DeepCollectionEquality().hash(_receipts),lastFailure);

@override
String toString() {
  return 'LedgerInstallment(number: $number, dueDate: $dueDate, status: $status, amountDuePaise: $amountDuePaise, amountPaidPaise: $amountPaidPaise, daysOverdue: $daysOverdue, receipts: $receipts, lastFailure: $lastFailure)';
}


}

/// @nodoc
abstract mixin class _$LedgerInstallmentCopyWith<$Res> implements $LedgerInstallmentCopyWith<$Res> {
  factory _$LedgerInstallmentCopyWith(_LedgerInstallment value, $Res Function(_LedgerInstallment) _then) = __$LedgerInstallmentCopyWithImpl;
@override @useResult
$Res call({
 int number,@JsonKey(name: 'due_date') String dueDate, String status,@JsonKey(name: 'amount_due_paise') int amountDuePaise,@JsonKey(name: 'amount_paid_paise') int amountPaidPaise,@JsonKey(name: 'days_overdue') int daysOverdue, List<LedgerReceipt> receipts,@JsonKey(name: 'last_failure') LedgerFailure? lastFailure
});


@override $LedgerFailureCopyWith<$Res>? get lastFailure;

}
/// @nodoc
class __$LedgerInstallmentCopyWithImpl<$Res>
    implements _$LedgerInstallmentCopyWith<$Res> {
  __$LedgerInstallmentCopyWithImpl(this._self, this._then);

  final _LedgerInstallment _self;
  final $Res Function(_LedgerInstallment) _then;

/// Create a copy of LedgerInstallment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? number = null,Object? dueDate = null,Object? status = null,Object? amountDuePaise = null,Object? amountPaidPaise = null,Object? daysOverdue = null,Object? receipts = null,Object? lastFailure = freezed,}) {
  return _then(_LedgerInstallment(
number: null == number ? _self.number : number // ignore: cast_nullable_to_non_nullable
as int,dueDate: null == dueDate ? _self.dueDate : dueDate // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as String,amountDuePaise: null == amountDuePaise ? _self.amountDuePaise : amountDuePaise // ignore: cast_nullable_to_non_nullable
as int,amountPaidPaise: null == amountPaidPaise ? _self.amountPaidPaise : amountPaidPaise // ignore: cast_nullable_to_non_nullable
as int,daysOverdue: null == daysOverdue ? _self.daysOverdue : daysOverdue // ignore: cast_nullable_to_non_nullable
as int,receipts: null == receipts ? _self._receipts : receipts // ignore: cast_nullable_to_non_nullable
as List<LedgerReceipt>,lastFailure: freezed == lastFailure ? _self.lastFailure : lastFailure // ignore: cast_nullable_to_non_nullable
as LedgerFailure?,
  ));
}

/// Create a copy of LedgerInstallment
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$LedgerFailureCopyWith<$Res>? get lastFailure {
    if (_self.lastFailure == null) {
    return null;
  }

  return $LedgerFailureCopyWith<$Res>(_self.lastFailure!, (value) {
    return _then(_self.copyWith(lastFailure: value));
  });
}
}


/// @nodoc
mixin _$LedgerReceipt {

@JsonKey(name: 'receipt_number') String get receiptNumber;@JsonKey(name: 'contribution_id') String get contributionId;@JsonKey(name: 'amount_paise') int get amountPaise;@JsonKey(name: 'grams_credited') String? get gramsCredited;@JsonKey(name: 'gold_rate_per_gram_paise') int get goldRatePerGramPaise;@JsonKey(name: 'paid_at') String get paidAt; String get channel;@JsonKey(name: 'transaction_id') String? get transactionId;@JsonKey(name: 'provider_payment_id') String? get providerPaymentId;@JsonKey(name: 'provider_order_id') String? get providerOrderId;
/// Create a copy of LedgerReceipt
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LedgerReceiptCopyWith<LedgerReceipt> get copyWith => _$LedgerReceiptCopyWithImpl<LedgerReceipt>(this as LedgerReceipt, _$identity);

  /// Serializes this LedgerReceipt to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LedgerReceipt&&(identical(other.receiptNumber, receiptNumber) || other.receiptNumber == receiptNumber)&&(identical(other.contributionId, contributionId) || other.contributionId == contributionId)&&(identical(other.amountPaise, amountPaise) || other.amountPaise == amountPaise)&&(identical(other.gramsCredited, gramsCredited) || other.gramsCredited == gramsCredited)&&(identical(other.goldRatePerGramPaise, goldRatePerGramPaise) || other.goldRatePerGramPaise == goldRatePerGramPaise)&&(identical(other.paidAt, paidAt) || other.paidAt == paidAt)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.transactionId, transactionId) || other.transactionId == transactionId)&&(identical(other.providerPaymentId, providerPaymentId) || other.providerPaymentId == providerPaymentId)&&(identical(other.providerOrderId, providerOrderId) || other.providerOrderId == providerOrderId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,receiptNumber,contributionId,amountPaise,gramsCredited,goldRatePerGramPaise,paidAt,channel,transactionId,providerPaymentId,providerOrderId);

@override
String toString() {
  return 'LedgerReceipt(receiptNumber: $receiptNumber, contributionId: $contributionId, amountPaise: $amountPaise, gramsCredited: $gramsCredited, goldRatePerGramPaise: $goldRatePerGramPaise, paidAt: $paidAt, channel: $channel, transactionId: $transactionId, providerPaymentId: $providerPaymentId, providerOrderId: $providerOrderId)';
}


}

/// @nodoc
abstract mixin class $LedgerReceiptCopyWith<$Res>  {
  factory $LedgerReceiptCopyWith(LedgerReceipt value, $Res Function(LedgerReceipt) _then) = _$LedgerReceiptCopyWithImpl;
@useResult
$Res call({
@JsonKey(name: 'receipt_number') String receiptNumber,@JsonKey(name: 'contribution_id') String contributionId,@JsonKey(name: 'amount_paise') int amountPaise,@JsonKey(name: 'grams_credited') String? gramsCredited,@JsonKey(name: 'gold_rate_per_gram_paise') int goldRatePerGramPaise,@JsonKey(name: 'paid_at') String paidAt, String channel,@JsonKey(name: 'transaction_id') String? transactionId,@JsonKey(name: 'provider_payment_id') String? providerPaymentId,@JsonKey(name: 'provider_order_id') String? providerOrderId
});




}
/// @nodoc
class _$LedgerReceiptCopyWithImpl<$Res>
    implements $LedgerReceiptCopyWith<$Res> {
  _$LedgerReceiptCopyWithImpl(this._self, this._then);

  final LedgerReceipt _self;
  final $Res Function(LedgerReceipt) _then;

/// Create a copy of LedgerReceipt
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? receiptNumber = null,Object? contributionId = null,Object? amountPaise = null,Object? gramsCredited = freezed,Object? goldRatePerGramPaise = null,Object? paidAt = null,Object? channel = null,Object? transactionId = freezed,Object? providerPaymentId = freezed,Object? providerOrderId = freezed,}) {
  return _then(_self.copyWith(
receiptNumber: null == receiptNumber ? _self.receiptNumber : receiptNumber // ignore: cast_nullable_to_non_nullable
as String,contributionId: null == contributionId ? _self.contributionId : contributionId // ignore: cast_nullable_to_non_nullable
as String,amountPaise: null == amountPaise ? _self.amountPaise : amountPaise // ignore: cast_nullable_to_non_nullable
as int,gramsCredited: freezed == gramsCredited ? _self.gramsCredited : gramsCredited // ignore: cast_nullable_to_non_nullable
as String?,goldRatePerGramPaise: null == goldRatePerGramPaise ? _self.goldRatePerGramPaise : goldRatePerGramPaise // ignore: cast_nullable_to_non_nullable
as int,paidAt: null == paidAt ? _self.paidAt : paidAt // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,transactionId: freezed == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as String?,providerPaymentId: freezed == providerPaymentId ? _self.providerPaymentId : providerPaymentId // ignore: cast_nullable_to_non_nullable
as String?,providerOrderId: freezed == providerOrderId ? _self.providerOrderId : providerOrderId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [LedgerReceipt].
extension LedgerReceiptPatterns on LedgerReceipt {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LedgerReceipt value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LedgerReceipt() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LedgerReceipt value)  $default,){
final _that = this;
switch (_that) {
case _LedgerReceipt():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LedgerReceipt value)?  $default,){
final _that = this;
switch (_that) {
case _LedgerReceipt() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(name: 'receipt_number')  String receiptNumber, @JsonKey(name: 'contribution_id')  String contributionId, @JsonKey(name: 'amount_paise')  int amountPaise, @JsonKey(name: 'grams_credited')  String? gramsCredited, @JsonKey(name: 'gold_rate_per_gram_paise')  int goldRatePerGramPaise, @JsonKey(name: 'paid_at')  String paidAt,  String channel, @JsonKey(name: 'transaction_id')  String? transactionId, @JsonKey(name: 'provider_payment_id')  String? providerPaymentId, @JsonKey(name: 'provider_order_id')  String? providerOrderId)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LedgerReceipt() when $default != null:
return $default(_that.receiptNumber,_that.contributionId,_that.amountPaise,_that.gramsCredited,_that.goldRatePerGramPaise,_that.paidAt,_that.channel,_that.transactionId,_that.providerPaymentId,_that.providerOrderId);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(name: 'receipt_number')  String receiptNumber, @JsonKey(name: 'contribution_id')  String contributionId, @JsonKey(name: 'amount_paise')  int amountPaise, @JsonKey(name: 'grams_credited')  String? gramsCredited, @JsonKey(name: 'gold_rate_per_gram_paise')  int goldRatePerGramPaise, @JsonKey(name: 'paid_at')  String paidAt,  String channel, @JsonKey(name: 'transaction_id')  String? transactionId, @JsonKey(name: 'provider_payment_id')  String? providerPaymentId, @JsonKey(name: 'provider_order_id')  String? providerOrderId)  $default,) {final _that = this;
switch (_that) {
case _LedgerReceipt():
return $default(_that.receiptNumber,_that.contributionId,_that.amountPaise,_that.gramsCredited,_that.goldRatePerGramPaise,_that.paidAt,_that.channel,_that.transactionId,_that.providerPaymentId,_that.providerOrderId);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(name: 'receipt_number')  String receiptNumber, @JsonKey(name: 'contribution_id')  String contributionId, @JsonKey(name: 'amount_paise')  int amountPaise, @JsonKey(name: 'grams_credited')  String? gramsCredited, @JsonKey(name: 'gold_rate_per_gram_paise')  int goldRatePerGramPaise, @JsonKey(name: 'paid_at')  String paidAt,  String channel, @JsonKey(name: 'transaction_id')  String? transactionId, @JsonKey(name: 'provider_payment_id')  String? providerPaymentId, @JsonKey(name: 'provider_order_id')  String? providerOrderId)?  $default,) {final _that = this;
switch (_that) {
case _LedgerReceipt() when $default != null:
return $default(_that.receiptNumber,_that.contributionId,_that.amountPaise,_that.gramsCredited,_that.goldRatePerGramPaise,_that.paidAt,_that.channel,_that.transactionId,_that.providerPaymentId,_that.providerOrderId);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LedgerReceipt implements LedgerReceipt {
  const _LedgerReceipt({@JsonKey(name: 'receipt_number') required this.receiptNumber, @JsonKey(name: 'contribution_id') required this.contributionId, @JsonKey(name: 'amount_paise') required this.amountPaise, @JsonKey(name: 'grams_credited') this.gramsCredited, @JsonKey(name: 'gold_rate_per_gram_paise') required this.goldRatePerGramPaise, @JsonKey(name: 'paid_at') required this.paidAt, this.channel = 'app', @JsonKey(name: 'transaction_id') this.transactionId, @JsonKey(name: 'provider_payment_id') this.providerPaymentId, @JsonKey(name: 'provider_order_id') this.providerOrderId});
  factory _LedgerReceipt.fromJson(Map<String, dynamic> json) => _$LedgerReceiptFromJson(json);

@override@JsonKey(name: 'receipt_number') final  String receiptNumber;
@override@JsonKey(name: 'contribution_id') final  String contributionId;
@override@JsonKey(name: 'amount_paise') final  int amountPaise;
@override@JsonKey(name: 'grams_credited') final  String? gramsCredited;
@override@JsonKey(name: 'gold_rate_per_gram_paise') final  int goldRatePerGramPaise;
@override@JsonKey(name: 'paid_at') final  String paidAt;
@override@JsonKey() final  String channel;
@override@JsonKey(name: 'transaction_id') final  String? transactionId;
@override@JsonKey(name: 'provider_payment_id') final  String? providerPaymentId;
@override@JsonKey(name: 'provider_order_id') final  String? providerOrderId;

/// Create a copy of LedgerReceipt
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LedgerReceiptCopyWith<_LedgerReceipt> get copyWith => __$LedgerReceiptCopyWithImpl<_LedgerReceipt>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LedgerReceiptToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LedgerReceipt&&(identical(other.receiptNumber, receiptNumber) || other.receiptNumber == receiptNumber)&&(identical(other.contributionId, contributionId) || other.contributionId == contributionId)&&(identical(other.amountPaise, amountPaise) || other.amountPaise == amountPaise)&&(identical(other.gramsCredited, gramsCredited) || other.gramsCredited == gramsCredited)&&(identical(other.goldRatePerGramPaise, goldRatePerGramPaise) || other.goldRatePerGramPaise == goldRatePerGramPaise)&&(identical(other.paidAt, paidAt) || other.paidAt == paidAt)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.transactionId, transactionId) || other.transactionId == transactionId)&&(identical(other.providerPaymentId, providerPaymentId) || other.providerPaymentId == providerPaymentId)&&(identical(other.providerOrderId, providerOrderId) || other.providerOrderId == providerOrderId));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,receiptNumber,contributionId,amountPaise,gramsCredited,goldRatePerGramPaise,paidAt,channel,transactionId,providerPaymentId,providerOrderId);

@override
String toString() {
  return 'LedgerReceipt(receiptNumber: $receiptNumber, contributionId: $contributionId, amountPaise: $amountPaise, gramsCredited: $gramsCredited, goldRatePerGramPaise: $goldRatePerGramPaise, paidAt: $paidAt, channel: $channel, transactionId: $transactionId, providerPaymentId: $providerPaymentId, providerOrderId: $providerOrderId)';
}


}

/// @nodoc
abstract mixin class _$LedgerReceiptCopyWith<$Res> implements $LedgerReceiptCopyWith<$Res> {
  factory _$LedgerReceiptCopyWith(_LedgerReceipt value, $Res Function(_LedgerReceipt) _then) = __$LedgerReceiptCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(name: 'receipt_number') String receiptNumber,@JsonKey(name: 'contribution_id') String contributionId,@JsonKey(name: 'amount_paise') int amountPaise,@JsonKey(name: 'grams_credited') String? gramsCredited,@JsonKey(name: 'gold_rate_per_gram_paise') int goldRatePerGramPaise,@JsonKey(name: 'paid_at') String paidAt, String channel,@JsonKey(name: 'transaction_id') String? transactionId,@JsonKey(name: 'provider_payment_id') String? providerPaymentId,@JsonKey(name: 'provider_order_id') String? providerOrderId
});




}
/// @nodoc
class __$LedgerReceiptCopyWithImpl<$Res>
    implements _$LedgerReceiptCopyWith<$Res> {
  __$LedgerReceiptCopyWithImpl(this._self, this._then);

  final _LedgerReceipt _self;
  final $Res Function(_LedgerReceipt) _then;

/// Create a copy of LedgerReceipt
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? receiptNumber = null,Object? contributionId = null,Object? amountPaise = null,Object? gramsCredited = freezed,Object? goldRatePerGramPaise = null,Object? paidAt = null,Object? channel = null,Object? transactionId = freezed,Object? providerPaymentId = freezed,Object? providerOrderId = freezed,}) {
  return _then(_LedgerReceipt(
receiptNumber: null == receiptNumber ? _self.receiptNumber : receiptNumber // ignore: cast_nullable_to_non_nullable
as String,contributionId: null == contributionId ? _self.contributionId : contributionId // ignore: cast_nullable_to_non_nullable
as String,amountPaise: null == amountPaise ? _self.amountPaise : amountPaise // ignore: cast_nullable_to_non_nullable
as int,gramsCredited: freezed == gramsCredited ? _self.gramsCredited : gramsCredited // ignore: cast_nullable_to_non_nullable
as String?,goldRatePerGramPaise: null == goldRatePerGramPaise ? _self.goldRatePerGramPaise : goldRatePerGramPaise // ignore: cast_nullable_to_non_nullable
as int,paidAt: null == paidAt ? _self.paidAt : paidAt // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as String,transactionId: freezed == transactionId ? _self.transactionId : transactionId // ignore: cast_nullable_to_non_nullable
as String?,providerPaymentId: freezed == providerPaymentId ? _self.providerPaymentId : providerPaymentId // ignore: cast_nullable_to_non_nullable
as String?,providerOrderId: freezed == providerOrderId ? _self.providerOrderId : providerOrderId // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$LedgerFailure {

 String get at; String? get reason;
/// Create a copy of LedgerFailure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LedgerFailureCopyWith<LedgerFailure> get copyWith => _$LedgerFailureCopyWithImpl<LedgerFailure>(this as LedgerFailure, _$identity);

  /// Serializes this LedgerFailure to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LedgerFailure&&(identical(other.at, at) || other.at == at)&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,at,reason);

@override
String toString() {
  return 'LedgerFailure(at: $at, reason: $reason)';
}


}

/// @nodoc
abstract mixin class $LedgerFailureCopyWith<$Res>  {
  factory $LedgerFailureCopyWith(LedgerFailure value, $Res Function(LedgerFailure) _then) = _$LedgerFailureCopyWithImpl;
@useResult
$Res call({
 String at, String? reason
});




}
/// @nodoc
class _$LedgerFailureCopyWithImpl<$Res>
    implements $LedgerFailureCopyWith<$Res> {
  _$LedgerFailureCopyWithImpl(this._self, this._then);

  final LedgerFailure _self;
  final $Res Function(LedgerFailure) _then;

/// Create a copy of LedgerFailure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? at = null,Object? reason = freezed,}) {
  return _then(_self.copyWith(
at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as String,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [LedgerFailure].
extension LedgerFailurePatterns on LedgerFailure {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LedgerFailure value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LedgerFailure() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LedgerFailure value)  $default,){
final _that = this;
switch (_that) {
case _LedgerFailure():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LedgerFailure value)?  $default,){
final _that = this;
switch (_that) {
case _LedgerFailure() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String at,  String? reason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LedgerFailure() when $default != null:
return $default(_that.at,_that.reason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String at,  String? reason)  $default,) {final _that = this;
switch (_that) {
case _LedgerFailure():
return $default(_that.at,_that.reason);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String at,  String? reason)?  $default,) {final _that = this;
switch (_that) {
case _LedgerFailure() when $default != null:
return $default(_that.at,_that.reason);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LedgerFailure implements LedgerFailure {
  const _LedgerFailure({required this.at, this.reason});
  factory _LedgerFailure.fromJson(Map<String, dynamic> json) => _$LedgerFailureFromJson(json);

@override final  String at;
@override final  String? reason;

/// Create a copy of LedgerFailure
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LedgerFailureCopyWith<_LedgerFailure> get copyWith => __$LedgerFailureCopyWithImpl<_LedgerFailure>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LedgerFailureToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LedgerFailure&&(identical(other.at, at) || other.at == at)&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,at,reason);

@override
String toString() {
  return 'LedgerFailure(at: $at, reason: $reason)';
}


}

/// @nodoc
abstract mixin class _$LedgerFailureCopyWith<$Res> implements $LedgerFailureCopyWith<$Res> {
  factory _$LedgerFailureCopyWith(_LedgerFailure value, $Res Function(_LedgerFailure) _then) = __$LedgerFailureCopyWithImpl;
@override @useResult
$Res call({
 String at, String? reason
});




}
/// @nodoc
class __$LedgerFailureCopyWithImpl<$Res>
    implements _$LedgerFailureCopyWith<$Res> {
  __$LedgerFailureCopyWithImpl(this._self, this._then);

  final _LedgerFailure _self;
  final $Res Function(_LedgerFailure) _then;

/// Create a copy of LedgerFailure
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? at = null,Object? reason = freezed,}) {
  return _then(_LedgerFailure(
at: null == at ? _self.at : at // ignore: cast_nullable_to_non_nullable
as String,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on

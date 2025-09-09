import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';


class RxContext {
  static const _key = #rx_ref;


  static Ref? get currentRef => Zone.current[_key] as Ref?;


  static T withRef<T>(Ref ref, T Function() builder) {
    return runZoned(builder, zoneValues: {_key: ref});
  }
}
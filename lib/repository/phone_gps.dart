import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// The one place that follows the phone's GPS.
///
/// The location package keeps a single stream and silently ignores the
/// settings of whoever asks second. So the map (which asks first) would leave
/// the stop alarm without its notification, and Android would stop it once the
/// screen is off. Here the stream is opened again whenever someone needs it to
/// go on in the background, and once more when nobody does.
class PhoneGps {
  PhoneGps({Stream<Position> Function(LocationSettings)? open})
      : _open = open ??
            ((s) => Geolocator.getPositionStream(locationSettings: s));
  static final instance = PhoneGps();
  static const _plain = LocationSettings(distanceFilter: 10);

  final Stream<Position> Function(LocationSettings) _open;
  final _listeners = <MultiStreamController<Position>, LocationSettings?>{};
  LocationSettings? _current;
  StreamSubscription<Position>? _sub;
  Future<void> _work = Future.value(); // changes happen one after another

  /// Follows the phone. [background] are the settings, with a notification,
  /// of someone who must go on with the screen off.
  Stream<Position> watch({LocationSettings? background}) =>
      Stream.multi((out) {
        _listeners[out] = background;
        _update();
        out.onCancel = () {
          _listeners.remove(out);
          return _update();
        };
      });

  Future<void> _update() => _work = _work.then((_) async {
        final wanted = _listeners.isEmpty
            ? null
            : _listeners.values.nonNulls.firstOrNull ?? _plain;
        if (identical(wanted, _current)) return;
        _current = wanted;
        await _sub?.cancel(); // first, or the old settings stay
        _sub = wanted == null
            ? null
            : _open(wanted).listen((p) {
                for (final l in _listeners.keys.toList()) {
                  l.add(p);
                }
              }, onError: (Object e) {
                for (final l in _listeners.keys.toList()) {
                  l.addError(e);
                }
              });
      });
}

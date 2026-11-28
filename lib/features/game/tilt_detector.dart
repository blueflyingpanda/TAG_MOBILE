import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Right swipe guesses; left swipe skips.
enum _SwipePlane { zy, xy }

const _swipePlane = _SwipePlane.zy;

class TiltDetector {
  TiltDetector({
    required this.onTilt,
    this.threshold = 3.2,
    this.neutral = 1.2,
    this.cooldown = const Duration(milliseconds: 950),
    this.settle = const Duration(milliseconds: 500),
    this.tiltHold = const Duration(milliseconds: 120),
    this.rightIsGuessed = true,
  });

  final void Function(bool guessed) onTilt;
  final double threshold;
  final double neutral;
  final Duration cooldown;
  final Duration settle;
  final Duration tiltHold;
  final bool rightIsGuessed;

  final debug = ValueNotifier<String>('датчик: нет данных');

  StreamSubscription<GyroscopeEvent>? _sub;
  bool _armed = false;
  DateTime? _lastTiltAt;
  DateTime? _neutralSince;
  DateTime? _tiltSince;
  bool? _candidateGuessed;

  void start() {
    stop();
    _armed = false;
    _lastTiltAt = null;
    _neutralSince = null;
    _resetTiltCandidate();
    _sub = gyroscopeEventStream(samplingPeriod: SensorInterval.gameInterval)
        .listen((e) {
          final roll = switch (_swipePlane) {
            _SwipePlane.zy => -e.z + (-e.y * 0.5),
            _SwipePlane.xy => -e.x + (e.y * 0.5),
          };
          final now = DateTime.now();

          if (!_armed) {
            final last = _lastTiltAt;
            final coolingDown = last != null && now.difference(last) < cooldown;

            if (coolingDown || roll.abs() >= neutral) {
              _neutralSince = null;
              _resetTiltCandidate();
            } else {
              _neutralSince ??= now;
              if (now.difference(_neutralSince!) >= settle) _armed = true;
            }

            debug.value =
                'swipe=${roll.toStringAsFixed(1)}  '
                '${_armed
                    ? "ГОТОВ"
                    : coolingDown
                    ? "пауза после жеста"
                    : "жду стабилизацию"}';
            return;
          }

          debug.value = 'swipe=${roll.toStringAsFixed(1)}  ГОТОВ';
          final guessed = roll >= threshold
              ? rightIsGuessed
              : roll <= -threshold
              ? !rightIsGuessed
              : null;
          if (guessed == null) {
            _resetTiltCandidate();
            return;
          }

          if (_candidateGuessed != guessed) {
            _candidateGuessed = guessed;
            _tiltSince = now;
          } else if (now.difference(_tiltSince!) >= tiltHold) {
            _fire(roll, guessed);
          }
        }, onError: (Object err) => debug.value = 'ошибка датчика: $err');
  }

  void _fire(double roll, bool guessed) {
    _armed = false;
    _neutralSince = null;
    _resetTiltCandidate();
    _lastTiltAt = DateTime.now();
    debug.value = 'swipe=${roll.toStringAsFixed(1)}  пауза после жеста';
    onTilt(guessed);
  }

  void _resetTiltCandidate() {
    _tiltSince = null;
    _candidateGuessed = null;
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }
}

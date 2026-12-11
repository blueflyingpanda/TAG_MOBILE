import 'dart:async';

import 'package:sensors_plus/sensors_plus.dart';

// Confirm the tilt direction shortly after it crosses the threshold.
const _tiltConfirmationWindow = Duration(milliseconds: 80);

/// Converts confirmed phone tilts into card actions.
///
/// Right tilts guess and left tilts skip by default. After each action, the
/// detector waits for cooldown and a stable neutral reading before rearming.
class TiltDetector {
  TiltDetector({
    required this.onTilt,
    this.threshold = 2.6,
    this.neutral = 0.8,
    this.cooldown = const Duration(milliseconds: 1000),
    this.settle = const Duration(milliseconds: 200),
    this.rightIsGuessed = true,
  });

  final void Function(bool guessed) onTilt;
  final double threshold;
  final double neutral;
  final Duration cooldown;
  final Duration settle;
  final bool rightIsGuessed;

  StreamSubscription<GyroscopeEvent>? _sub;
  bool _armed = false;
  DateTime? _lastTiltAt;
  DateTime? _neutralSince;
  DateTime? _candidateSince;
  bool? _candidateGuessed;

  void start() {
    stop();
    _armed = false;
    _lastTiltAt = null;
    _neutralSince = null;
    _resetTiltCandidate();
    _sub = gyroscopeEventStream(samplingPeriod: SensorInterval.gameInterval)
        .listen((e) {
          // Combine the z and y gyro rates into a single tilt signal.
          final roll = e.z + (e.y * 0.5);
          final now = DateTime.now();

          if (!_armed) {
            // Rearm only after cooldown and a stable return to neutral.
            final last = _lastTiltAt;
            final coolingDown = last != null && now.difference(last) < cooldown;

            if (coolingDown || roll.abs() >= neutral) {
              _neutralSince = null;
              _resetTiltCandidate();
            } else {
              _neutralSince ??= now;
              if (now.difference(_neutralSince!) >= settle) _armed = true;
            }

            return;
          }

          final guessedForDirection = roll >= 0
              ? !rightIsGuessed
              : rightIsGuessed;
          final guessed = roll.abs() >= threshold ? guessedForDirection : null;

          final candidate = _candidateGuessed;
          if (candidate != null) {
            final candidateAt = _candidateSince;
            final withinWindow =
                candidateAt != null &&
                now.difference(candidateAt) <= _tiltConfirmationWindow;
            final sameDirection = guessedForDirection == candidate;
            if (withinWindow && sameDirection && roll.abs() >= neutral) {
              _fire(roll, candidate);
              return;
            }

            _resetTiltCandidate();
          }

          if (guessed == null) {
            return;
          }

          _candidateGuessed = guessed;
          _candidateSince = now;
        });
  }

  void _fire(double roll, bool guessed) {
    _armed = false;
    _neutralSince = null;
    _resetTiltCandidate();
    _lastTiltAt = DateTime.now();
    onTilt(guessed);
  }

  void _resetTiltCandidate() {
    _candidateSince = null;
    _candidateGuessed = null;
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }
}

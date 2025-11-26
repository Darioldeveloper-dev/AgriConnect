import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/scheduler.dart';

/// Simple performance monitoring utility
/// Tracks app start time, frame rates, and basic performance metrics
/// No external dependencies - completely free
class PerformanceMonitor {
  static final PerformanceMonitor _instance = PerformanceMonitor._internal();
  factory PerformanceMonitor() => _instance;
  PerformanceMonitor._internal();

  DateTime? _appStartTime;
  DateTime? _firstFrameTime;
  final List<Duration> _frameTimes = [];
  int _droppedFrames = 0;
  
  // Performance thresholds
  static const Duration _slowFrameThreshold = Duration(milliseconds: 16); // 60 FPS
  static const int _maxFrameSamples = 100;

  /// Initialize performance monitoring
  void init() {
    _appStartTime = DateTime.now();
    
    // Track first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _firstFrameTime = DateTime.now();
      if (kDebugMode) {
        print('⚡ First frame rendered in ${timeToFirstFrame?.inMilliseconds}ms');
      }
    });

    // Monitor frame rate
    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
  }

  void _onFrameTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      final frameDuration = timing.totalSpan;
      
      // Keep a rolling window of frame times
      _frameTimes.add(frameDuration);
      if (_frameTimes.length > _maxFrameSamples) {
        _frameTimes.removeAt(0);
      }

      // Track dropped frames (slower than 60 FPS)
      if (frameDuration > _slowFrameThreshold) {
        _droppedFrames++;
      }
    }
  }

  /// Time from app start to first frame
  Duration? get timeToFirstFrame {
    if (_appStartTime == null || _firstFrameTime == null) return null;
    return _firstFrameTime!.difference(_appStartTime!);
  }

  /// Average frame time from recent samples
  Duration? get averageFrameTime {
    if (_frameTimes.isEmpty) return null;
    final totalMs = _frameTimes.fold<int>(
      0,
      (sum, duration) => sum + duration.inMicroseconds,
    );
    return Duration(microseconds: totalMs ~/ _frameTimes.length);
  }

  /// Approximate current FPS
  double? get currentFPS {
    final avgTime = averageFrameTime;
    if (avgTime == null || avgTime.inMicroseconds == 0) return null;
    return 1000000 / avgTime.inMicroseconds;
  }

  /// Total dropped frames count
  int get droppedFramesCount => _droppedFrames;

  /// Percentage of frames dropped
  double? get droppedFramesPercentage {
    if (_frameTimes.isEmpty) return null;
    return (_droppedFrames / (_frameTimes.length + _droppedFrames)) * 100;
  }

  /// Get performance summary
  Map<String, dynamic> getSummary() {
    return {
      'appStartTime': _appStartTime?.toIso8601String(),
      'timeToFirstFrame': timeToFirstFrame?.inMilliseconds,
      'averageFrameTime': averageFrameTime?.inMilliseconds,
      'currentFPS': currentFPS?.toStringAsFixed(1),
      'droppedFrames': _droppedFrames,
      'droppedFramesPercentage': droppedFramesPercentage?.toStringAsFixed(2),
      'totalFramesSampled': _frameTimes.length,
    };
  }

  /// Log performance metrics (debug mode only)
  void logMetrics() {
    if (!kDebugMode) return;
    
    print('\n📊 Performance Metrics:');
    print('  ⚡ Time to first frame: ${timeToFirstFrame?.inMilliseconds ?? '?'}ms');
    print('  🎯 Average frame time: ${averageFrameTime?.inMilliseconds ?? '?'}ms');
    print('  📈 Current FPS: ${currentFPS?.toStringAsFixed(1) ?? '?'}');
    print('  ⚠️  Dropped frames: $_droppedFrames (${droppedFramesPercentage?.toStringAsFixed(1) ?? '?'}%)');
    print('  📦 Samples: ${_frameTimes.length}\n');
  }

  /// Reset metrics
  void reset() {
    _frameTimes.clear();
    _droppedFrames = 0;
  }

  /// Dispose and cleanup
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onFrameTimings);
    _frameTimes.clear();
  }
}

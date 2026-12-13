import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:url_launcher/url_launcher.dart';

const developerName = 'Sobhan Bahrami';
const developerUrl = 'https://github.com/sobhanbahramidev';
const developerAvatar =
    'https://avatars.githubusercontent.com/u/99275154?v=4&s=200';

void main() => runApp(const TunerApp());

class TunerApp extends StatelessWidget {
  const TunerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MiniTuner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const TunerPage(),
    );
  }
}

class GuitarString {
  final String name;
  final double freq;
  const GuitarString(this.name, this.freq);
}

const strings = [
  GuitarString('E2', 82.41),
  GuitarString('A2', 110.00),
  GuitarString('D3', 146.83),
  GuitarString('G3', 196.00),
  GuitarString('B3', 246.94),
  GuitarString('E4', 329.63),
];

class TunerPage extends StatefulWidget {
  const TunerPage({super.key});

  @override
  State<TunerPage> createState() => _TunerPageState();
}

class _TunerPageState extends State<TunerPage> {
  static const sampleRate = 44100;
  static const frameSize = 4096;
  static const hopSize = 2048;

  final _recorder = AudioRecorder();
  StreamSubscription<Uint8List>? _sub;
  final List<double> _buffer = [];
  int? _carryByte;

  bool _listening = false;
  String? _error;
  double? _frequency;
  double _cents = 0;
  int? _stringIndex;
  DateTime _lastDetection = DateTime.fromMillisecondsSinceEpoch(0);

  static const historySize = 7;
  static const minAgreeing = 4;
  final List<double> _history = [];
  double _prevRms = 0;
  int _skipFrames = 0;
  bool _inTune = false;

  static const framesToConfirm = 8;
  final Set<int> _tunedStrings = {};
  int _inTuneCount = 0;
  int _offCount = 0;

  void _resetReadings() {
    _inTuneCount = 0;
    _offCount = 0;
    _history.clear();
    _prevRms = 0;
    _skipFrames = 0;
    _inTune = false;
    _frequency = null;
    _stringIndex = null;
  }

  @override
  void dispose() {
    _sub?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_listening) {
      await _sub?.cancel();
      await _recorder.stop();
      setState(() {
        _listening = false;
        _resetReadings();
      });
      return;
    }

    if (!await _recorder.hasPermission()) {
      setState(() => _error = 'Microphone permission denied');
      return;
    }

    try {
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: sampleRate,
          numChannels: 1,
        ),
      );
      _buffer.clear();
      _carryByte = null;
      _resetReadings();
      _tunedStrings.clear();
      _sub = stream.listen(_onAudio);
      setState(() {
        _listening = true;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Could not start microphone: $e');
    }
  }

  void _onAudio(Uint8List chunk) {
    var i = 0;
    if (_carryByte != null && chunk.isNotEmpty) {
      _buffer.add(_toSample(_carryByte!, chunk[0]));
      _carryByte = null;
      i = 1;
    }
    for (; i + 1 < chunk.length; i += 2) {
      _buffer.add(_toSample(chunk[i], chunk[i + 1]));
    }
    if (i < chunk.length) _carryByte = chunk[i];

    while (_buffer.length >= frameSize) {
      final frame = Float64List.fromList(_buffer.sublist(0, frameSize));
      _buffer.removeRange(0, hopSize);
      _processFrame(frame);
    }
  }

  double _toSample(int lo, int hi) {
    var v = (hi << 8) | lo;
    if (v >= 0x8000) v -= 0x10000;
    return v / 32768.0;
  }

  void _processFrame(Float64List frame) {
    final now = DateTime.now();

    var energy = 0.0;
    for (final v in frame) {
      energy += v * v;
    }
    final rms = math.sqrt(energy / frame.length);
    if (rms > 0.02 && rms > _prevRms * 1.8) {
      _history.clear();
      _skipFrames = 2;
    }
    _prevRms = rms;
    if (_skipFrames > 0) {
      _skipFrames--;
      return;
    }

    final freq = detectPitch(frame, sampleRate);
    if (freq == null) {
      if (now.difference(_lastDetection).inMilliseconds > 2000) {
        _history.clear();
        if (_frequency != null) setState(_resetReadings);
      }
      return;
    }

    _history.add(freq);
    if (_history.length > historySize) _history.removeAt(0);

    final sorted = [..._history]..sort();
    final median = sorted[sorted.length ~/ 2];
    final agreeing = _history
        .where((f) => _centsBetween(f, median).abs() < 35)
        .length;
    if (agreeing < minAgreeing) return;
    _lastDetection = now;

    var shown = median;
    final previous = _frequency;
    if (previous != null) {
      final diff = _centsBetween(median, previous);
      if (diff.abs() < 40) {
        shown = previous * math.pow(2, 0.25 * diff / 1200);
      }
    }

    var best = 0;
    for (var s = 1; s < strings.length; s++) {
      if (_centsBetween(shown, strings[s].freq).abs() <
          _centsBetween(shown, strings[best].freq).abs()) {
        best = s;
      }
    }
    final cents = _centsBetween(shown, strings[best].freq);

    setState(() {
      final limit = _inTune && best == _stringIndex ? 8 : 5;
      _inTune = cents.abs() < limit;

      if (best != _stringIndex) {
        _inTuneCount = 0;
        _offCount = 0;
      }
      _inTuneCount = _inTune ? _inTuneCount + 1 : 0;
      _offCount = cents.abs() > 10 ? _offCount + 1 : 0;
      if (_inTuneCount >= framesToConfirm) _tunedStrings.add(best);
      if (_offCount >= framesToConfirm) _tunedStrings.remove(best);
      _cents = cents;
      _stringIndex = best;
      _frequency = shown;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasPitch = _frequency != null && _stringIndex != null;
    final inTune = hasPitch && _inTune;
    final color = !hasPitch
        ? Colors.grey
        : inTune
        ? Colors.greenAccent
        : Colors.orangeAccent;

    String hint = _listening ? 'Pluck a string' : 'Tap the mic to start';
    if (hasPitch) {
      hint = inTune
          ? 'In tune'
          : _cents < 0
          ? 'Too low: tighten'
          : 'Too high: loosen';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('MiniTuner'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, size: 20),
            tooltip: 'Developer info',
            onPressed: () => showDeveloperInfo(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (var s = 0; s < strings.length; s++)
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _tunedStrings.contains(s)
                              ? Colors.greenAccent
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 19,
                        backgroundColor: s == _stringIndex
                            ? color
                            : Colors.white12,
                        child: Text(
                          strings[s].name,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: s == _stringIndex
                                ? Colors.black
                                : Colors.white70,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                hasPitch ? strings[_stringIndex!].name : '--',
                style: TextStyle(
                  fontSize: 96,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                hasPitch
                    ? '${_frequency!.toStringAsFixed(1)} Hz   '
                          '${_cents >= 0 ? '+' : ''}${_cents.toStringAsFixed(0)} cents'
                    : ' ',
                style: const TextStyle(fontSize: 18, color: Colors.white70),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 180,
                width: double.infinity,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(
                    end: hasPitch ? _cents.clamp(-50.0, 50.0).toDouble() : 0.0,
                  ),
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  builder: (context, value, child) => CustomPaint(
                    painter: GaugePainter(cents: value, color: color),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _error ?? hint,
                style: TextStyle(
                  fontSize: 20,
                  color: _error != null ? Colors.redAccent : color,
                ),
              ),
              const Spacer(),
              FloatingActionButton.large(
                onPressed: _toggle,
                backgroundColor: _listening
                    ? Colors.redAccent
                    : Colors.greenAccent,
                foregroundColor: Colors.black,
                child: Icon(_listening ? Icons.stop : Icons.mic),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showDeveloperInfo(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipOval(
            child: Image.network(
              developerAvatar,
              width: 96,
              height: 96,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => const CircleAvatar(
                radius: 48,
                child: Icon(Icons.person, size: 48),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            developerName,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const Text(
            'Project Developer',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => launchUrl(
              Uri.parse(developerUrl),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('github.com/sobhanbahramidev'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

double _log2(double x) => math.log(x) / math.ln2;

double _centsBetween(double a, double b) => 1200 * _log2(a / b);

double? detectPitch(Float64List x, int sampleRate) {
  var energy = 0.0;
  for (final s in x) {
    energy += s * s;
  }
  if (math.sqrt(energy / x.length) < 0.01) return null;

  const threshold = 0.15;
  final tauMin = sampleRate ~/ 1000;
  final tauMax = sampleRate ~/ 60;
  final window = x.length - tauMax - 1;
  if (window <= 0) return null;

  final cmnd = Float64List(tauMax + 1);
  cmnd[0] = 1;
  var runningSum = 0.0;
  for (var tau = 1; tau <= tauMax; tau++) {
    var d = 0.0;
    for (var i = 0; i < window; i++) {
      final diff = x[i] - x[i + tau];
      d += diff * diff;
    }
    runningSum += d;
    cmnd[tau] = runningSum == 0 ? 1 : d * tau / runningSum;
  }

  var tau = -1;
  for (var t = tauMin; t < tauMax; t++) {
    if (cmnd[t] < threshold) {
      while (t + 1 < tauMax && cmnd[t + 1] < cmnd[t]) {
        t++;
      }
      tau = t;
      break;
    }
  }
  if (tau == -1) return null;

  var refined = tau.toDouble();
  if (tau > 1 && tau < tauMax) {
    final a = cmnd[tau - 1], b = cmnd[tau], c = cmnd[tau + 1];
    final denom = a - 2 * b + c;
    if (denom != 0) refined = tau + 0.5 * (a - c) / denom;
  }
  return sampleRate / refined;
}

class GaugePainter extends CustomPainter {
  final double cents;
  final Color color;
  GaugePainter({required this.cents, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = math.min(size.width / 2, size.height) - 8;
    const maxAngle = math.pi / 3;

    Offset point(double angle, double r) => Offset(
      center.dx + r * math.sin(angle),
      center.dy - r * math.cos(angle),
    );

    final tick = Paint()
      ..color = Colors.white38
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    for (var c = -50; c <= 50; c += 5) {
      final angle = c / 50 * maxAngle;
      final major = c % 25 == 0;
      tick.color = c == 0 ? Colors.greenAccent : Colors.white38;
      tick.strokeWidth = major ? 3 : 2;
      canvas.drawLine(
        point(angle, radius),
        point(angle, radius - (major ? 20 : 10)),
        tick,
      );
    }

    final needle = Paint()
      ..color = color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, point(cents / 50 * maxAngle, radius - 26), needle);
    canvas.drawCircle(center, 8, Paint()..color = color);
  }

  @override
  bool shouldRepaint(GaugePainter old) =>
      old.cents != cents || old.color != color;
}
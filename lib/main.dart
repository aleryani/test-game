import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TapDashApp());
}

class TapDashApp extends StatelessWidget {
  const TapDashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tap Dash',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3B82F6)),
        useMaterial3: true,
        textTheme: Theme.of(context).textTheme.apply(
              fontFamily: 'Roboto',
            ),
      ),
      home: const GamePage(),
    );
  }
}

enum GameStatus { idle, playing, ended }

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  static const int _gameDuration = 30;
  static const double _targetSize = 96;

  final Random _random = Random();

  Timer? _countdownTimer;
  Timer? _movementTimer;

  int _score = 0;
  int _bestScore = 0;
  int _timeLeft = _gameDuration;
  GameStatus _status = GameStatus.idle;
  Offset _targetOffset = const Offset(0.5, 0.5);

  @override
  void initState() {
    super.initState();
    _loadBestScore();
  }

  @override
  void dispose() {
    _cancelTimers();
    super.dispose();
  }

  Future<void> _loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _bestScore = prefs.getInt('bestScore') ?? 0;
    });
  }

  Future<void> _persistBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('bestScore', _bestScore);
  }

  void _startGame() {
    setState(() {
      _score = 0;
      _timeLeft = _gameDuration;
      _status = GameStatus.playing;
    });
    _moveTarget();

    _countdownTimer?.cancel();
    _movementTimer?.cancel();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft <= 1) {
        _endGame();
      } else {
        setState(() {
          _timeLeft--;
        });
      }
    });

    _movementTimer = Timer.periodic(const Duration(milliseconds: 900), (timer) {
      _moveTarget();
    });
  }

  void _endGame() {
    _cancelTimers();
    setState(() {
      _status = GameStatus.ended;
      _timeLeft = 0;
    });
    if (_score > _bestScore) {
      setState(() {
        _bestScore = _score;
      });
      _persistBestScore();
    }
  }

  void _cancelTimers() {
    _countdownTimer?.cancel();
    _movementTimer?.cancel();
    _countdownTimer = null;
    _movementTimer = null;
  }

  void _moveTarget() {
    const double padding = 0.1;
    final double dx = padding + _random.nextDouble() * (1 - padding * 2);
    final double dy = padding + _random.nextDouble() * (1 - padding * 2);
    setState(() {
      _targetOffset = Offset(dx, dy);
    });
  }

  void _onTargetTapped() {
    if (_status != GameStatus.playing) {
      return;
    }
    setState(() {
      _score++;
    });
    _moveTarget();
  }

  Alignment _offsetToAlignment(Offset offset) {
    final double x = (offset.dx * 2) - 1;
    final double y = (offset.dy * 2) - 1;
    return Alignment(x, y);
  }

  double get _progress => _timeLeft / _gameDuration;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0F172A), Color(0xFF1D4ED8)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _ScoreHeader(
                score: _score,
                bestScore: _bestScore,
                timeLeft: _timeLeft,
                status: _status,
                progress: _status == GameStatus.playing ? _progress : 0,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: _BackgroundParticles(),
                    ),
                    _buildTarget(),
                    _buildOverlay(),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: _ActionButtons(
                  status: _status,
                  onStart: _startGame,
                  onRestart: () {
                    _startGame();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTarget() {
    final bool highlight = _status == GameStatus.playing;
    return AnimatedAlign(
      alignment: _offsetToAlignment(_targetOffset),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: AnimatedScale(
        scale: highlight ? 1 : 0.8,
        duration: const Duration(milliseconds: 150),
        child: GestureDetector(
          onTap: _onTargetTapped,
          child: Container(
            height: _targetSize,
            width: _targetSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
              gradient: const RadialGradient(
                colors: [Color(0xFFF97316), Color(0xFFEA580C)],
              ),
              border: Border.all(color: Colors.white.withOpacity(0.6), width: 4),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.bolt_rounded,
              size: 40,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverlay() {
    switch (_status) {
      case GameStatus.idle:
        return const _MessageOverlay(
          title: 'Tap Dash',
          description:
              'Tap the glowing orb before it escapes!\nKeep your streak going for 30 seconds to set a new record.',
        );
      case GameStatus.playing:
        return const SizedBox.shrink();
      case GameStatus.ended:
        return _MessageOverlay(
          title: 'Time! You scored $_score',
          description: _score >= _bestScore
              ? 'New personal best! Hit play to push it even higher.'
              : 'Keep tapping to beat your best score of $_bestScore.',
        );
    }
  }
}

class _ScoreHeader extends StatelessWidget {
  const _ScoreHeader({
    required this.score,
    required this.bestScore,
    required this.timeLeft,
    required this.status,
    required this.progress,
  });

  final int score;
  final int bestScore;
  final int timeLeft;
  final GameStatus status;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _ScoreCard(
                  label: 'Score',
                  value: score,
                  icon: Icons.flash_on,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ScoreCard(
                  label: 'Best',
                  value: bestScore,
                  icon: Icons.emoji_events,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.timer_outlined,
                color: Colors.white.withOpacity(0.75),
              ),
              const SizedBox(width: 8),
              Text(
                status == GameStatus.playing ? '${timeLeft}s left' : 'Ready?',
                style: textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: status == GameStatus.playing ? progress : 0,
              minHeight: 10,
              backgroundColor: Colors.white.withOpacity(0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF38BDF8)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white.withOpacity(0.9)),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label.toUpperCase(),
                style: textTheme.labelSmall?.copyWith(
                  color: Colors.white.withOpacity(0.7),
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$value',
                style: textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({
    required this.status,
    required this.onStart,
    required this.onRestart,
  });

  final GameStatus status;
  final VoidCallback onStart;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    final bool playing = status == GameStatus.playing;
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: playing ? null : onStart,
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(playing ? 'Playing...' : 'Play'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              backgroundColor: const Color(0xFF22C55E),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFF4ADE80),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: playing ? onRestart : onStart,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(playing ? 'Restart' : 'Warm Up'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white70, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _MessageOverlay extends StatelessWidget {
  const _MessageOverlay({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.35),
        ),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
            margin: const EdgeInsets.symmetric(horizontal: 32),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: Colors.white.withOpacity(0.1),
              border: Border.all(color: Colors.white24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.35),
                  blurRadius: 24,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium?.copyWith(
                    color: Colors.white.withOpacity(0.85),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackgroundParticles extends StatefulWidget {
  const _BackgroundParticles();

  @override
  State<_BackgroundParticles> createState() => _BackgroundParticlesState();
}

class _BackgroundParticlesState extends State<_BackgroundParticles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
    _particles = List.generate(16, (index) => _Particle.random());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          painter: _ParticlePainter(
            particles: _particles,
            progress: _controller.value,
          ),
        );
      },
    );
  }
}

class _Particle {
  _Particle({
    required this.offset,
    required this.radius,
    required this.speed,
    required this.color,
  });

  factory _Particle.random() {
    final random = Random();
    return _Particle(
      offset: Offset(random.nextDouble(), random.nextDouble()),
      radius: random.nextDouble() * 2.2 + 1.2,
      speed: random.nextDouble() * 0.0008 + 0.0004,
      color: Colors.white.withOpacity(random.nextDouble() * 0.3 + 0.1),
    );
  }

  Offset offset;
  double radius;
  double speed;
  Color color;
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter({required this.particles, required this.progress});

  final List<_Particle> particles;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final particle in particles) {
      final dy = (particle.offset.dy + progress * particle.speed) % 1.0;
      final dx = (particle.offset.dx + progress * particle.speed / 2) % 1.0;
      paint.color = particle.color;
      canvas.drawCircle(
        Offset(dx * size.width, dy * size.height),
        particle.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

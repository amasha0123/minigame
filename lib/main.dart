import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'dart:math';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RPS SUPREME',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.orangeAccent,
          brightness: Brightness.dark,
          secondary: Colors.redAccent,
        ),
        useMaterial3: true,
      ),
      home: const GamePage(),
    );
  }
}

class Particle {
  Offset pos;
  Offset vel;
  Color color;
  double size;
  double life = 1.0;
  bool isFire;

  Particle({required this.pos, required this.vel, required this.color, required this.size, this.isFire = false});

  void update() {
    pos += vel;
    if (isFire) {
      vel = Offset(vel.dx, vel.dy - 0.1); // Rise up
      life -= 0.02;
    } else {
      life -= 0.005;
    }
  }
}

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with TickerProviderStateMixin {
  final List<String> _choices = ['Rock', 'Paper', 'Scissors'];
  final Map<String, String> _emojis = {
    'Rock': '💎',
    'Paper': '📜',
    'Scissors': '✂️',
    '?': '👻',
  };

  final Map<String, List<String>> _taunts = {
    'WIN': ['LUCKY GUESS...', 'WAIT, I WAS JOKING!', 'CHEATER!', 'AGAIN!', 'NOOOOO!', 'HACKER!'],
    'LOSS': ['TOO EASY!', 'TRY HARDER!', 'GIT GUD.', 'HUMAN SKILL: 0%', 'DEFEATED.', 'YAWN...'],
    'DRAW': ['READING MY MIND?', 'STOP COPING!', 'BORING.', 'RETRY.', 'SPOOKY.'],
    'START': ['DEREK.EXE INITIALIZED', 'PREPARE TO LOSE', 'HELLO HUMAN', 'I AM READY'],
  };

  String _userChoice = '?';
  String _computerChoice = '?';
  String _resultMessage = 'READY?';
  String _tauntMessage = 'I AM READY';
  int _userScore = 0;
  int _computerScore = 0;
  int _currentStreak = 0;
  int _bestStreak = 0;
  bool _isBattling = false;
  bool _showFlash = false;
  List<String> _history = [];
  
  List<Particle> _particles = [];
  late Ticker _ticker;
  final Random _rng = Random();

  late AnimationController _shakeController;
  late AnimationController _pulseController;
  late AnimationController _bounceController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 100));
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _bounceController = AnimationController(vsync: this, duration: const Duration(milliseconds: 200), lowerBound: 0.9, upperBound: 1.1);
    
    _ticker = createTicker((elapsed) {
      _updateParticles();
    })..start();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _spawnParticles(50, Colors.blueGrey.withOpacity(0.2));
    });
  }

  void _updateParticles() {
    if (!mounted) return;
    setState(() {
      for (var p in _particles) {
        p.update();
      }
      _particles.removeWhere((p) => p.life <= 0);
      
      // Fire particles for combo
      if (_currentStreak >= 3) {
        _spawnParticles(2, Colors.orangeAccent, isFire: true);
      }

      if (_particles.length < 50) {
        _spawnParticles(1, _isBattling ? Colors.white : Colors.blueGrey.withOpacity(0.05));
      }
    });
  }

  void _spawnParticles(int count, Color color, {Offset? source, bool isBurst = false, bool isFire = false}) {
    final Size size = MediaQuery.of(context).size;
    for (int i = 0; i < count; i++) {
      _particles.add(Particle(
        pos: source ?? (isFire 
          ? Offset(size.width * 0.25 + (_rng.nextDouble() - 0.5) * 50, size.height * 0.15)
          : Offset(_rng.nextDouble() * size.width, _rng.nextDouble() * size.height)),
        vel: isBurst 
          ? Offset((_rng.nextDouble() - 0.5) * 15, (_rng.nextDouble() - 0.5) * 15)
          : (isFire ? Offset((_rng.nextDouble() - 0.5) * 2, -_rng.nextDouble() * 2) : Offset((_rng.nextDouble() - 0.5) * 1, (_rng.nextDouble() - 0.5) * 1)),
        color: color,
        size: isFire ? _rng.nextDouble() * 5 + 2 : _rng.nextDouble() * 3 + 1,
        isFire: isFire,
      ));
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _shakeController.dispose();
    _pulseController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  void _playGame(String userChoice) async {
    if (_isBattling) return;

    setState(() {
      _isBattling = true;
      _userChoice = userChoice;
      _computerChoice = '?';
      _resultMessage = '...';
    });

    _shakeController.repeat(reverse: true);
    _bounceController.repeat(reverse: true);
    _spawnParticles(20, Colors.white, isBurst: true);
    
    await Future.delayed(const Duration(milliseconds: 1000));
    _shakeController.stop();
    _bounceController.animateTo(1.0);

    setState(() {
      _isBattling = false;
      _computerChoice = _choices[_rng.nextInt(3)];
      _showFlash = true;
      
      String roundResult;
      Color effectColor;

      if (_userChoice == _computerChoice) {
        _resultMessage = "STALEMATE!";
        _tauntMessage = _taunts['DRAW']![_rng.nextInt(_taunts['DRAW']!.length)];
        roundResult = 'DRAW';
        _currentStreak = 0;
        effectColor = Colors.white;
      } else if (
        (_userChoice == 'Rock' && _computerChoice == 'Scissors') ||
        (_userChoice == 'Paper' && _computerChoice == 'Rock') ||
        (_userChoice == 'Scissors' && _computerChoice == 'Paper')
      ) {
        _resultMessage = _currentStreak >= 2 ? "UNSTOPPABLE!" : "VICTORY!";
        _tauntMessage = _taunts['WIN']![_rng.nextInt(_taunts['WIN']!.length)];
        roundResult = 'WIN';
        _userScore++;
        _currentStreak++;
        if (_currentStreak > _bestStreak) _bestStreak = _currentStreak;
        _pulseController.forward(from: 0);
        effectColor = Colors.orangeAccent;
      } else {
        _resultMessage = "CRUSHED!";
        _tauntMessage = _taunts['LOSS']![_rng.nextInt(_taunts['LOSS']!.length)];
        roundResult = 'LOSS';
        _computerScore++;
        _currentStreak = 0;
        effectColor = Colors.redAccent;
      }
      
      _spawnParticles(60, effectColor, isBurst: true);
      _history.insert(0, "$roundResult: ${_emojis[_userChoice]} vs ${_emojis[_computerChoice]}");
      if (_history.length > 5) _history.removeLast();
    });

    await Future.delayed(const Duration(milliseconds: 100));
    setState(() => _showFlash = false);
  }

  String _getRank() {
    if (_userScore >= 20) return 'LEGEND';
    if (_userScore >= 15) return 'MASTERS';
    if (_userScore >= 10) return 'ELITE';
    if (_userScore >= 5) return 'PRO';
    if (_userScore >= 2) return 'ROOKIE';
    return 'NOVICE';
  }

  void _resetGame() {
    setState(() {
      _userChoice = '?';
      _computerChoice = '?';
      _resultMessage = 'RESET...';
      _tauntMessage = 'READY AGAIN?';
      _userScore = 0;
      _computerScore = 0;
      _currentStreak = 0;
      _history = [];
      _particles = [];
    });
    _spawnParticles(50, Colors.blueGrey);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _buildScoreBoard(),
                  const Spacer(),
                  _buildArena(),
                  const Spacer(),
                  _buildBanner(),
                  const SizedBox(height: 20),
                  _buildHistoryStrip(),
                  const SizedBox(height: 30),
                  _buildInputs(),
                  _buildFooter(),
                ],
              ),
            ),
          ),
          if (_showFlash) Container(color: Colors.white24),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return Positioned.fill(
      child: Container(
        color: const Color(0xFF0D47A1), // Deep Blue Background
        child: CustomPaint(painter: ParticlePainter(particles: _particles)),
      ),
    );
  }

  Widget _buildScoreBoard() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildScoreBox('YOU', _userScore, Colors.orangeAccent, _currentStreak >= 3),
        Column(
          children: [
            _buildRankBadge(),
            const SizedBox(height: 5),
            Text('STREAK: $_currentStreak', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 10)),
          ],
        ),
        _buildScoreBox('CPU', _computerScore, Colors.redAccent, false),
      ],
    );
  }

  Widget _buildScoreBox(String label, int score, Color color, bool hasFire) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hasFire ? Colors.orange : color.withOpacity(0.3), width: hasFire ? 3 : 1),
        boxShadow: hasFire ? [BoxShadow(color: Colors.orange.withOpacity(0.5), blurRadius: 20)] : [],
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 10)),
          Text('$score', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white)),
          if (hasFire) const Text('🔥 COMBO', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold, fontSize: 8)),
        ],
      ),
    );
  }

  Widget _buildRankBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Colors.orange, Colors.red]),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(_getRank(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
    );
  }

  Widget _buildArena() {
    return AnimatedBuilder(
      animation: Listenable.merge([_shakeController, _bounceController]),
      builder: (context, child) {
        final double shake = _isBattling ? sin(_shakeController.value * 2 * pi) * 8 : 0;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Transform.translate(offset: Offset(0, shake), child: _buildChoice(true)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text('VS', style: TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Colors.white10)),
            ),
            Transform.translate(offset: Offset(0, -shake), child: _buildChoice(false)),
          ],
        );
      },
    );
  }

  Widget _buildChoice(bool isPlayer) {
    String choice = isPlayer ? _userChoice : _computerChoice;
    Color color = isPlayer ? Colors.orangeAccent : Colors.redAccent;
    return Column(
      children: [
        if (!isPlayer && !_isBattling) _buildTauntBubble(),
        const SizedBox(height: 10),
        Container(
          width: 130,
          height: 130,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            shape: BoxShape.circle,
            border: Border.all(color: choice == '?' ? Colors.white12 : color, width: 4),
          ),
          child: Center(
            child: Text(_emojis[choice]!, style: const TextStyle(fontSize: 70)),
          ),
        ),
      ],
    );
  }

  Widget _buildTauntBubble() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Text(_tauntMessage, style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildBanner() {
    return Text(
      _resultMessage,
      style: TextStyle(
        fontSize: 42,
        fontWeight: FontWeight.w900,
        color: _resultMessage.contains('VICTORY') || _resultMessage.contains('STOP') ? Colors.orangeAccent : Colors.white,
        fontStyle: FontStyle.italic,
        letterSpacing: 2,
      ),
    );
  }

  Widget _buildHistoryStrip() {
    return SizedBox(
      height: 35,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _history.length,
        itemBuilder: (_, i) => Container(
          margin: const EdgeInsets.only(right: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(20)),
          child: Center(child: Text(_history[i], style: const TextStyle(fontSize: 10, color: Colors.white54))),
        ),
      ),
    );
  }

  Widget _buildInputs() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: _choices.map((c) {
        bool sel = _userChoice == c && !_isBattling;
        return GestureDetector(
          onTap: () => _playGame(c),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              color: sel ? Colors.orangeAccent.withOpacity(0.3) : Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: sel ? Colors.orangeAccent : Colors.white10, width: 2),
            ),
            child: Text(_emojis[c]!, style: const TextStyle(fontSize: 40)),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: TextButton(onPressed: _resetGame, child: const Text('REBOOT SYSTEM', style: TextStyle(color: Colors.redAccent, fontSize: 10, letterSpacing: 3))),
    );
  }
}

class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  ParticlePainter({required this.particles});
  @override
  void paint(Canvas canvas, Size size) {
    for (var p in particles) {
      final paint = Paint()..color = p.color.withOpacity(p.life.clamp(0.0, 1.0));
      canvas.drawCircle(p.pos, p.size, paint);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

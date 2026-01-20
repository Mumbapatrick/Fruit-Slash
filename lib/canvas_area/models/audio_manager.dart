import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_session/audio_session.dart';

/// 🎵 Global AudioManager
/// Handles background, game, game-over, crowd cheering and SFX audio.
/// Automatically pauses/resumes with lifecycle and respects user settings.
class AudioManager with WidgetsBindingObserver {
  static final AudioManager _instance = AudioManager._internal();
  factory AudioManager() => _instance;
  AudioManager._internal();

  // ---------------- PLAYERS ----------------
  final AudioPlayer _backgroundPlayer = AudioPlayer();
  final AudioPlayer _gamePlayer = AudioPlayer();
  final AudioPlayer _gameOverPlayer = AudioPlayer();
  final AudioPlayer _crowdCheerPlayer = AudioPlayer();
  final List<AudioPlayer> _sfxPlayers = [];

  bool musicOn = true;
  bool sfxOn = true;
  bool _initialized = false;
  String _activeMusic = "none"; // 'background', 'game', 'none'

  // ---------------- INITIALIZATION ----------------
  Future<void> init() async {
    if (_initialized) return;
    WidgetsBinding.instance.addObserver(this);

    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      session.becomingNoisyEventStream.listen((_) async => await pauseAll());

      await Future.wait([
        _backgroundPlayer.setAsset('assets/sound/background.mp3'),
        _gamePlayer.setAsset('assets/sound/game.mp3'),
        _gameOverPlayer.setAsset('assets/sound/game_over.wav'),
        _crowdCheerPlayer.setAsset('assets/sound/crowd-cheering.mp3'),
      ]);

      _backgroundPlayer.setLoopMode(LoopMode.one);
      _gamePlayer.setLoopMode(LoopMode.one);
      _backgroundPlayer.setVolume(0.8);
      _gamePlayer.setVolume(0.8);

      _initialized = true;
      debugPrint('✅ AudioManager initialized');
    } catch (e) {
      debugPrint('⚠️ AudioManager init error: $e');
    }
  }

  // ---------------- MUSIC CONTROL ----------------

  Future<void> playBackground() async {
    if (!_initialized || !musicOn || _activeMusic == 'background') return;
    _activeMusic = 'background';
    await _stopAllMusic();

    try {
      await _backgroundPlayer.seek(Duration.zero);
      await _backgroundPlayer.play();
      debugPrint('🎶 Background music started');
    } catch (e) {
      debugPrint('Error playing background: $e');
    }
  }

  Future<void> playGameMusic() async {
    if (!_initialized || !musicOn || _activeMusic == 'game') return;
    _activeMusic = 'game';
    await _stopAllMusic();

    try {
      await _gamePlayer.seek(Duration.zero);
      await _gamePlayer.play();
      debugPrint('🎮 Game music started');
    } catch (e) {
      debugPrint('Error playing game music: $e');
    }
  }

  Future<void> playGameOver() async {
    if (!_initialized || !musicOn) return;
    _activeMusic = 'none';
    await _stopAllMusic();

    try {
      await _gameOverPlayer.seek(Duration.zero);
      await _gameOverPlayer.play();
      debugPrint('💀 Game over sound played');
    } catch (e) {
      debugPrint('Error playing game over: $e');
    }

    // Auto resume background after 2 minutes of inactivity
    Future.delayed(const Duration(minutes: 2), () async {
      if (musicOn && _activeMusic == 'none') {
        await playBackground();
      }
    });
  }

  Future<void> playCrowdCheer() async {
    if (!_initialized || !musicOn) return;
    _activeMusic = 'none';
    await _stopAllMusic();

    try {
      await _crowdCheerPlayer.seek(Duration.zero);
      await _crowdCheerPlayer.play();
      debugPrint('🎉 Crowd cheer sound played');
    } catch (e) {
      debugPrint('Error playing crowd cheer: $e');
    }

    // Auto resume background after 2 minutes
    Future.delayed(const Duration(minutes: 2), () async {
      if (musicOn && _activeMusic == 'none') {
        await playBackground();
      }
    });
  }

  Future<void> _stopAllMusic() async {
    await Future.wait([
      _backgroundPlayer.stop(),
      _gamePlayer.stop(),
      _gameOverPlayer.stop(),
      _crowdCheerPlayer.stop(),
    ]);
  }

  // ---------------- PAUSE / RESUME ----------------

  Future<void> pauseAll() async {
    if (!_initialized) return;
    await Future.wait([
      _backgroundPlayer.pause(),
      _gamePlayer.pause(),
      _gameOverPlayer.pause(),
      _crowdCheerPlayer.pause(),
    ]);
    debugPrint('⏸ All music paused');
  }

  Future<void> resumeMusic() async {
    if (!_initialized || !musicOn) return;

    switch (_activeMusic) {
      case 'game':
        await _gamePlayer.play();
        break;
      case 'background':
        await _backgroundPlayer.play();
        break;
      default:
        await playBackground();
        break;
    }

    debugPrint('▶️ Resumed: $_activeMusic');
  }

  void toggleMusic() {
    musicOn = !musicOn;
    debugPrint('🔁 Music toggled: ${musicOn ? 'ON' : 'OFF'}');

    if (musicOn) {
      resumeMusic();
    } else {
      pauseAll();
    }
  }

  // ---------------- SOUND EFFECTS ----------------

  Future<void> _playSfx(String asset) async {
    if (!_initialized || !sfxOn) return;

    try {
      final player = AudioPlayer();
      _sfxPlayers.add(player);
      await player.setAsset(asset);
      await player.play();

      player.playerStateStream.listen((state) {
        if (state.processingState == ProcessingState.completed) {
          player.dispose();
          _sfxPlayers.remove(player);
        }
      });
    } catch (e) {
      debugPrint('SFX error: $e');
    }
  }

  Future<void> playButton() async => _playSfx('assets/sound/button.wav');
  Future<void> playExit() async => _playSfx('assets/sound/button_exit.wav');
  Future<void> playSword() async => _playSfx('assets/sound/sword.wav');
  Future<void> playLostLife() async => _playSfx('assets/sound/lost_life.wav');

  void toggleSfx() {
    sfxOn = !sfxOn;
    debugPrint('🔊 SFX toggled: ${sfxOn ? 'ON' : 'OFF'}');
  }

  // ---------------- LIFECYCLE ----------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_initialized) return;

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        pauseAll();
        debugPrint('⏸ App paused/inactive — audio stopped');
        break;
      case AppLifecycleState.resumed:
        if (musicOn) {
          resumeMusic();
          debugPrint('▶️ App resumed — audio resumed');
        }
        break;
      default:
        break;
    }
  }

  // ---------------- CLEANUP ----------------

  Future<void> dispose() async {
    WidgetsBinding.instance.removeObserver(this);
    await _stopAllMusic();
    await Future.wait([
      _backgroundPlayer.dispose(),
      _gamePlayer.dispose(),
      _gameOverPlayer.dispose(),
      _crowdCheerPlayer.dispose(),
      for (final p in _sfxPlayers) p.dispose(),
    ]);
    _sfxPlayers.clear();
    debugPrint('🧹 AudioManager disposed');
  }
}


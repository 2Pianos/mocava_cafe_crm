import 'package:flutter/material.dart';
import 'dart:async'; // Zamanlayıcı için

class CountdownTimer extends StatefulWidget {
  final DateTime endTime;
  final TextStyle textStyle;

  const CountdownTimer({
    super.key,
    required this.endTime,
    required this.textStyle,
  });

  @override
  State<CountdownTimer> createState() => _CountdownTimerState();
}

class _CountdownTimerState extends State<CountdownTimer> {
  Timer? _timer;
  Duration _remainingTime = Duration.zero;

  @override
  void initState() {
    super.initState();
    _startTimer(); // Zamanlayıcıyı başlat
  }

  @override
  void dispose() {
    _timer?.cancel(); // Widget silinirse zamanlayıcıyı da durdur (Hafıza dostu)
    super.dispose();
  }

  // Zamanlayıcıyı başlatan ve saniyede bir güncelleyen fonksiyon
  void _startTimer() {
    _remainingTime = widget.endTime.difference(DateTime.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTime.inSeconds > 0) {
        setState(() {
          _remainingTime = widget.endTime.difference(
            DateTime.now(),
          ); // Kalan süreyi güncelle
        });
      } else {
        _timer?.cancel(); // Süre dolduysa zamanlayıcıyı durdur
      }
    });
  }

  // Süreyi "00:45:12" formatında döndüren fonksiyon
  String _formatDuration(Duration duration) {
    if (duration.inSeconds <= 0)
      return "00:00:00"; // Süre dolduysa sıfır göster
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String hours = twoDigits(duration.inHours);
    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String seconds = twoDigits(duration.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _formatDuration(_remainingTime), // Formatlanmış süreyi göster
      style: widget.textStyle,
    );
  }
}

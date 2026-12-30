import 'package:flutter/widgets.dart';

/// Stands in for the game and counts how often one is started.
class FakeGame extends StatefulWidget {
  const FakeGame({required this.onStart, super.key});

  final VoidCallback onStart;

  @override
  State<FakeGame> createState() => FakeGameState();
}

class FakeGameState extends State<FakeGame> {
  @override
  void initState() {
    super.initState();
    widget.onStart();
  }

  @override
  Widget build(BuildContext context) =>
      const Focus(autofocus: true, child: SizedBox.expand());
}

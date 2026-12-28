import 'package:equatable/equatable.dart';

class Message extends Equatable {
  const Message(this.speaker, this.words);

  final String speaker;
  final String words;

  @override
  List<Object?> get props => [speaker, words];
}

final _emailPattern = RegExp(r'^[\w.+-]+@([\w-]+\.)+[\w-]{2,}$');

bool isEmailAddress(String text) => _emailPattern.hasMatch(text);

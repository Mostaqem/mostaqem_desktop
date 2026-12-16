enum StartupState {
  always(text: 'دائما'),
  disabled(text: 'ابدا');

  new({required this.text});
  final String text;
}

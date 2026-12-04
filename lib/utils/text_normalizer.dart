/// Normaliza texto en español eliminando tildes y pasando a minúsculas
/// para que el buscador funcione de forma instantánea e intuitiva.
String normalizeSearchText(String input) {
  const accents = 'áàäâéèëêíìïîóòöôúùüûñçÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛÑÇ';
  const without = 'aaaaeeeeiiiioooouuuuncaaaaeeeeiiiioooouuuunc';
  final buffer = StringBuffer();
  for (var i = 0; i < input.length; i++) {
    final char = input[i];
    final idx = accents.indexOf(char);
    buffer.write(idx >= 0 ? without[idx] : char.toLowerCase());
  }
  return buffer.toString().trim();
}

/// Formatea cantidades numéricas evitando decimales innecesarios (ej. 2.0 -> "2", 0.5 -> "0,5").
String formatQuantity(double value) {
  if ((value - value.roundToDouble()).abs() < 0.001) {
    return value.round().toString();
  }
  final fixed = value.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  return fixed.replaceAll('.', ',');
}

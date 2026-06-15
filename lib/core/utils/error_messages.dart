class FriendlyError {
  FriendlyError._();

  static String from(Object? error) {
    if (error == null) return 'Ocurrio un problema inesperado.';
    final raw = error.toString();
    final lower = raw.toLowerCase();
    if (lower.contains('socket') ||
        lower.contains('network') ||
        lower.contains('connection') ||
        lower.contains('failed host lookup') ||
        lower.contains('timeout')) {
      return 'No se pudo conectar. Revisa tu conexion e intenta de nuevo.';
    }
    if (lower.contains('permission')) {
      return 'La aplicacion no tiene permiso para acceder a ese archivo.';
    }
    if (lower.contains('no space') || lower.contains('disk full')) {
      return 'No queda espacio en el dispositivo. Libera espacio e intenta de nuevo.';
    }
    if (lower.contains('format')) {
      return 'El archivo seleccionado no tiene el formato esperado.';
    }
    if (error is FormatException) {
      return error.message;
    }
    if (raw.length > 200) {
      return 'Ocurrio un problema inesperado. Intenta de nuevo en unos segundos.';
    }
    return raw;
  }
}

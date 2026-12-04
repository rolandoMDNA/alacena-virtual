import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

class DeviceSecurityStatus {
  const DeviceSecurityStatus({
    required this.sdkInt,
    required this.recentsProtected,
    required this.screenProtectionEnabled,
    required this.hardwareKeystoreSupported,
  });

  final int sdkInt;
  final bool recentsProtected;
  final bool screenProtectionEnabled;
  final bool hardwareKeystoreSupported;
}

/// Servicio de seguridad multiplataforma (Android 13-16+ Keystore/FLAG_SECURE/Recents e iOS).
class SecurityService {
  const SecurityService({this.enableNativeChannel = true});

  final bool enableNativeChannel;

  static const MethodChannel _channel = MethodChannel('com.alacenavirtual/security');

  Future<void> setScreenProtection(bool enabled) async {
    if (!enableNativeChannel) return;
    try {
      await _channel
          .invokeMethod<bool>('setScreenProtection', {'enabled': enabled})
          .timeout(const Duration(milliseconds: 800));
    } on MissingPluginException {
      // En tests o plataformas sin canal nativo se omite de forma segura.
    } on PlatformException {
      // Fallback silencioso para no bloquear la experiencia.
    } catch (_) {
      // Timeout o plataforma sin canal nativo.
    }
  }

  Future<DeviceSecurityStatus> getSecurityStatus({
    bool fallbackScreenProtection = false,
  }) async {
    if (!enableNativeChannel) {
      return DeviceSecurityStatus(
        sdkInt: 0,
        recentsProtected: false,
        screenProtectionEnabled: fallbackScreenProtection,
        hardwareKeystoreSupported: true,
      );
    }
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getSecurityStatus');
      if (raw != null) {
        return DeviceSecurityStatus(
          sdkInt: (raw['sdkInt'] as num?)?.toInt() ?? 0,
          recentsProtected: (raw['recentsProtected'] as bool?) ?? false,
          screenProtectionEnabled:
              (raw['screenProtectionEnabled'] as bool?) ?? fallbackScreenProtection,
          hardwareKeystoreSupported:
              (raw['hardwareKeystoreSupported'] as bool?) ?? true,
        );
      }
    } catch (_) {
      // Ignora en entorno de pruebas / plataformas no Android.
    }
    return DeviceSecurityStatus(
      sdkInt: 0,
      recentsProtected: false,
      screenProtectionEnabled: fallbackScreenProtection,
      hardwareKeystoreSupported: true,
    );
  }

  /// Calcula un hash SHA-256 para verificar integridad del almacenamiento local.
  String computeIntegrityHash(String payload) {
    return sha256.convert(utf8.encode(payload)).toString();
  }

  /// Sanitiza entradas de texto de usuario (recorta espacios, elimina caracteres de control
  /// y limita longitud máxima).
  String sanitizeUserText(String raw, {int maxLength = 80}) {
    final withoutControl = raw.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ');
    final normalizedSpaces = withoutControl.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalizedSpaces.length <= maxLength) return normalizedSpaces;
    return normalizedSpaces.substring(0, maxLength).trim();
  }
}

# 🥗 Alacena Virtual (Android & iOS)

Aplicación móvil multiplataforma desarrollada en **Flutter** para gestionar el inventario de comida disponible en casa (nevera, despensa y congelador), automatizar la lista de la compra, agilizar la visita al supermercado y sugerir qué cocinar aprovechando los alimentos antes de que caduquen.

## 📲 Descarga directa para Android (APK)

- **Último lanzamiento**: [Releases · v1.0.0](https://github.com/rolandoMDNA/alacena-virtual/releases/tag/v1.0.0)
- **Descarga directa del APK firmado**: [Alacena-Virtual-v1.0.0.apk](https://github.com/rolandoMDNA/alacena-virtual/releases/download/v1.0.0/Alacena-Virtual-v1.0.0.apk)

## ✨ Características principales

1. **Catálogo precargado (+70 productos habituales) + Creación manual**:
   - Selección instantánea con un solo toque organizada por categorías y buscador sin tildes.
   - Opción integrada para crear productos personalizados que quedan guardados en tu propio catálogo.
2. **4 Algoritmos Inteligentes de Asistencia**:
   - **Auto-Lista de la Compra**: añade automáticamente productos cuando bajan de su stock mínimo o se agotan, y limpia avisos automáticos si repones stock en casa.
   - **Predicción de Consumo (EMA) y Control de Caducidad**: aprende tu ritmo real de gasto mediante Media Móvil Exponencial (`α = 0.35`), estima cuántos días durará cada básico y alerta de **riesgo de desperdicio** cuando un fresco va a caducar antes de terminarse.
   - **Modo Supermercado Inteligente**: ordena los pasillos protegiendo la cadena de frío (frescos y secos al inicio, refrigerados y congelados al final) y vuelca todo el carrito a tu Alacena con un solo toque aplicando criterio **FEFO** (*First Expired, First Out*).
   - **Sugeridor "¿Qué cocino hoy?"**: puntúa recetas según porcentaje de ingredientes en casa y bonificación anti-desperdicio por aprovechar alimentos próximos a caducar, permitiendo añadir faltantes a la compra o descontar automáticamente lo cocinado.
3. **Almacenamiento Local Rápido y Desacoplado**:
   - Funciona 100% sin conexión ni registro mediante `PantryStorageRepository` (`SharedPreferences`), dejando la interfaz lista para conectar sincronización en la nube en el futuro.

## 🚀 Ejecución en Android e iOS

### Android (entorno principal)
```bash
flutter pub get
flutter run          # Con emulador o dispositivo Android conectado
flutter build apk    # Genera APK instalable en build/app/outputs/flutter-apk/
```

### Portabilidad a iOS
El proyecto incluye la carpeta nativa `ios/` ya configurada (`CFBundleDisplayName: Alacena Virtual`, transiciones nativas `CupertinoPageTransitionsBuilder` y almacenamiento compatible con `NSUserDefaults`). Para compilar en macOS con Xcode:
```bash
flutter build ios
```

<p align="center">
  <img src="docs/images/logo.png" width="96" alt="Icono de Blinders">
</p>

<h1 align="center">Blinders</h1>

<p align="center">
  <b>Deja brillante solo la ventana en la que trabajas.</b><br>
  Una app pequeña de Mac para concentrarte. La ventana de delante sigue clara. El resto se oscurece.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white" alt="macOS 14 o posterior">
  <img src="https://img.shields.io/badge/version-0.1.2-FFB020" alt="versión 0.1.2">
  <img src="https://img.shields.io/badge/license-MIT-blue" alt="licencia MIT">
  <img src="https://img.shields.io/badge/size-~1%20MB-lightgrey" alt="cerca de 1 MB">
</p>

<p align="center">
  <a href="README.md">English</a> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="README.ja.md">日本語</a> ·
  <a href="README.zh-CN.md">简体中文</a> ·
  <b>Español</b> ·
  <a href="README.de.md">Deutsch</a> ·
  <a href="README.fr.md">Français</a>
</p>

<p align="center">
  <img src="docs/images/settings-es.png" width="640" alt="Ajustes de Blinders">
</p>

## Por qué

Como las anteojeras de un caballo de carreras: la ventana que usas se queda brillante y el resto del escritorio se calla. Las otras ventanas y el escritorio siguen ahí. Solo están más oscuros. Sin cuenta y sin telemetría.

## Funciones

- **Atenuación del foco.** La ventana de delante sigue brillante. Las demás ventanas y el escritorio se atenúan en todas las pantallas. La sombra no recibe clics.
- **La barra de menús y el Dock siguen brillantes.** La sombra usa el nivel de una ventana normal, así que la barra de menús y el Dock quedan por encima.
- **Oscuridad** del 10% al 90%. El valor inicial es 50%. En el siguiente arranque, el valor guardado se redondea hacia abajo a un múltiplo de 10.
- **Pausa** de 10 minutos o 1 hora. La etiqueta redondea el tiempo restante hacia arriba al minuto, y muestra al menos 1 minuto. Al salir se olvida. **Reanudar** la termina antes.
- **Abrir al iniciar sesión,** después de colocar la app en `/Applications`. La app no comprueba esa carpeta. Si macOS rechaza el ítem de inicio, la página App muestra el error.
- **Barra de menús y Dock.** Se pueden mostrar u ocultar por separado. Uno de los dos sigue visible. Si ambos se guardaron ocultos, los dos vuelven a mostrarse.
- **Un clic en el escritorio** quita la sombra. Es Finder sin ventana. Una ventana de Finder sigue brillante como cualquier otra. Al elegir una ventana, la sombra vuelve.
- **Si una app de delante que no es Finder no tiene ventana,** se atenúa cada pantalla, para no tratar una app de fondo como la que estás usando.
- **Ventana delantera grande.** Si cubre más del 90% del área de una pantalla, esa pantalla se queda brillante. Las otras siguen atenuadas. Si dos pantallas cumplen, solo se queda brillante la primera que Blinders ve.
- **Accesibilidad.** No hay atenuación hasta permitir Blinders. No usa Grabación de pantalla. Si está desactivada al arrancar, se abren los Ajustes.
- **Una sola copia en marcha.** Abrir Blinders otra vez muestra los Ajustes de la copia que ya se está ejecutando.

## Descargar

1. Descarga `Blinders-0.1.2.zip` desde [Releases](../../releases).
2. Descomprime y mueve `Blinders.app` a `/Applications`.
3. Haz clic derecho en la app y elige **Abrir**, y luego **Abrir** otra vez. Aún no está notarizada, así que el primer arranque pide ese clic extra.
4. Abre **Ajustes del Sistema → Privacidad y seguridad → Accesibilidad** y activa Blinders. Si el interruptor ya está activo y no se oscurece nada, apágalo y vuelve a encenderlo.

El icono del Dock es una ventana partida en una mitad clara y una mitad oscura. Pulsa el icono del Dock, o la **B** de la barra de menús, para abrir los ajustes.

## Compilar

Swift tools 5.9 y macOS 14 o posterior.

```bash
./scripts/bundle.sh
open build/Blinders.app
```

`scripts/bundle.sh` hace una compilación de release, arma `build/Blinders.app` con `Info.plist` y `Resources/AppIcon.icns`, y lo firma ad hoc como `com.joonit.blinders`. El script no lee variables de entorno.

Una compilación nueva cambia la firma, así que hay que apagar y volver a encender Accesibilidad.

```bash
swift test
swift run Blinders --self-check
```

`swift test` comprueba las reglas de atenuación sin abrir una ventana. `--self-check` comprueba cómo una app de delante se convierte en sombra y termina. No pide Accesibilidad.

Mapa del código: [docs/structure.md](docs/structure.md).

## Licencia

[MIT](LICENSE) © 2026 Joonit

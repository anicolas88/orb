# Orbe

Breakout con tres diferencias que son todo el juego: la paleta es un
**círculo del tamaño de un dedo**, **existe sólo mientras el dedo toca la
pantalla**, y se mueve libre por todo el campo.

Estética 16 bits (SNES / Génesis): degradés, filas de ladrillos de colores
con bisel, pelota esférica con brillo, campo fino de 160 unidades.

Nombre de trabajo. El de tienda está por decidir.

## Por qué el círculo cambia el juego

**El rebote es contra una curva.** La pelota sale según la normal en el punto
de contacto: dos milímetros de diferencia en dónde tocás y sale para otro lado.
Se apunta con el borde del aro, no con "estar debajo".

**La paleta se mueve libre.** Podés subir a buscar la pelota, cortarle el paso,
o empujarla contra los ladrillos golpeándola — el movimiento del aro se
transfiere a la pelota (`paddleTransfer`). El precio: mientras estás arriba, el
fondo queda descubierto. Esa decisión — subo a atacar o me quedo cubriendo — es
el corazón del juego.

**El aro existe sólo mientras tocás.** Aparece donde apoyás el dedo, con una
materialización de 0,15 s durante la cual no choca (si aparecer fuera
instantáneo, "teletransportarse" a defender sería gratis), y se desvanece al
soltar.

**El saque es manual.** La pelota espera quieta abajo y se saca golpeándola
con el aro: la dirección sale del punto de contacto y del movimiento del
golpe, como cualquier otro rebote. Nada es aleatorio. Única concesión: el
saque siempre sale hacia arriba.

## El aro mide milímetros, no píxeles

La paleta se define en **milímetros físicos de pantalla** (20 mm por defecto,
apenas más que un índice adulto) y se convierte a unidades lógicas según el
DPI. En un teléfono chico ocupa más proporción de pantalla; en uno grande,
menos — pero en la mano mide siempre lo mismo. `Field` hace esa cuenta; hay un
selector CHICO/MEDIO/GRANDE (16/20/25 mm) en el inicio.

El campo también es distinto al de los otros juegos: ocupa **toda** la pantalla
(100 unidades de ancho, el alto que haya), sin marco, porque acá el área de
juego es también el área de control.

## Reglas

- 3 vidas. La pelota se pierde por abajo (línea punteada) — los otros tres
  lados rebotan.
- Nivel 1: 4 filas de ladrillos; crece hasta 8. Del nivel 4 en adelante
  aparecen filas que aguantan dos golpes (se ven huecas hasta el primero).
- Los de arriba valen más puntos.
- **Combo**: ladrillos rotos seguidos *sin tocar el aro* multiplican puntos
  (×2, ×3, hasta ×4). Atrapar la pelota contra la pared es la jugada estrella;
  acarrearla con el aro resetea la racha.
- **Poderes**: ~10% de los ladrillos comunes (los blindados nunca) titilan y
  sueltan una cápsula al romperse. Cae; hay que agarrarla con el aro:
  - **M — MULTIBOLA**: dos pelotas más (hasta 6). La vida se pierde recién
    cuando cae la última.
  - **G — ARO GIGANTE**: el aro crece ×1,35 por 10 segundos. Es un poder
    temporal a propósito: el tamaño único (20 mm) evita ventajas permanentes.
  - **L — LENTA**: las pelotas van al 72% por 8 segundos.
  Perder la vida apaga todo y limpia las cápsulas en el aire.
- La velocidad **sube con cada nivel** (160 → 244 unidades/s) y además
  acelera dentro del nivel con los golpes de paleta y al romper las filas
  altas, como el Breakout original de Atari.
- Limpiar la pared pasa de nivel: pared nueva, pelota más rápida.

## Cómo correrlo

```bash
flutter run
```

## Arquitectura

```
lib/
  core/
    field.dart      geometría: unidades lógicas y conversión mm→unidades
    bricks.dart     la pared: filas por nivel, duros, puntos
    game.dart       toda la simulación (lógica pura, sin Flutter)
    store.dart      récord, paleta de colores, tamaño del aro, sonido
    audio.dart      efectos, aislado tras try/catch
    palette.dart    5 paletas de 4 colores (heredado de micro_arcade)
    pixel_font.dart fuente de mapa de bits 5x7 (heredado)
  ui/               painter, pantallas, widgets pixelados
tool/
  make_sfx.dart     sintetiza los WAV (sin assets de terceros)
  screenshots.dart  hojas de contacto headless en shots/
```

La estética es 16 bits de verdad, no 8 con más colores: cada paleta define un
degradé de fondo, un color por fila de ladrillos (con bisel de luz arriba y
sombra abajo), panel de HUD, pelota y aro propios. Hay 4 temas: COBALTO,
ATARDECER, ESMERALDA y MEDIANOCHE. Los ladrillos blindados se ven como placa
oscura con el núcleo del color de la fila, y pasan a ladrillo común cuando les
queda un golpe.

Decisiones heredadas de micro_arcade que siguen valiendo acá:

- **Sin motor de juego**: `CustomPainter` + `Ticker`. La física propia son
  ~150 líneas y así se puede simular una partida entera en un test.
- **Colores por rol** (`bg`/`dim`/`fg`/`hot`), nunca valores. `dim` contra
  `bg` no contrasta en paletas monocromas: lo esencial va en `fg`/`hot`.
- **La pelota avanza en sub-pasos** de ≤0,8 unidades: sin eso atraviesa
  ladrillos (y la paleta) cuando va rápido o el teléfono pierde frames.
- La app **se pausa sola** al ir a segundo plano, y solo manda el primer
  dedo que se apoya.

## Tests

```bash
flutter test
```

31 tests: el saque manual (espera quieta, el punto de contacto dirige, nunca
sale hacia abajo), el ciclo de vida del aro (no existe sin dedo, no choca
hasta materializarse, se desvanece al soltar, la pelota atraviesa donde ya no
está), la física del círculo (el rebote depende del punto de contacto, el
golpe en movimiento empuja), no-atravesamiento al doble de la velocidad
máxima, ángulo nunca casi horizontal, el tamaño físico real del aro entre
pantallas distintas, combo y aceleración, y una partida larga con un dedo
errático sin que nada se vaya a NaN o al infinito.

Ojo al escribir tests de física acá: mientras el aro se materializa la pelota
servida sigue volando — estacionarla (`_parkBall`) antes de armar la escena, y
medir el rebote EN el rebote, no unos pasos después (la pared lateral invierte
el signo).

## Capturas

```bash
flutter test tool/screenshots.dart
```

## Estado

Hecho: juego completo (niveles, vidas, récord, poderes con multi-pelota),
4 temas 16 bits, sonido sintetizado, análisis limpio, 38 tests en verde,
capturas revisadas, probado en el emulador de Android. Bundle id
`com.nicolasahumada.orbe` unificado en iOS/Android.

Pendiente: probar en un teléfono de verdad (el juego es táctil — el timing del
aro hay que sentirlo), ícono/splash, AdMob + IAP quitar-anuncios, localización.

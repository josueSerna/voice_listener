# Voice Listener

Paquete Flutter para convertir comandos de voz en operaciones estructuradas. Incluye:

- Reconocimiento de voz en espanol mediante `speech_to_text`.
- Parser estricto para guardar, eliminar y editar registros.
- Catalogo de loterias inyectable, listo para reemplazarse por datos de una API.
- Widget de boton personalizable para pulsar y hablar.
- Modo bloqueado deslizando el dedo hacia arriba.
- Indicadores de escucha, procesamiento, exito y error.
- Store en memoria con validacion de numeros duplicados por loteria.
- Formateador de montos con separador de miles listo para mostrar en pantalla.

## Instalacion

Agrega la dependencia en `pubspec.yaml`:

```yaml
dependencies:
  voice_listener: ^0.0.1
```

Despues ejecuta:

```bash
flutter pub get
```

## Modelo de datos

El paquete no incluye nombres de loterias. La aplicacion consumidora debe entregarlos,
ya sea desde una lista local, una base de datos o una API.

```dart
import 'package:voice_listener/voice_listener.dart';

final lotteries = [
  const Lottery(name: 'Bogota'),
  const Lottery(name: 'Medellin'),
  const Lottery(name: 'Risaralda'),
];
```

`Lottery` contiene el nombre que sera reconocido y el nombre canonico que devolvera el
parser en `VoiceCommand.lottery`. Para datos remotos, convierte la respuesta de la API:

```dart
final lotteries = apiResponse
    .map((item) => Lottery(name: item.name))
    .toList();

final parser = VoiceParser(lotteries: lotteries);
```

## Frases reconocidas

El parser usa una gramatica intencionalmente estricta para evitar ambiguedades.

### Guardar

```text
Risaralda, numero 24, precio 3000
Risaralda, numero 25, precio 15000
```

### Eliminar

```text
elimina Risaralda, numero 24, precio 3000
```

Tambien acepta `eliminar`, `borra` y `borrar`.

### Editar

La edicion indica primero el registro anterior y luego el nuevo, separados por `por`:

```text
edita Bogota numero 24 precio 15 por Bogota numero 25 precio 15,000
```

### Precios

Estos formatos representan miles:

```text
15 mil  -> 15000
15,000  -> 15000
15.000  -> 15000
50.000  -> 50000
15 millones -> 15000000
3 mil millones -> 3000000000
2 billones -> 2000000000000
```

En espanol, `billon` se interpreta con la escala larga: un billon equivale a
1.000.000.000.000. Para expresar mil millones, usa la frase `mil millones`.

### Numeros combinados

El numero puede llegar en varios bloques hablados. Por ejemplo:

```text
Risaralda, numero 24 84, precio 3000
```

Se interpreta como el numero `2484`. El comando incluye `isCombined: false` porque
no se dijo la palabra `combinado`. Para marcarlo explícitamente como combinado, usa:

```text
Risaralda, numero combinado 24 84, precio 3000
```

En ese caso `isCombined` sera `true`. Un numero dicho en un solo bloque deja
`isCombined: false`.

En una edicion tambien se conserva `previousIsCombined` para el numero anterior.

El numero despues de `numero` se limpia para evitar puntos o comas accidentales,
conservando los ceros iniciales en `numberText`. Por ejemplo, `0024` produce
`number: 24` y `numberText: "0024"`.
por ejemplo `.100.000` se interpreta como `100000`.

## Formato de montos

`AmountFormatter` convierte un monto (`double`) en un texto legible con puntos
como separador de miles, listo para mostrar en la interfaz.

```dart
AmountFormatter.format(100000);  // "100.000"
AmountFormatter.format(2500000); // "2.500.000"
AmountFormatter.format(1500.5);  // "1.500,5"
```

Uso tipico en un widget:

```dart
Text('Precio: ${AmountFormatter.format(record.amount)}')
```

## Parser

Construye el parser con el catalogo disponible:

```dart
final parser = VoiceParser(lotteries: lotteries);

final command = parser.parse(
  const VoiceResult(
    text: 'Risaralda, numero 24, precio 3000',
    isFinal: true,
  ),
);

if (command != null) {
  print(command.action); // VoiceCommandAction.add
  print(command.lottery); // Risaralda
  print(command.number); // 24
  print(command.amount); // 3000
}
```

`parse` devuelve `null` cuando la frase no cumple la estructura o la loteria no existe
en el catalogo. Para mostrar un mensaje apropiado en la interfaz:

```dart
final message = parser.errorMessageFor(result);
```

Los mensajes cambian segun la operacion: guardar, eliminar o editar.

## Widget de voz

`VoiceListenerButton` encapsula el servicio de reconocimiento, el parser y los estados
visuales. El callback `onCommand` se ejecuta cuando el comando fue interpretado.

```dart
VoiceListenerButton(
  parser: parser,
  color: Colors.blue,
  listeningColor: Colors.red,
  processingColor: Colors.orange,
  successColor: Colors.green,
  errorColor: Colors.red,
  icon: Icons.mic,
  size: 88,
  onCommand: (command) async {
    print(command.action);
  },
)
```

### Comportamiento del boton

Modo normal:

1. Mantener presionado el boton.
2. Hablar.
3. Soltar para procesar.

Modo bloqueado:

1. Mantener presionado el boton.
2. Deslizar hacia arriba.
3. Soltar; la escucha continua activa.
4. Pulsar de nuevo para procesar.

La distancia por defecto para bloquear es 60 pixeles y se puede modificar:

```dart
VoiceListenerButton(
  parser: parser,
  lockDistance: 80,
)
```

El widget muestra un `CircularProgressIndicator` durante el procesamiento, un check
cuando `onCommand` termina correctamente y un mensaje en rojo cuando el parser falla.

Si la aplicacion rechaza un comando por una regla de negocio, lanza
`VoiceCommandRejectedException`. El widget mostrara su mensaje en rojo y no mostrara
el estado de exito:

```dart
onCommand: (command) {
  final added = store.add(
    LotteryRecord(
      lottery: command.lottery,
      number: command.number,
      amount: command.amount,
    ),
  );

  if (!added) {
    throw const VoiceCommandRejectedException('Este registro ya existe');
  }
},
```

## Estados del widget

Puedes observar los estados con `onStateChanged`:

```dart
VoiceListenerButton(
  parser: parser,
  onStateChanged: (state) {
    switch (state) {
      case VoiceListenerButtonState.idle:
        break;
      case VoiceListenerButtonState.listening:
        break;
      case VoiceListenerButtonState.lockedListening:
        break;
      case VoiceListenerButtonState.processing:
        break;
      case VoiceListenerButtonState.success:
        break;
      case VoiceListenerButtonState.error:
        break;
    }
  },
)
```

## Registros y duplicados

`LotteryRecordStore` es una implementacion en memoria para gestionar registros.
Impide guardar dos veces el mismo numero dentro de la misma loteria, aunque el precio
sea diferente. El mismo numero si puede existir en otra loteria.

```dart
final store = LotteryRecordStore();

final added = store.add(
  const LotteryRecord(
    lottery: 'Bogota',
    number: 24,
    amount: 50000,
  ),
);

final duplicate = store.add(
  const LotteryRecord(
    lottery: 'Bogota',
    number: 24,
    amount: 40000,
  ),
); // false
```

Operaciones disponibles:

- `add(record)`: agrega si no existe el numero en esa loteria.
- `remove(record)`: elimina por loteria, numero y precio.
- `edit(previous: ..., replacement: ...)`: reemplaza un registro y conserva la
  validacion de unicidad.
- `records`: devuelve una vista de solo lectura de los registros.

El store es deliberadamente en memoria. Para persistencia, puedes adaptar estas mismas
reglas a SQLite, Hive, Drift, una API o cualquier otra fuente de datos.

## Servicio de bajo nivel

Si no necesitas el widget, puedes usar `VoiceListenerService` directamente:

```dart
final service = VoiceListenerService();

await service.listen(
  onResult: (result) {
    final command = parser.parse(result);
    if (command != null) {
      // Ejecutar la operacion correspondiente.
    }
  },
);

await service.stop();
```

El reconocimiento se configura en espanol, entrega resultados parciales y finaliza
despues de una pausa de cinco segundos o cuando se detiene manualmente.

## Arquitectura

La API publica esta organizada en cinco partes:

- `VoiceListenerService`: acceso al reconocimiento de voz.
- `VoiceParser`: convierte texto en `VoiceCommand` usando un catalogo inyectado.
- `VoiceListenerButton`: experiencia de usuario lista para usar.
- `LotteryRecordStore`: reglas de registros y numeros duplicados.
- `AmountFormatter`: formatea montos con separador de miles para mostrarlos.

La aplicacion consumidora decide de donde vienen las loterias y donde persiste los
registros. El paquete solo aporta reconocimiento, interpretacion, formato y reglas
basicas.

## Ejemplo

El directorio `example/` contiene una aplicacion completa con catalogo local, widget,
operaciones de guardar, eliminar y editar, y registros en memoria.

Para ejecutarla:

```bash
cd example
flutter run
```

## Desarrollo

Ejecuta las pruebas y el analisis desde la raiz del paquete:

```bash
flutter test
flutter analyze
```
# Ligas de fútbol

La pantalla principal muestra los partidos de la fecha local, agrupados por
competición, usando la API v4 de football-data.org. Se muestran las competiciones
disponibles para la cuenta asociada al token.

Crea un archivo `.env` en la raíz del proyecto con tu token:

```text
FOOTBALL_API_KEY=tu_token
```

La aplicación requiere que la clave tenga un valor no vacío. El archivo debe
estar disponible antes de ejecutar o compilar, también en entornos de CI.

Después ejecuta:

```shell
flutter run
```

Para compilar un APK:

```shell
flutter build apk --release
```

La configuración actual firma la versión release con la clave de depuración;
configura una clave de publicación propia antes de distribuirla.

El archivo `.env` se excluye de Git, pero se incluye como recurso en la
aplicación compilada y puede recuperarse. No lo uses para secretos que deban
permanecer privados; para proteger credenciales utiliza un servidor propio.

La pantalla solicita la fecha local en formato `YYYY-MM-DD`. Como la API filtra
por días UTC y excluye `dateTo`, se consulta el intervalo UTC necesario y se
filtran los resultados por el día local; las horas también se muestran en esa
zona horaria.
En web, el acceso depende de la política CORS del proveedor.

El calendario permite seleccionar fechas dentro de los 30 días anteriores o
posteriores a hoy. Al pulsar un partido se consulta su detalle; al volver se
conservan la fecha y la lista mostradas.

Los escudos y emblemas disponibles se muestran desde la API. Si faltan, fallan
al cargar o son SVG, se utiliza un icono de respaldo. Las pantallas permiten
reintentar una consulta fallida.

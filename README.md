
# Tienda – API Catálogo de Productos (Django 4.2 + DRF + MySQL con Procedimientos Almacenados)

API REST para gestionar un catálogo de productos **sin usar QuerySets**. Toda la lectura/escritura se realiza mediante **procedimientos almacenados MySQL** (CRUD de `producto`) e incluye relación **many‑to‑many** con `categoria`.

> Proyecto: `tienda` • App: `home` • Python: 3.10–3.12 • Django: 4.2 • DRF • MySQL 5.7+/8.0 • Conector: `mysqlclient`

---

## 📦 TL;DR (arranque rápido)

```bash
# 1) Clona el repo y entra
git clone <TU_REPO_GITHUB>.git
cd <TU_REPO_GITHUB>

# 2) Crea entorno e instala dependencias
python -m venv venv
# Windows: venv\Scripts\activate
# Linux/Mac: source venv/bin/activate
pip install -r requirements.txt
# (Si no tienes requirements.txt, usa:)
# pip install "Django==4.2.*" djangorestframework mysqlclient python-dotenv

# 3) Configura variables de entorno (.env)
copy .env.example .env  # o créalo manualmente
# Edita DB_NAME, DB_USER, DB_PASSWORD, etc.

# 4) Carga la BD y los SPs
mysql -u <user> -p < catalogo.sql

# 5) Ejecuta el servidor
python manage.py runserver 8000
```

Para probar con **Thunder Client (VS Code)** importa la colección y entorno ya preparados (ver sección **🧪 Pruebas con Thunder Client**).

---

## ✅ Requisitos

- **Python 3.10 – 3.12**
- **MySQL 5.7+ o 8.0+** (probado con 8.0)
- **Compiladores para `mysqlclient` si usas Windows** (Visual C++ Build Tools)
- **pip** y **virtualenv**
- (Opcional) VS Code + extensión **Thunder Client**

---

## 🧱 Arquitectura rápida

- **Django 4.2 + DRF (APIViews)**.
- Sin `ModelSerializer`/`QuerySet`. Validaciones con `serializers.Serializer`.
- Acceso a datos vía `django.db.connection.cursor().callproc(...)`.
- Entidades: `producto`, `marca`, `categoria`.
- **Many‑to‑many**: `producto_categoria` (producto ↔ categoria).
- Respuestas JSON estándar: `{ "success": true|false, "data": ..., "error": ... }`.

---

## 🗃️ Base de datos

El script completo de **DDL + SPs** está en `catalogo.sql` (incluido en este repo). Crea la BD `catalogo`, tablas y procedimientos:

- `sp_producto_crear(...)`
- `sp_producto_actualizar(...)`
- `sp_producto_borrar(id)`
- `sp_producto_por_id(id)`
- `sp_producto_listar()` (ordenado del más reciente al más antiguo)

> **Compatibilidad 5.7/8.0**: se evita `JSON_TABLE` y `JSON_ARRAYAGG`. Se usa bucle `WHILE` + `JSON_EXTRACT` y `GROUP_CONCAT` para armar JSON como `VARCHAR` (el backend ya lo parsea).

Para cargarlo:

```bash
mysql -u root -p < catalogo.sql
```

> Crea usuario si lo necesitas:
>
> ```sql
> CREATE USER 'appuser'@'%' IDENTIFIED BY 'app_pass';
> GRANT ALL PRIVILEGES ON catalogo.* TO 'appuser'@'%';
> FLUSH PRIVILEGES;
> ```

---

## 🔧 Configuración (.env)

Crea un archivo `.env` en la raíz del proyecto:

```
DB_NAME=catalogo
DB_USER=root
DB_PASSWORD=tu_password
DB_HOST=127.0.0.1
DB_PORT=3306
```

`settings.py` usa `python-dotenv` para cargar estas variables.

---

## 📥 Instalación

```bash
python -m venv venv
# Windows: venv\Scripts\activate
# Linux/Mac: source venv/bin/activate

pip install -r requirements.txt
# Si no tienes requirements.txt:
# pip install "Django==4.2.*" djangorestframework mysqlclient python-dotenv

# (Opcional) Migraciones mínimas de Django si agregas apps con modelos:
python manage.py migrate
```

> **Notas `mysqlclient`**  
> - Windows: instala **Visual C++ Build Tools**.  
> - macOS (Homebrew): `brew install mysql` o `brew install mysql-client` y exporta rutas si es necesario.  
> - Linux: instala cabeceras (`libmysqlclient-dev`/`default-libmysqlclient-dev`).

---

## ▶️ Ejecutar

```bash
python manage.py runserver 8000
# Servirá en http://127.0.0.1:8000
```

---

## 🔗 Endpoints

Base: `http://127.0.0.1:8000/api`

| Método | Ruta                       | Descripción                        |
|-------:|----------------------------|------------------------------------|
| GET    | `/productos/`              | Listar (más recientes primero)     |
| POST   | `/productos/`              | Crear producto + categorías (JSON) |
| GET    | `/productos/{id}/`         | Obtener por ID                     |
| PUT    | `/productos/{id}/`         | Actualizar (reemplaza categorías)  |
| DELETE | `/productos/{id}/`         | Borrar (hard delete)               |

### Cuerpo de ejemplo – **Crear**

```json
{
  "sku": "ABC-001",
  "nombre": "Mouse óptico",
  "descripcion": "1200 dpi",
  "precio": 45000.00,
  "stock": 20,
  "imagen_url": "https://example.com/mouse.jpg",
  "marca_id": 1,
  "categoria_ids": [1, 2]
}
```

### Cuerpo de ejemplo – **Actualizar**

```json
{
  "sku": "ABC-001",
  "nombre": "Mouse óptico PRO",
  "descripcion": "1600 dpi",
  "precio": 52000.00,
  "stock": 25,
  "imagen_url": "https://example.com/mouse-pro.jpg",
  "marca_id": 1,
  "categoria_ids": [2]
}
```

### Respuesta típica – **GET por ID**
```json
{
  "success": true,
  "data": {
    "id": 1,
    "sku": "ABC-001",
    "nombre": "Mouse óptico PRO",
    "descripcion": "1600 dpi",
    "precio": "52000.00",
    "stock": 25,
    "imagen_url": "https://example.com/mouse-pro.jpg",
    "marca_id": 1,
    "marca_nombre": "Genérica",
    "created_at": "2025-09-30 10:10:10",
    "updated_at": "2025-09-30 10:12:34",
    "categorias": [
      {"id": 2, "nombre": "Hogar"}
    ]
  }
}
```

---

## 🧪 Pruebas con Thunder Client (VS Code)

1) Abre VS Code → **Thunder Client** → **Collections** → **Import**.  
2) Importa la colección y entorno incluidos en este repositorio:
   - **Colección**: `tienda_thunderclient_collection.json`  
   - **Entorno**: `tienda_thunderclient_environment.json`  
3) Selecciona el entorno **Tienda Local** (trae `baseUrl = http://127.0.0.1:8000`).  
4) Ejecuta en orden:
   - **Productos – Listar**
   - **Productos – Crear** → copia el `id` del response.
   - En el **Entorno**, asigna la variable `producto_id` con ese valor.
   - **Productos – Obtener por ID**
   - **Productos – Actualizar**
   - **Productos – Borrar**
   - **Validación precio <= 0 (debe fallar)** → espera **400**.

> Thunder Client no define variables desde tests automáticamente (a diferencia de Postman), por eso el `producto_id` se establece **manualmente**.

**Archivos listos para importar (si no están en tu repo, puedes descargarlos aquí):**  
- Colección Thunder: [`tienda_thunderclient_collection.json`](sandbox:/mnt/data/tienda_thunderclient_collection.json)  
- Entorno Thunder: [`tienda_thunderclient_environment.json`](sandbox:/mnt/data/tienda_thunderclient_environment.json)

---

## (Opcional) Pruebas con Postman

- Colección: [`tienda.postman_collection.json`](sandbox:/mnt/data/tienda.postman_collection.json)  
- Entorno: [`tienda.postman_environment.json`](sandbox:/mnt/data/tienda.postman_environment.json)

Importa ambos, selecciona el entorno **Tienda Local** y ejecuta las requests en orden (la colección ya guarda `producto_id` desde los tests del request **Crear**).

---

## 📁 Estructura del proyecto

```
tienda/
  tienda/
    settings.py
    urls.py
  home/
    serializers.py
    views.py
    urls.py
catalogo.sql
.env.example
requirements.txt
```

`views.py` usa `cursor.callproc('sp_producto_*', ...)` y serializadores sin modelos.

---

## 🧰 Dependencias (requirements.txt sugerido)

```
Django==4.2.*
djangorestframework==3.15.*
mysqlclient
python-dotenv
```

> Ajusta versiones según tu entorno. `mysqlclient` requiere cabeceras/bibliotecas de MySQL.

---

## 🛠️ Solución de problemas

- **`django.db.utils.OperationalError: (1045, "Access denied...")`**  
  Verifica usuario/clave/host/privilegios en MySQL.

- **`django.db.utils.OperationalError: (2003, "Can't connect...")`**  
  MySQL no está levantado o `DB_HOST/PORT` incorrectos.

- **`pip install mysqlclient` falla**  
  Instala dependencias del sistema (Windows: Build Tools; macOS/Linux: headers de MySQL).

- **Error 500 al crear/actualizar**  
  Puede ser `SIGNAL` de los SP (precio <= 0 o stock < 0). Revisa el log del servidor.

- **JSON de categorías**  
  El backend parsea el campo `categorias` del SP incluso si viene como `VARCHAR`. No requiere cambios.

---

## 🧭 Roadmap (ideas opcionales)

- Paginación y filtros en `sp_producto_listar` (por `sku`, `nombre`, `marca`, `categoria`, rango de precios).
- Endpoints de lectura para `marca` y `categoria` (popular combos).
- Autenticación (Token/JWT) y CORS.
- Soft‑delete y auditoría.

---

## 📄 Licencia

MIT (ajústala si tu proyecto requiere otra).

---

Hecho con ♥ para cursos y proyectos de Ingeniería de Software.

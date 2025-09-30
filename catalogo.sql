
-- =========================
-- MySQL 5.7+ / 8.0 compatible
-- =========================
CREATE DATABASE IF NOT EXISTS catalogo CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE catalogo;

-- MARCA
CREATE TABLE IF NOT EXISTS marca (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(120) NOT NULL UNIQUE,
  descripcion VARCHAR(255),
  estado TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- CATEGORIA
CREATE TABLE IF NOT EXISTS categoria (
  id INT AUTO_INCREMENT PRIMARY KEY,
  nombre VARCHAR(120) NOT NULL UNIQUE,
  descripcion VARCHAR(255),
  estado TINYINT(1) NOT NULL DEFAULT 1,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- PRODUCTO
CREATE TABLE IF NOT EXISTS producto (
  id INT AUTO_INCREMENT PRIMARY KEY,
  sku VARCHAR(64) NOT NULL UNIQUE,
  nombre VARCHAR(200) NOT NULL,
  descripcion TEXT,
  precio DECIMAL(10,2) NOT NULL,
  stock INT UNSIGNED NOT NULL DEFAULT 0,
  imagen_url VARCHAR(500) NULL,
  marca_id INT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_producto_marca FOREIGN KEY (marca_id) REFERENCES marca(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- MANY-TO-MANY producto <-> categoria
CREATE TABLE IF NOT EXISTS producto_categoria (
  producto_id INT NOT NULL,
  categoria_id INT NOT NULL,
  PRIMARY KEY (producto_id, categoria_id),
  CONSTRAINT fk_pc_producto FOREIGN KEY (producto_id) REFERENCES producto(id) ON DELETE CASCADE,
  CONSTRAINT fk_pc_categoria FOREIGN KEY (categoria_id) REFERENCES categoria(id) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =========================
-- Stored Procedures (CRUD)
-- =========================
DELIMITER $$

-- Crear producto con categorías (p_categoria_ids = JSON array [1,2,3])
DROP PROCEDURE IF EXISTS sp_producto_crear $$
CREATE PROCEDURE sp_producto_crear(
  IN p_sku VARCHAR(64),
  IN p_nombre VARCHAR(200),
  IN p_descripcion TEXT,
  IN p_precio DECIMAL(10,2),
  IN p_stock INT,
  IN p_imagen_url VARCHAR(500),
  IN p_marca_id INT,
  IN p_categoria_ids JSON
)
BEGIN
  DECLARE v_new_id INT;
  DECLARE v_len INT DEFAULT 0;
  DECLARE i INT DEFAULT 0;
  DECLARE v_cat_id INT;

  -- Validaciones
  IF p_precio IS NULL OR p_precio <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio debe ser mayor que 0.';
  END IF;
  IF p_stock IS NULL OR p_stock < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El stock no puede ser negativo.';
  END IF;

  START TRANSACTION;

  INSERT INTO producto (sku, nombre, descripcion, precio, stock, imagen_url, marca_id)
  VALUES (p_sku, p_nombre, p_descripcion, p_precio, p_stock, p_imagen_url, p_marca_id);

  SET v_new_id = LAST_INSERT_ID();

  -- Insertar categorías desde JSON array manualmente (sin JSON_TABLE)
  IF p_categoria_ids IS NOT NULL THEN
    SET v_len = JSON_LENGTH(p_categoria_ids);
    SET i = 0;
    WHILE i < v_len DO
      SET v_cat_id = CAST(JSON_UNQUOTE(JSON_EXTRACT(p_categoria_ids, CONCAT('$[', i, ']'))) AS UNSIGNED);
      IF v_cat_id IS NOT NULL THEN
        INSERT INTO producto_categoria (producto_id, categoria_id) VALUES (v_new_id, v_cat_id);
      END IF;
      SET i = i + 1;
    END WHILE;
  END IF;

  COMMIT;

  SELECT v_new_id AS id_creado;
END $$


-- Actualizar producto (reemplaza categorías por las del JSON)
DROP PROCEDURE IF EXISTS sp_producto_actualizar $$
CREATE PROCEDURE sp_producto_actualizar(
  IN p_id INT,
  IN p_sku VARCHAR(64),
  IN p_nombre VARCHAR(200),
  IN p_descripcion TEXT,
  IN p_precio DECIMAL(10,2),
  IN p_stock INT,
  IN p_imagen_url VARCHAR(500),
  IN p_marca_id INT,
  IN p_categoria_ids JSON
)
BEGIN
  DECLARE v_len INT DEFAULT 0;
  DECLARE i INT DEFAULT 0;
  DECLARE v_cat_id INT;

  IF p_precio IS NULL OR p_precio <= 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El precio debe ser mayor que 0.';
  END IF;
  IF p_stock IS NULL OR p_stock < 0 THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El stock no puede ser negativo.';
  END IF;

  START TRANSACTION;

  UPDATE producto
     SET sku = p_sku,
         nombre = p_nombre,
         descripcion = p_descripcion,
         precio = p_precio,
         stock = p_stock,
         imagen_url = p_imagen_url,
         marca_id = p_marca_id
   WHERE id = p_id;

  DELETE FROM producto_categoria WHERE producto_id = p_id;

  IF p_categoria_ids IS NOT NULL THEN
    SET v_len = JSON_LENGTH(p_categoria_ids);
    SET i = 0;
    WHILE i < v_len DO
      SET v_cat_id = CAST(JSON_UNQUOTE(JSON_EXTRACT(p_categoria_ids, CONCAT('$[', i, ']'))) AS UNSIGNED);
      IF v_cat_id IS NOT NULL THEN
        INSERT INTO producto_categoria (producto_id, categoria_id) VALUES (p_id, v_cat_id);
      END IF;
      SET i = i + 1;
    END WHILE;
  END IF;

  COMMIT;

  SELECT p_id AS id_actualizado;
END $$


-- Borrar producto (hard delete)
DROP PROCEDURE IF EXISTS sp_producto_borrar $$
CREATE PROCEDURE sp_producto_borrar(IN p_id INT)
BEGIN
  START TRANSACTION;
  DELETE FROM producto_categoria WHERE producto_id = p_id;
  DELETE FROM producto WHERE id = p_id;
  COMMIT;
  SELECT p_id AS id_borrado;
END $$


-- Construir JSON en 5.7: usar GROUP_CONCAT + JSON_QUOTE
DROP PROCEDURE IF EXISTS sp_producto_por_id $$
CREATE PROCEDURE sp_producto_por_id(IN p_id INT)
BEGIN
  SET SESSION group_concat_max_len = 8192;

  SELECT 
    pr.id, pr.sku, pr.nombre, pr.descripcion, pr.precio, pr.stock, pr.imagen_url,
    pr.marca_id, m.nombre AS marca_nombre,
    pr.created_at, pr.updated_at,
    (
      SELECT CONCAT(
               '[',
               IFNULL(
                 GROUP_CONCAT(
                   CONCAT(
                     '{"id":', c.id, ',"nombre":', JSON_QUOTE(c.nombre), '}'
                   ) SEPARATOR ','
                 ),
                 ''
               ),
               ']'
             )
      FROM producto_categoria pc 
      JOIN categoria c ON c.id = pc.categoria_id
      WHERE pc.producto_id = pr.id
    ) AS categorias
  FROM producto pr
  LEFT JOIN marca m ON m.id = pr.marca_id
  WHERE pr.id = p_id;
END $$


DROP PROCEDURE IF EXISTS sp_producto_listar $$
CREATE PROCEDURE sp_producto_listar()
BEGIN
  SET SESSION group_concat_max_len = 8192;

  SELECT 
    pr.id, pr.sku, pr.nombre, pr.descripcion, pr.precio, pr.stock, pr.imagen_url,
    pr.marca_id, m.nombre AS marca_nombre,
    pr.created_at, pr.updated_at,
    (
      SELECT CONCAT(
               '[',
               IFNULL(
                 GROUP_CONCAT(
                   CONCAT(
                     '{"id":', c.id, ',"nombre":', JSON_QUOTE(c.nombre), '}'
                   ) SEPARATOR ','
                 ),
                 ''
               ),
               ']'
             )
      FROM producto_categoria pc 
      JOIN categoria c ON c.id = pc.categoria_id
      WHERE pc.producto_id = pr.id
    ) AS categorias
  FROM producto pr
  LEFT JOIN marca m ON m.id = pr.marca_id
  ORDER BY pr.created_at DESC, pr.id DESC;
END $$

DELIMITER ;

-- Datos de ejemplo opcionales
INSERT IGNORE INTO marca (id, nombre) VALUES (1,'Genérica');
INSERT IGNORE INTO categoria (id, nombre) VALUES (1,'Tecnología'),(2,'Hogar');

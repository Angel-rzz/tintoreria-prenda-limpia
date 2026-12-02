-- Crear usuario
CREATE USER IF NOT EXISTS 'user_pl'@'localhost' IDENTIFIED BY 'Adm1n_S3gur0!';

-- Permisos para consultar vistas y ejecutar procedimientos/funciones de esta BD
GRANT SELECT, INSERT, UPDATE, DELETE ON prenda_limpia.* TO 'user_pl'@'localhost';
GRANT EXECUTE ON prenda_limpia.* TO 'user_pl'@'localhost';

FLUSH PRIVILEGES;



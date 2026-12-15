/LIMPIEZA DE DATOS
VERIFICACIÓN Y ESTANDARIZACIÓN DE TIPOS DE DATOS (NUMERIC)
Justificación: Garantizar precisión decimal exacta en montos financieros/

ALTER TABLE products
ALTER COLUMN unit_price TYPE NUMERIC(10,2);

ALTER TABLE order_details
ALTER COLUMN unit_price TYPE NUMERIC(10,2),
ALTER COLUMN discount TYPE NUMERIC(4,2);

--AUDITORÍA DE VALORES NULOS (NULL) EN COLUMNAS CRÍTICAS

SELECT 'customers' AS tabla,
COUNT() AS total_filas,
COUNT() - COUNT(company_name) AS nulos_empresa,
COUNT() - COUNT(region) AS nulos_region,
COUNT() - COUNT(postal_code) AS nulos_codigo_postal,
COUNT() - COUNT(country) AS nulos_pais
FROM customers
UNION ALL
SELECT 'orders',
COUNT(),
COUNT() - COUNT(customer_id),
COUNT() - COUNT(order_date),
COUNT() - COUNT(shipped_date),
COUNT() - COUNT(freight)
FROM orders
UNION ALL
SELECT 'order_details',
COUNT(),
COUNT() - COUNT(order_id),
COUNT() - COUNT(product_id),
COUNT() - COUNT(unit_price),
COUNT() - COUNT(quantity)
FROM order_details
UNION ALL
SELECT 'products',
COUNT(),
COUNT() - COUNT(product_name),
COUNT() - COUNT(category_id),
COUNT() - COUNT(unit_price),
COUNT() - COUNT(units_in_stock)
FROM products
UNION ALL
SELECT 'categories',
COUNT(),
COUNT() - COUNT(category_name),
COUNT(*) - COUNT(description),
0,
0
FROM categories;

/*
CONSULTA 1: Top 10 clientes por gasto total (Concentración de ingresos)
Por qué: Identificar las cuentas clave que sostienen la facturación y su país
de origen para diseñar un programa de fidelización VIP.
*/
SELECT
clientes.customer_id AS id_cliente,
clientes.company_name AS empresa,
clientes.country AS pais,
-- Usamos DISTINCT para evitar contar múltiples veces un mismo pedido al unir con detalle
COUNT(DISTINCT pedidos.order_id) AS cantidad_pedidos,
-- Aplicamos COALESCE en precio, cantidad y descuento para evitar que un
-- valor NULL futuro invalide el cálculo financiero de toda la fila
ROUND(
SUM(
COALESCE(detalle.unit_price, 0) * COALESCE(detalle.quantity, 0) * (1 - COALESCE(detalle.discount, 0))
)::NUMERIC,
2
) AS gasto_total_neto
FROM customers AS clientes
INNER JOIN orders AS pedidos
ON clientes.customer_id = pedidos.customer_id
INNER JOIN order_details AS detalle
ON pedidos.order_id = detalle.order_id
GROUP BY
clientes.customer_id,
clientes.company_name,
clientes.country
ORDER BY gasto_total_neto DESC
LIMIT 5;

/*
CONSULTA 2: Ventas totales por mes (Estacionalidad y tendencia de ingresos)
Por qué: Detectar picos de demanda y meses de caída comercial para planificar
compras a proveedores y lanzar promociones en temporada baja.
*/

SELECT
-- Truncamos al primer día de cada mes y casteamos a DATE para mantener la línea
-- temporal real sin mezclar los mismos meses de años diferentes
DATE_TRUNC('month', pedidos.order_date)::DATE AS mes,
COUNT(DISTINCT pedidos.order_id) AS total_pedidos,
SUM(COALESCE(detalle.quantity, 0)) AS unidades_vendidas,
ROUND(
SUM(
COALESCE(detalle.unit_price, 0) * COALESCE(detalle.quantity, 0) * (1 - COALESCE(detalle.discount, 0))
)::NUMERIC,
2
) AS ventas_totales_netas
FROM orders AS pedidos
INNER JOIN order_details AS detalle
ON pedidos.order_id = detalle.order_id
-- Filtramos cualquier orden sin fecha válida para proteger la serie cronológica
WHERE pedidos.order_date IS NOT NULL
GROUP BY
DATE_TRUNC('month', pedidos.order_date)::DATE
ORDER BY mes ASC;

/*
CONSULTA 3: Los 5 productos menos vendidos (Depuración de catálogo)
Por qué: Detectar artículos de baja rotación que inmovilizan capital y espacio
de almacenamiento para evaluar su liquidación o baja definitiva.
*/

SELECT
productos.product_id AS id_producto,
productos.product_name AS producto,
categorias.category_name AS categoria,
-- Traducimos la bandera numérica (0/1) a un estado operativo claro para negocio
CASE
WHEN productos.discontinued = 1 THEN 'Discontinuado'
ELSE 'Activo'
END AS estado_catalogo,
-- COALESCE asegura que un producto sin ventas (NULL en el LEFT JOIN) muestre 0
COALESCE(SUM(detalle.quantity), 0) AS total_unidades_vendidas,
ROUND(
COALESCE(
SUM(COALESCE(detalle.unit_price, 0) * COALESCE(detalle.quantity, 0) * (1 - COALESCE(detalle.discount, 0))),
0
)::NUMERIC,
2
) AS ingresos_generados
FROM products AS productos
INNER JOIN categories AS categorias
ON productos.category_id = categorias.category_id
-- Usamos LEFT JOIN desde products para no excluir artículos del catálogo con 0 ventas
LEFT JOIN order_details AS detalle
ON productos.product_id = detalle.product_id
GROUP BY
productos.product_id,
productos.product_name,
categorias.category_name,
productos.discontinued
ORDER BY
total_unidades_vendidas ASC,
ingresos_generados ASC
LIMIT 5;

/*
CONSULTA 4: Top 3 productos por categoría usando RANK()
Por qué: Aislar el podio de productos líderes dentro de cada familia comercial
para usarlos como producto gancho en campañas y asegurar stock prioritario.
*/

-- Paso 1: Agregamos ventas netas y unidades por categoría y producto mediante una CTE
WITH ventas_por_producto AS (
SELECT
categorias.category_name AS categoria,
productos.product_name AS producto,
COUNT(DISTINCT detalle.order_id) AS cantidad_pedidos,
SUM(COALESCE(detalle.quantity, 0)) AS unidades_vendidas,
ROUND(
SUM(
COALESCE(detalle.unit_price, 0) * COALESCE(detalle.quantity, 0) * (1 - COALESCE(detalle.discount, 0))
)::NUMERIC,
2
) AS ingresos_netos
FROM categories AS categorias
INNER JOIN products AS productos
ON categorias.category_id = productos.category_id
INNER JOIN order_details AS detalle
ON productos.product_id = detalle.product_id
GROUP BY
categorias.category_name,
productos.product_name
),
-- Paso 2: Calculamos el ranking particionando por cada categoría de forma independiente
ranking_categorias AS (
SELECT
categoria,
RANK() OVER (
PARTITION BY categoria
ORDER BY ingresos_netos DESC
) AS ranking_en_categoria,
producto,
cantidad_pedidos,
unidades_vendidas,
ingresos_netos
FROM ventas_por_producto
)
-- Paso 3: Filtramos únicamente los 3 primeros puestos de cada rubro
SELECT
categoria,
ranking_en_categoria,
producto,
cantidad_pedidos,
unidades_vendidas,
ingresos_netos
FROM ranking_categorias
WHERE ranking_en_categoria <= 3
ORDER BY
categoria ASC,
ranking_en_categoria ASC;

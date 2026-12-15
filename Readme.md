# Northwind Traders

## Contexto y Problema de Negocio
**Northwind Traders**, una empresa dedicada a la importación y exportación de alimentos gourmet, busca optimizar su estrategia comercial y de inventario para el próximo trimestre. Actualmente, la compañía asigna sus recursos de marketing y compras de manera uniforme, sin visibilidad clara sobre qué cuentas sostienen la facturación ni qué productos inmovilizan capital sin rotar.
La base de datos no es de elaboración propia, fue extraida de internet.

**Objetivo del proyecto:**  
Transformar los datos transaccionales de la empresa en información accionable mediante PostgreSQL para responder cuatro preguntas clave de negocio:
1. **Concentración de ingresos:** ¿Quiénes son los 5 clientes más rentables y dónde se ubican?
2. **Estacionalidad:** ¿Cómo evolucionan las ventas mensuales y en qué períodos ocurren picos o caídas de demanda?
3. **Depuración de catálogo:** ¿Cuáles son los 5 productos con menor rotación y cuál es su estado actual en el sistema?
4. **Liderazgo por rubro:** ¿Qué productos lideran el ranking de facturación dentro de cada categoría?


---

##  Arquitectura del Dataset y Modelo Relacional
Para este análisis no utilizaremos todas las tablas de la base de datos, sino 5 tablas específicas, compuesto por:

* `customers`: Datos maestros y ubicación geográfica de los clientes.
* `orders`: Cabecera de los pedidos realizados y fechas de operación.
* `order_details`: Desglose transaccional por línea de producto (precios unitarios, cantidades y descuentos aplicados).
* `products`: Catálogo de artículos, precios de lista y estado de continuidad.
* `categories`: Clasificación de los productos por familia comercial.

_**Diagrama Entidad-Relación. (Con todas las tablas)**_
<img width="1024" height="786" alt="image" src="https://github.com/user-attachments/assets/59c9dd7c-37d0-4280-b655-38b99b3194a3" />

---

## Limpieza y Calidad de Datos
Antes de ejecutar las consultas analíticas, se realizó una auditoría de integridad sobre las 5 tablas (`estructura.sql`):

* **Auditoría de valores nulos (`NULL`):** Se verificó que las columnas críticas de negocio (`unit_price`, `quantity`, `discount` y `order_date`) no contienen valores faltantes en la carga inicial. Los únicos nulos detectados corresponden a campos secundarios (`customers.region` y `customers.postal_code`) y a pedidos aún pendientes de despacho (`orders.shipped_date`).
* **Utilizacion de `COALESCE` para futuras cargas:** Para garantizar la estabilidad del modelo ante futuras cargas de datos incompletas, se implementó `COALESCE(..., 0)` sobre `unit_price`, `quantity` y `discount` dentro de todas las fórmulas de facturación neta (`unit_price * quantity * (1 - discount)`), evitando que un valor nulo anule el cálculo de toda una fila. Asimismo, se utilizó `LEFT JOIN` + `COALESCE` en el análisis de productos para asegurar la detección de artículos con cero ventas.
* **Validación de tipos de datos:** Se estandarizaron las columnas monetarias a `NUMERIC` (para precisión decimal exacta en cálculos financieros).

---

## Hallazgos Clave y Recomendaciones de Negocio

### Concentración de Ingresos (Top 10 Clientes)
 * **Por qué:** Identificar las cuentas clave que sostienen la facturación y su país de origen para diseñar un programa de fidelización VIP.
* **Hallazgo:** Los 10 clientes principales representan un total acumulado de **$570.145**, liderados por **QUICK-Stop** de **Alemania** con **$110.277,31** en **28** pedidos.
* **Interpretación:** Existe una fuerte concentración de ingresos en cuentas corporativas clave de Europa y Norteamérica.
* **Acción recomendada:** Implementar un programa de fidelización VIP (descuentos por volumen o atención prioritaria) para blindar la retención de estas 10 cuentas.

### Estacionalidad y Evolución Mensual
**Por qué:** Detectar picos de demanda y meses de caída comercial para planificar compras a proveedores y lanzar promociones en temporada baja.
* **Hallazgo:** El mes de mayor facturación histórica fue **Abril de 1998** con **$123.798,68**, mientras que el período de menor actividad comercial se registró en **Agosto de 1996** con **$25.485,28**.
* **Interpretación:** Las ventas muestran una tendencia de crecimiento sostenido hacia el primer trimestre de 1998, impulsada por un aumento en el volumen de unidades por pedido.
* **Acción recomendada:** Anticipar las órdenes de compra a proveedores 45 días antes de los meses pico para evitar quiebres de stock y diseñar promociones de impulso para los meses de baja demanda.

### Depuración de Catálogo (5 Productos Menos Vendidos)
**Por qué:** Detectar artículos de baja rotación que inmovilizan capital y espacio de almacenamiento para evaluar su liquidación o baja definitiva.
* **Hallazgo:** Los artículos con menor rotación son **Mishi Kobe Niku** con (**95** unidades), **Genen Shouyu** con (**122** unidades),**Gravad lax** con (**125** unidades), Chocolade con (**138** unidades) y Laughing Lumberjack Lager con (**184** unidades).
* **Interpretación:** De estos cinco artículos,uno ya figura como *Discontinuado* en el sistema, mientras que cuatro siguen *Activos* ocupando espacio de inventario sin generar retorno significativo.
* **Acción recomendada:** Lanzar una campaña de liquidación con descuento agresivo para agotar el stock remanente de los productos activos de baja rotación y liberar capital de trabajo.

###  Liderazgo por Categoría (Ranking con `RANK()`)
**Por qué:** Aislar el podio de productos líderes dentro de cada familia comercial  para usarlos como producto gancho en campañas y asegurar stock prioritario.
* **Hallazgo:** Al segmentar el rendimiento por familia de productos, se observa que cada categoría tiene un claro producto "estrella" que tracciona los ingresos del rubro (por ejemplo, **Côte de Blaye** en *Beverages* con **$141.396,74** y **Raclette Courdavault** en *Dairy Products* con **$71.155,7**).
* **Acción recomendada:** Utilizar el producto número 1 de cada categoría como "producto gancho" en campañas comerciales para impulsar la venta cruzada de artículos secundarios del mismo rubro.



## Estructura del Repositorio
Para correr el proyecto, necesitamos ejecutar primero el archivo 'estructura.sql' en dbeaver, y una vez realizado podremos ejecutar el archivo 'analisis.sql' con las consultas.

```text
├── estructura.sql   # Scripts de creación de tablas e insercion de datos.
├── analisis.sql     # Limpieza de tipos de datos, auditoría de nulos y consultas exploratorias comentadas (JOINs, GROUP BY, CTEs, COALESCE y RANK)
└── README.md    # Documentación del caso de negocio, metodología e interpretación de resultados.


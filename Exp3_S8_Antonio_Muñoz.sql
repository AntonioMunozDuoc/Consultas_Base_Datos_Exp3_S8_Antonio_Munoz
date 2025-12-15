-- ==========================================
-- USUARIO ADMIN
-- ==========================================

-- ==========================================
-- CASO 1:
-- ==========================================

-- ==========================================
-- CREACIÓN DE USUARIOS
-- ==========================================

CREATE USER PRY2205_USER1
IDENTIFIED BY "PRY2205.user1"
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON DATA;

CREATE USER PRY2205_USER2
IDENTIFIED BY "PRY2205.user2"
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON DATA;

-- ==========================================
-- PRIVILEGIOS BÁSICOS
-- ==========================================

GRANT CREATE SESSION TO PRY2205_USER1;
GRANT CREATE SESSION TO PRY2205_USER2;


-- ==========================================
-- CREACIÓN DE ROLES
-- ==========================================

CREATE ROLE PRY2205_ROL_D;
CREATE ROLE PRY2205_ROL_P;


-- ==========================================
-- PRIVILEGIOS DE ROLES
-- ==========================================

-- USER1
GRANT CREATE TABLE TO PRY2205_ROL_D;
GRANT CREATE VIEW TO PRY2205_ROL_D;
GRANT CREATE SYNONYM TO PRY2205_ROL_D;
GRANT CREATE PUBLIC SYNONYM TO PRY2205_ROL_D;

-- USER2
GRANT CREATE TABLE TO PRY2205_ROL_P;
GRANT CREATE SEQUENCE TO PRY2205_ROL_P;
GRANT CREATE TRIGGER TO PRY2205_ROL_P;

-- ==========================================
-- ASIGNACIÓN DE ROLES
-- ==========================================

GRANT PRY2205_ROL_D TO PRY2205_USER1;
GRANT PRY2205_ROL_P TO PRY2205_USER2;


-- =========================================================================================================
-- =========================================================================================================

-- ==========================================
-- PRY_2205_USER1
-- ==========================================

-- ==========================================
-- CASO 1:
-- ==========================================


-- ==========================================
-- CREACIÓN DE SINÓNIMOS PÚBLICOS
-- ==========================================

CREATE PUBLIC SYNONYM LIBRO_S          FOR PRY2205_USER1.LIBRO;
CREATE PUBLIC SYNONYM PRESTAMO_S       FOR PRY2205_USER1.PRESTAMO;
CREATE PUBLIC SYNONYM ALUMNO_S         FOR PRY2205_USER1.ALUMNO;
CREATE PUBLIC SYNONYM CARRERA_S        FOR PRY2205_USER1.CARRERA;
CREATE PUBLIC SYNONYM EMPLEADO_S       FOR PRY2205_USER1.EMPLEADO;
CREATE PUBLIC SYNONYM EJEMPLAR_S       FOR PRY2205_USER1.EJEMPLAR;
CREATE PUBLIC SYNONYM EDITORIAL_S      FOR PRY2205_USER1.EDITORIAL;
CREATE PUBLIC SYNONYM REBAJA_MULTA_S   FOR PRY2205_USER1.REBAJA_MULTA;

-- ==========================================
-- PERMISOS DE LECTURA PARA USER2
-- (principio de menor privilegio)
-- ==========================================

GRANT SELECT ON LIBRO TO PRY2205_ROL_P;
GRANT SELECT ON PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON ALUMNO TO PRY2205_ROL_P;
GRANT SELECT ON CARRERA TO PRY2205_ROL_P;
GRANT SELECT ON EMPLEADO TO PRY2205_ROL_P;
GRANT SELECT ON EJEMPLAR TO PRY2205_ROL_P;
GRANT SELECT ON REBAJA_MULTA TO PRY2205_ROL_P;



-- ==========================================
-- CASO 3.1:
-- ==========================================


-- ==========================================
-- CREACION DE VISTA DETALLE MULTAS
-- ==========================================
CREATE OR REPLACE VIEW VW_DETALLE_MULTAS AS
SELECT 
    -- Identificador del préstamo
    P.PRESTAMOID AS ID_PRESTAMO,
    
    -- Nombre completo del alumno (apellidos + nombre)
    (A.NOMBRE || ' ' ||  A.APATERNO) AS NOMBRE_ALUMNO,
    
    -- Nombre de la carrera
    C.DESCRIPCION AS NOMBRE_CARRERA,
    
    -- Código del libro prestado
    L.LIBROID AS ID_LIBRO,
    
    -- Precio del libro en formato $123.123.123
    LPAD(TO_CHAR(ROUND(L.PRECIO,0),'FM$999G999G999'),13,' ') AS VALOR_LIBRO,
    
    -- Fecha que debió ser devuelto el libro
    P.FECHA_TERMINO AS FECHA_TERMINO,
    
    -- Fecha en que efectivamente se entregó
    P.FECHA_ENTREGA AS FECHA_ENTREGA,
    
    -- Cálculo de días de atraso
    (P.FECHA_ENTREGA - P.FECHA_TERMINO) AS DIAS_ATRASO,
    
    -- Cálculo de la multa antes de rebaja, redondeada y formato monetario
    LPAD(TO_CHAR(ROUND((P.FECHA_ENTREGA - P.FECHA_TERMINO) * 0.03 * L.PRECIO,0),'FM$999G999G999'),13,' ') AS VALOR_MULTA,
    
    -- Porcentaje de rebaja aplicada según carrera (decimal)
    CASE C.CARRERAID
        WHEN 180 THEN 0.06
        WHEN 320 THEN 0.07
        WHEN 160 THEN 0.04
        WHEN 220 THEN 0.02
        ELSE 0
    END AS PORCENTAJE_REBAJA_MULTA,
    
    -- Valor de la multa aplicando la rebaja, redondeado y formato monetario
    LPAD(
        TO_CHAR(
            ROUND(
                (P.FECHA_ENTREGA - P.FECHA_TERMINO) * 0.03 * L.PRECIO *
                (1 - 
                    CASE C.CARRERAID
                        WHEN 180 THEN 0.06
                        WHEN 320 THEN 0.07
                        WHEN 160 THEN 0.04
                        WHEN 220 THEN 0.02
                        ELSE 0
                    END
                )
            ,0)
        ,'FM$999G999G999')
    ,13,' ') AS VALOR_REBAJADO

FROM 
    PRESTAMO_S P
    INNER JOIN ALUMNO_S A ON P.ALUMNOID = A.ALUMNOID
    INNER JOIN CARRERA_S C ON A.CARRERAID = C.CARRERAID
    INNER JOIN LIBRO_S L ON P.LIBROID = L.LIBROID

WHERE 
    -- Solo incluir préstamos de hace 2 años
    EXTRACT(YEAR FROM P.FECHA_TERMINO) = EXTRACT(YEAR FROM SYSDATE) - 2
    -- Solo incluir préstamos entregados con atraso
    AND P.FECHA_ENTREGA > P.FECHA_TERMINO

-- ==========================================
-- CONSULTA FINAL ORDENADA POR FECHA_ENTREGA
-- ==========================================
ORDER BY 
    P.FECHA_ENTREGA DESC;
    
SELECT * 
FROM VW_DETALLE_MULTAS
ORDER BY FECHA_ENTREGA DESC;



-- =========================================================================================================
-- =========================================================================================================

-- ==========================================
-- PRY_2205_USER2
-- ==========================================

-- ==========================================
-- CASO 2:
-- ==========================================


-- ==========================================
-- LIMPIEZA INICIAL
-- ==========================================
DROP TABLE CONTROL_STOCK_LIBROS CASCADE CONSTRAINTS;
DROP SEQUENCE SEQ_CONTROL_STOCK;

-- ==========================================
-- CREACIÓN DE SECUENCIA
-- ==========================================
CREATE SEQUENCE SEQ_CONTROL_STOCK 
START WITH 1 INCREMENT BY 1 
NOCACHE 
NOCYCLE;

-- ==========================================
-- CREAR TABLA CON DATOS (SIN SECUENCIA)
-- ==========================================
CREATE TABLE CONTROL_STOCK_LIBROS AS
SELECT
    -- ID del libro
    L.LIBROID AS LIBRO_ID,

    -- Nombre del libro
    L.NOMBRE_LIBRO AS NOMBRE_LIBRO,

    -- Total de ejemplares de este libro
    COUNT(E.EJEMPLARID) AS TOTAL_EJEMPLARES,

    -- Total de ejemplares actualmente prestados
    SUM(CASE WHEN P.PRESTAMOID IS NOT NULL THEN 1 ELSE 0 END) AS EN_PRESTAMO,

    -- Ejemplares disponibles (total - prestados)
    COUNT(E.EJEMPLARID) - SUM(CASE WHEN P.PRESTAMOID IS NOT NULL THEN 1 ELSE 0 END) AS DISPONIBLES,

    -- Porcentaje de ejemplares en préstamo respecto al total
    ROUND(
        SUM(CASE WHEN P.PRESTAMOID IS NOT NULL THEN 1 ELSE 0 END)/COUNT(E.EJEMPLARID)*100, 2
    ) AS PORCENTAJE_PRESTAMO,

    -- Indicador de stock crítico ('S' si disponibles > 2, 'N' si <= 2)
    CASE
        WHEN (COUNT(E.EJEMPLARID) - SUM(CASE WHEN P.PRESTAMOID IS NOT NULL THEN 1 ELSE 0 END)) > 2 THEN 'S'
        ELSE 'N'
    END AS STOCK_CRITICO

FROM LIBRO_S L

-- Relación con los ejemplares del libro
LEFT JOIN EJEMPLAR_S E ON L.LIBROID = E.LIBROID

-- Relación con préstamos realizados
LEFT JOIN PRESTAMO_S P ON L.LIBROID = P.LIBROID
    AND E.EJEMPLARID = P.EJEMPLARID
    -- Considerar solo préstamos de los últimos 2 años desde año actual
    AND P.FECHA_INICIO >= ADD_MONTHS(TRUNC(SYSDATE,'YYYY'), -24)
    AND P.FECHA_INICIO <  ADD_MONTHS(TRUNC(SYSDATE,'YYYY'), -12)
    -- Solo préstamos gestionados por empleados 150, 180 y 190
    AND P.EMPLEADOID IN (150,180,190)

-- Agrupamos por libro
GROUP BY L.LIBROID, L.NOMBRE_LIBRO

-- Consideramos solo libros con al menos un ejemplar prestado
HAVING SUM(CASE WHEN P.PRESTAMOID IS NOT NULL THEN 1 ELSE 0 END) > 0

-- Ordenamos por ID de libro
ORDER BY L.LIBROID;


-- ==========================================
-- CONSULTA FINAL ORDENADA POR LIBROID (SIN SECUENCIA)
-- ==========================================
SELECT LIBRO_ID,
       NOMBRE_LIBRO,
       TOTAL_EJEMPLARES,
       EN_PRESTAMO,
       DISPONIBLES,
       PORCENTAJE_PRESTAMO,
       STOCK_CRITICO
FROM CONTROL_STOCK_LIBROS
ORDER BY LIBRO_ID;
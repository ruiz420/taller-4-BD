USE Monedas;
GO

-- 1 Cantidad de países que usan cada moneda --
;WITH ConteoPaises AS(
    SELECT 
        IdMoneda,
        COUNT(*) AS TotalPaises
    FROM Pais
    GROUP BY IdMoneda
),

-- 2 Fecha del último cambio registrado --
UltimoCambio AS(
    SELECT 
        C.IdMoneda,
        C.Fecha AS UltimaFecha,
        C.Cambio AS UltimoCambio
    FROM CambioMoneda C
    WHERE C.Fecha = (
            SELECT MAX(x.Fecha)
            FROM CambioMoneda x
            WHERE x.IdMoneda = C.IdMoneda
        )
),


-- 3 El valor del último cambio --
    UltimoCambioUnico AS (
    SELECT DISTINCT IdMoneda, UltimaFecha, UltimoCambio
    FROM UltimoCambio
    ),

-- 4 El promedio de cambio en los últimos 30 días --

    Promedio30Dias AS (
    SELECT IdMoneda,
        CASE WHEN COUNT(*) > 0
        THEN CAST(SUM(Cambio) AS FLOAT) / COUNT(*)
        ELSE NULL 
        END AS Promedio30Dias
    FROM CambioMoneda
    WHERE Fecha >= '2025-10-16' 
      AND Fecha < '2025-11-15'
    GROUP BY IdMoneda
    ),

-- 5 Clasificación de volatilidad --
    VolatilidadDias AS (
        SELECT 
            IdMoneda,
            CASE 
                WHEN COUNT(*) > 1 
                AND (MAX(Cambio) - MIN(Cambio)) / (SUM(CAST(Cambio AS FLOAT)) / COUNT(*)) < 0.05
                THEN 'Estable'
                ELSE 'Volátil'
            END AS Volatilidad
        FROM CambioMoneda
        WHERE Fecha >= DATEADD(DAY, -30, GETDATE())
          AND Fecha <= GETDATE()
        GROUP BY IdMoneda
    ),


-- Ranking basado en la cantidad de países
RankingUso AS(
    SELECT 
        M.Id AS IdMoneda,
        (SELECT COUNT(*) + 1 
         FROM ConteoPaises C2 
         WHERE C2.TotalPaises > ISNULL(CP.TotalPaises,0)
        ) AS RankU
    FROM Moneda M
    LEFT JOIN ConteoPaises CP ON M.Id = CP.IdMoneda
)

-- Ya listo traigo todo completo
SELECT 
    M.Id,
    M.Moneda,
    M.Sigla,
    ISNULL(CP.TotalPaises,0) AS PaisesUsan,
    UC.UltimaFecha,
    UC.UltimoCambio,
    ROUND(P30.Promedio30Dias,6) AS Promedio30Dias,
    ISNULL(V.Volatilidad,'Estable') AS Volatilidad,
    R.RankU AS RankingUso
FROM Moneda M
LEFT JOIN ConteoPaises CP ON M.Id = CP.IdMoneda
LEFT JOIN UltimoCambio UC ON M.Id = UC.IdMoneda
LEFT JOIN Promedio30Dias P30 ON M.Id = P30.IdMoneda
LEFT JOIN VolatilidadDias V  ON M.Id = V.IdMoneda
LEFT JOIN RankingUso R            ON M.Id = R.IdMoneda
ORDER BY R.RankU, M.Moneda;

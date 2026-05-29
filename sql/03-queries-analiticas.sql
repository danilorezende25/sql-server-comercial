-- ============================================================
-- PROJETO: sql-server-comercial
-- Arquivo: 03-queries-analiticas.sql
-- Descrição: Queries analíticas T-SQL — Window Functions, CTEs e Views
-- ============================================================

USE DashboardComercial;
GO

-- ── 1. FATURAMENTO, RESULTADO E MARGEM POR ANO/MÊS ──────────
-- Replica a lógica principal do Dashboard Comercial Power BI
SELECT
    c.Ano,
    c.Mes,
    c.MesNome,
    SUM(v.Qtde * v.ValorUnit)                                           AS Faturamento,
    SUM(v.Qtde * (v.ValorUnit - v.CustoUnit - v.DespesaUnit
                  - v.ImpostosUnit - v.ComissaoUnit))                   AS Resultado,
    ROUND(
        SUM(v.Qtde * (v.ValorUnit - v.CustoUnit - v.DespesaUnit
                      - v.ImpostosUnit - v.ComissaoUnit))
        / NULLIF(SUM(v.Qtde * v.ValorUnit), 0) * 100
    , 2)                                                                AS Margem_Pct
FROM fVendas v
INNER JOIN dCalendario c ON v.DataPedido = c.IdData
WHERE v.IdStatus = 1
GROUP BY c.Ano, c.Mes, c.MesNome
ORDER BY c.Ano, c.Mes;
GO

-- ── 2. RANKING DE FATURAMENTO POR CIDADE ────────────────────
-- RANK() para classificar cidades por volume de vendas
SELECT
    cl.Cidade,
    cl.Estado,
    RANK() OVER (ORDER BY SUM(v.Qtde * v.ValorUnit) DESC)  AS Ranking,
    SUM(v.Qtde * v.ValorUnit)                              AS Faturamento,
    ROUND(
        SUM(v.Qtde * (v.ValorUnit - v.CustoUnit - v.DespesaUnit
                      - v.ImpostosUnit - v.ComissaoUnit))
        / NULLIF(SUM(v.Qtde * v.ValorUnit), 0) * 100
    , 2)                                                   AS Margem_Pct
FROM fVendas v
INNER JOIN dClientes cl ON v.IdCliente = cl.IdCliente
WHERE v.IdStatus = 1
GROUP BY cl.Cidade, cl.Estado
ORDER BY Ranking;
GO

-- ── 3. YoY — VARIAÇÃO ANO A ANO POR MÊS ────────────────────
-- LAG() para comparar faturamento com o mesmo mês do ano anterior
WITH Mensal AS (
    SELECT
        c.Ano,
        c.Mes,
        c.MesNome,
        SUM(v.Qtde * v.ValorUnit) AS Faturamento
    FROM fVendas v
    INNER JOIN dCalendario c ON v.DataPedido = c.IdData
    WHERE v.IdStatus = 1
    GROUP BY c.Ano, c.Mes, c.MesNome
)
SELECT
    Ano,
    Mes,
    MesNome,
    Faturamento,
    LAG(Faturamento) OVER (PARTITION BY Mes ORDER BY Ano)  AS Faturamento_LY,
    ROUND(
        (Faturamento - LAG(Faturamento) OVER (PARTITION BY Mes ORDER BY Ano))
        / NULLIF(LAG(Faturamento) OVER (PARTITION BY Mes ORDER BY Ano), 0) * 100
    , 2)                                                   AS YoY_Pct
FROM Mensal
ORDER BY Ano, Mes;
GO

-- ── 4. PARTICIPAÇÃO DE CADA VENDEDOR NO FATURAMENTO TOTAL ───
-- CTE para calcular o total geral e dividir por vendedor
WITH TotalGeral AS (
    SELECT SUM(Qtde * ValorUnit) AS Total
    FROM fVendas
    WHERE IdStatus = 1
)
SELECT
    vd.Vendedor,
    vd.Gerente,
    SUM(v.Qtde * v.ValorUnit)                              AS Faturamento,
    ROUND(
        SUM(v.Qtde * v.ValorUnit) / tg.Total * 100
    , 2)                                                   AS Participacao_Pct,
    RANK() OVER (ORDER BY SUM(v.Qtde * v.ValorUnit) DESC) AS Ranking
FROM fVendas v
INNER JOIN dVendedores vd ON v.IdVendedor = vd.IdVendedor
CROSS JOIN TotalGeral tg
WHERE v.IdStatus = 1
GROUP BY vd.Vendedor, vd.Gerente, tg.Total
ORDER BY Ranking;
GO

-- ── 5. FATURAMENTO POR CATEGORIA E SUBCATEGORIA ─────────────
SELECT
    p.Categoria,
    p.Subcategoria,
    COUNT(DISTINCT v.IdVenda)          AS QtdeVendas,
    SUM(v.Qtde * v.ValorUnit)          AS Faturamento,
    ROUND(AVG(v.ValorUnit), 2)         AS TicketMedio,
    ROUND(
        SUM(v.Qtde * (v.ValorUnit - v.CustoUnit - v.DespesaUnit
                      - v.ImpostosUnit - v.ComissaoUnit))
        / NULLIF(SUM(v.Qtde * v.ValorUnit), 0) * 100
    , 2)                               AS Margem_Pct
FROM fVendas v
INNER JOIN dProdutos p ON v.IdProduto = p.IdProduto
WHERE v.IdStatus = 1
GROUP BY p.Categoria, p.Subcategoria
ORDER BY Faturamento DESC;
GO

-- ── 6. ACUMULADO YTD COM RUNNING TOTAL ──────────────────────
-- SUM() OVER com ROWS BETWEEN UNBOUNDED PRECEDING para YTD corrente
SELECT
    c.Ano,
    c.Mes,
    c.MesNome,
    SUM(v.Qtde * v.ValorUnit)                                    AS Faturamento_Mes,
    SUM(SUM(v.Qtde * v.ValorUnit))
        OVER (PARTITION BY c.Ano ORDER BY c.Mes
              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS Faturamento_YTD
FROM fVendas v
INNER JOIN dCalendario c ON v.DataPedido = c.IdData
WHERE v.IdStatus = 1
GROUP BY c.Ano, c.Mes, c.MesNome
ORDER BY c.Ano, c.Mes;
GO

-- ── 7. VIEW — KPIs EXECUTIVOS POR ANO ───────────────────────
CREATE OR ALTER VIEW vw_KPIs_Executivos AS
SELECT
    c.Ano,
    SUM(v.Qtde * v.ValorUnit)                              AS Faturamento_Total,
    SUM(v.Qtde * v.CustoUnit)                              AS Custo_Total,
    SUM(v.Qtde * (v.ValorUnit - v.CustoUnit - v.DespesaUnit
                  - v.ImpostosUnit - v.ComissaoUnit))      AS Resultado_Total,
    ROUND(
        SUM(v.Qtde * (v.ValorUnit - v.CustoUnit - v.DespesaUnit
                      - v.ImpostosUnit - v.ComissaoUnit))
        / NULLIF(SUM(v.Qtde * v.ValorUnit), 0) * 100
    , 2)                                                   AS Margem_Pct,
    COUNT(DISTINCT v.IdCliente)                            AS Clientes_Ativos,
    COUNT(DISTINCT v.IdVenda)                              AS Total_Vendas
FROM fVendas v
INNER JOIN dCalendario c ON v.DataPedido = c.IdData
WHERE v.IdStatus = 1
GROUP BY c.Ano;
GO

SELECT * FROM vw_KPIs_Executivos ORDER BY Ano;
GO

# 🗄️ SQL Server Comercial

> Modelagem relacional e análise de dados comerciais com **T-SQL** — Star Schema implementado no **SQL Server 2022** com queries analíticas usando Window Functions, CTEs e Views.

[![SQL Server](https://img.shields.io/badge/SQL%20Server-2022-CC2927?style=for-the-badge&logo=microsoftsqlserver&logoColor=white)](https://www.microsoft.com/sql-server)
[![T-SQL](https://img.shields.io/badge/T--SQL-queries-blue?style=for-the-badge)]()
[![Docker](https://img.shields.io/badge/Docker-container-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com)

---

## 📋 Sumário

- [Visão Geral](#visão-geral)
- [Ambiente de Desenvolvimento](#ambiente-de-desenvolvimento)
- [Modelagem — Star Schema](#modelagem--star-schema)
- [Queries Analíticas](#queries-analíticas)
- [Estrutura do Repositório](#estrutura-do-repositório)

---

## Visão Geral

| Item | Detalhe |
|---|---|
| **Banco de dados** | SQL Server 2022 |
| **Domínio** | Análise Comercial (Vendas, Margem, Ranking) |
| **Tabelas** | 8 (1 fato + 7 dimensões) |
| **Registros** | 61 vendas, 24 períodos, 10 produtos, 8 clientes |
| **Scripts SQL** | 3 (setup, inserts, queries analíticas) |
| **Técnicas** | Window Functions, CTEs, Views, RANK, LAG, Running Total |

Este projeto implementa em SQL Server a mesma modelagem utilizada no [Dashboard Comercial Power BI](https://github.com/danilorezende25/dashboard-comercial-pbi), demonstrando como a camada de dados relacional sustenta as análises de BI.

---

## Ambiente de Desenvolvimento

O projeto foi executado **sem instalação direta do SQL Server** — utilizando Docker para isolar o ambiente e VS Code como interface de desenvolvimento.

### Por que Docker + VS Code?

- **Docker** permite rodar o SQL Server 2022 em container, sem instalação no sistema operacional host — ambiente limpo, portátil e reproduzível
- **VS Code** com a extensão **mssql** oferece editor SQL completo com IntelliSense, execução de queries e visualização de resultados, substituindo o SSMS (SQL Server Management Studio)
- Essa combinação é mais próxima de ambientes profissionais modernos, onde bancos rodam em containers (Docker, Kubernetes) e o desenvolvimento é feito em editores leves

### Subindo o ambiente

**Pré-requisitos:** Docker Desktop instalado e rodando.

```bash
# 1. Subir o container SQL Server 2022
docker run -e "ACCEPT_EULA=Y" -e "MSSQL_SA_PASSWORD=Admin@1234" \
  -p 1433:1433 --name sqlserver-portfolio \
  -d mcr.microsoft.com/mssql/server:2022-latest

# 2. Confirmar que o container está rodando
docker ps
```

**Conectar pelo VS Code:**
1. Instale a extensão **SQL Server (mssql)** da Microsoft
2. `Ctrl+Shift+P` → `MSSQL: Connect` → Create Connection Profile
3. Preencha: Server `localhost,1433` · Auth `SQL Login` · User `sa` · Password `Admin@1234`

**Executar os scripts na ordem:**
```
sql/01-setup.sql       → cria banco e tabelas
sql/02-inserts.sql     → popula com dados simulados
sql/03-queries-analiticas.sql  → executa as análises
```

---

## Modelagem — Star Schema

```
         dProdutos    dVendedores    dClientes    dCalendario
              │             │             │             │
              └─────────────┴─────────────┴─────────────┘
                                    │
                               fVendas (FATO)
                                    │
                       ┌────────────┴────────────┐
                    dUnidades   dStatus       dPagamento
```

### Tabela Fato: `fVendas`

| Coluna | Tipo | Descrição |
|---|---|---|
| IdVenda | INT IDENTITY | PK |
| DataPedido | DATE | FK → dCalendario |
| IdProduto | INT | FK → dProdutos |
| IdVendedor | INT | FK → dVendedores |
| IdCliente | INT | FK → dClientes |
| IdUnidade | INT | FK → dUnidades |
| IdStatus | INT | FK → dStatus (1 = Aprovado) |
| IdPagamento | INT | FK → dPagamento |
| Qtde | INT | Quantidade de itens |
| ValorUnit | DECIMAL(10,2) | Valor unitário de venda |
| CustoUnit | DECIMAL(10,2) | Custo unitário |
| DespesaUnit | DECIMAL(10,2) | Despesa unitária |
| ImpostosUnit | DECIMAL(10,2) | Impostos por unidade |
| ComissaoUnit | DECIMAL(10,2) | Comissão por unidade |

Todos os relacionamentos são **N:1** no sentido `fVendas → dimensão`.

---

## Queries Analíticas

### 1. Faturamento, Resultado e Margem por Mês

```sql
SELECT
    c.Ano, c.MesNome,
    SUM(v.Qtde * v.ValorUnit) AS Faturamento,
    SUM(v.Qtde * (v.ValorUnit - v.CustoUnit - v.DespesaUnit
                  - v.ImpostosUnit - v.ComissaoUnit)) AS Resultado,
    ROUND(.../ NULLIF(...) * 100, 2) AS Margem_Pct
FROM fVendas v
INNER JOIN dCalendario c ON v.DataPedido = c.IdData
WHERE v.IdStatus = 1
GROUP BY c.Ano, c.Mes, c.MesNome
ORDER BY c.Ano, c.Mes;
```

### 2. Ranking por Cidade — `RANK()`

Classifica cidades por volume de faturamento usando `RANK() OVER (ORDER BY ...)`.

### 3. Variação YoY — `LAG()`

Compara o faturamento de cada mês com o mesmo mês do ano anterior usando `LAG() OVER (PARTITION BY Mes ORDER BY Ano)`.

### 4. Participação por Vendedor — `CTE + RANK()`

CTE calcula o total geral; query principal divide o faturamento individual pelo total e aplica `RANK()` para ordenar.

### 5. Faturamento por Categoria e Subcategoria

Agrupa por hierarquia de produto com ticket médio e margem.

### 6. Acumulado YTD — Running Total

```sql
SUM(SUM(v.Qtde * v.ValorUnit))
    OVER (PARTITION BY c.Ano ORDER BY c.Mes
          ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS Faturamento_YTD
```

### 7. View — KPIs Executivos

`vw_KPIs_Executivos` consolida Faturamento, Resultado, Margem %, Clientes Ativos e Total de Vendas por ano — pronta para consumo por ferramentas de BI.

---

## Screenshots

### Ambiente — Container SQL Server 2022 no Docker Desktop

![Container Docker](./docs/screenshots/00-container-docker.png)

SQL Server 2022 rodando em container com métricas de CPU e memória em tempo real durante a execução das queries.

---

### Query 1 — Faturamento, Resultado e Margem por Mês

![Query 1](./docs/screenshots/01-faturamento-margem-mes.png)

---

### Query 2 — Ranking de Cidades por Faturamento (`RANK`)

![Query 2](./docs/screenshots/02-ranking-cidades.png)

---

### Query 3 — Variação YoY com `LAG()`

![Query 3](./docs/screenshots/03-yoy-lag.png)

---

### Query 4 — Participação por Vendedor (`CTE + RANK`)

![Query 4](./docs/screenshots/04-participacao-vendedores.png)

---

### Query 5 — Faturamento por Categoria e Subcategoria

![Query 5](./docs/screenshots/05-categoria-subcategoria.png)

---

### Query 6 — Acumulado YTD (Running Total)

![Query 6](./docs/screenshots/06-ytd-running-total.png)

---

### Query 7 — View KPIs Executivos

![Query 7](./docs/screenshots/07-view-kpis-executivos.png)

---

## Estrutura do Repositório

```
sql-server-comercial/
├── README.md
├── sql/
│   ├── 01-setup.sql               ← criação do banco e tabelas
│   ├── 02-inserts.sql             ← carga de dados simulados
│   └── 03-queries-analiticas.sql  ← Window Functions, CTEs e Views
└── docs/
    └── screenshots/               ← resultados das queries no VS Code
```

---

*Projeto desenvolvido por **Danilo Rezende** · Engenheiro & Analista de Dados*

-- ============================================================
-- PROJETO: sql-server-comercial
-- Autor: Danilo Rezende
-- Arquivo: 01-setup.sql
-- Descrição: Criação do banco de dados e tabelas (Star Schema)
-- Ambiente: SQL Server 2022 via Docker + VS Code (ext. mssql)
-- ============================================================

CREATE DATABASE DashboardComercial;
GO

USE DashboardComercial;
GO

-- ── DIMENSÕES ────────────────────────────────────────────────

CREATE TABLE dCalendario (
    IdData          DATE        PRIMARY KEY,
    Ano             INT,
    Mes             INT,
    MesNome         VARCHAR(20),
    Trimestre       VARCHAR(5),
    Semestre        VARCHAR(5)
);

CREATE TABLE dProdutos (
    IdProduto       INT         PRIMARY KEY,
    Produto         VARCHAR(100),
    Categoria       VARCHAR(50),
    Subcategoria    VARCHAR(50),
    Marca           VARCHAR(50)
);

CREATE TABLE dVendedores (
    IdVendedor      INT         PRIMARY KEY,
    Vendedor        VARCHAR(100),
    Gerente         VARCHAR(100)
);

CREATE TABLE dClientes (
    IdCliente       INT         PRIMARY KEY,
    Cliente         VARCHAR(100),
    Cidade          VARCHAR(80),
    Estado          VARCHAR(50)
);

CREATE TABLE dUnidades (
    IdUnidade       INT         PRIMARY KEY,
    Unidade         VARCHAR(80)
);

CREATE TABLE dStatus (
    IdStatus        INT         PRIMARY KEY,
    Status          VARCHAR(30)
);

CREATE TABLE dPagamento (
    IdPagamento     INT         PRIMARY KEY,
    FormaPagamento  VARCHAR(50)
);

-- ── FATO ─────────────────────────────────────────────────────

CREATE TABLE fVendas (
    IdVenda         INT             IDENTITY(1,1) PRIMARY KEY,
    DataPedido      DATE            NOT NULL REFERENCES dCalendario(IdData),
    IdProduto       INT             NOT NULL REFERENCES dProdutos(IdProduto),
    IdVendedor      INT             NOT NULL REFERENCES dVendedores(IdVendedor),
    IdCliente       INT             NOT NULL REFERENCES dClientes(IdCliente),
    IdUnidade       INT             NOT NULL REFERENCES dUnidades(IdUnidade),
    IdStatus        INT             NOT NULL REFERENCES dStatus(IdStatus),
    IdPagamento     INT             NOT NULL REFERENCES dPagamento(IdPagamento),
    Qtde            INT,
    ValorUnit       DECIMAL(10,2),
    CustoUnit       DECIMAL(10,2),
    DespesaUnit     DECIMAL(10,2),
    ImpostosUnit    DECIMAL(10,2),
    ComissaoUnit    DECIMAL(10,2)
);
GO

# Dashboard SAD-BH — Gerador de Banco de Dados

Scripts Python para processamento dos relatórios CSV exportados do **e-SUS Atenção Primária** (Ministério da Saúde), referentes ao **Serviço de Atenção Domiciliar de Belo Horizonte (SAD-BH)**.

Este código foi desenvolvido como parte do Trabalho de Conclusão de Mestrado (TCM) de **Denise Valadão da Silveira Souza**, no Programa de Pós-Graduação em Saúde e Sociedade (MPGSS) da UFMG/Nescon, sob orientação do Prof. Raphael Augusto Teixeira de Aguiar.

## Contexto

O SAD-BH é composto por equipes EMAD (Equipe Multiprofissional de Atenção Domiciliar) e EMAP (Equipe Multiprofissional de Apoio) distribuídas pelas regionais de Belo Horizonte. O sistema e-SUS gera relatórios analíticos em formato CSV com dados agregados de produção dessas equipes.

Esses scripts processam os CSVs brutos e os consolidam em bancos de dados SQLite, que servem como fonte de dados para o painel (dashboard) de monitoramento do SAD-BH.

## Scripts

### `Atendimento.py`

Processa os **relatórios de atendimento domiciliar** do e-SUS. Extrai e pivota os seguintes blocos de dados em colunas:

- Resumo de produção
- Turno
- Sexo
- Faixa etária
- Local de atendimento
- Modalidade AD
- Tipo de atendimento
- Condições avaliadas (incluindo CID10 e CIAP2)
- Conduta / Desfecho
- Procedimentos e outros procedimentos (SIGTAP)

**Saída:** `relatorio_avaliacao.db` (SQLite, tabela `Atendimento`)

### `Elegibilidade.py`

Processa os **relatórios de avaliação de elegibilidade e admissão** do e-SUS. Extrai e pivota os seguintes blocos de dados:

- Resumo de produção
- Turno
- Dados gerais
- Etnia, Sexo, Raça/Cor
- Nacionalidade
- Faixa etária
- Procedência
- Condições avaliadas (CID10)
- Conclusão / Destino
- Destino elegibilidade
- Motivo inelegibilidade
- Cuidador

**Saída:** `relatorio_esus.db` (SQLite, tabela `Elegibilidade`)

## Formato dos dados de entrada

Os CSVs do e-SUS seguem um formato estruturado em blocos:

```
e-SUS - Atenção Primária
MINISTÉRIO DA SAÚDE
ESTADO DE MINAS GERAIS
MUNICÍPIO DE BELO HORIZONTE
UNIDADE DE SAÚDE [nome da unidade]

Relatório de [tipo] - Analítico

FILTROS
Período;01/01/2024 a 31/01/2024
Equipe;0001234567 - EMAD EXEMPLO
...

[Bloco 1]
Descrição;Quantidade;
Item 1;10;
Item 2;20;

[Bloco 2]
...
```

Os arquivos usam codificação **latin-1** (ISO-8859-1) e separador **ponto-e-vírgula (;)**.

Os dados devem ser organizados em um diretório contendo todos os CSVs de um mesmo tipo de relatório. Os scripts processam todos os CSVs encontrados no diretório informado.

## Como usar

### Pré-requisitos

- Python 3.6+
- Nenhuma dependência externa (usa apenas a biblioteca padrão do Python)

### Execução

```bash
# Processar relatórios de atendimento
python Atendimento.py /caminho/para/csvs/atendimento

# Processar relatórios de elegibilidade
python Elegibilidade.py /caminho/para/csvs/elegibilidade

# Especificar nome do banco de dados de saída
python Atendimento.py /caminho/para/csvs --db_name meu_banco.db
```

### Estrutura esperada dos dados

```
dados/
├── Registro Atendimento/
│   ├── PRODUÇÃO EMAD/
│   │   ├── EMAD BARREIRO/
│   │   │   ├── Relatório de atendimento domiciliar-20250829....csv
│   │   │   └── ...
│   │   ├── EMAD CENTRO SUL/
│   │   └── ...
│   └── PRODUÇÃO EMAP/
│       └── ...
└── Relatório Elegibilidade/
    └── Produção EMAD/
        ├── EMAD BARREIRO/
        │   ├── Relatório de avaliação de elegibilidade...-20250901....csv
        │   └── ...
        └── ...
```

> **Nota:** Os scripts processam apenas os CSVs do diretório informado (sem recursão em subpastas). Para processar todos os arquivos de todas as equipes, é necessário executar o script uma vez para cada pasta de equipe ou consolidar os CSVs em um único diretório.

## Recálculo dos indicadores de 2024

A pasta [`recalculo-2024/`](recalculo-2024/LEIA-ME.md) traz as consultas SQL e os programas que recalculam os indicadores do painel a partir dos relatórios, com as correções encontradas.

## Licença

Este projeto é parte de um trabalho acadêmico do Programa de Pós-Graduação em Saúde e Sociedade (MPGSS) — UFMG/Nescon.

---

Scripts originais criados por colaboradora do projeto de Denise Valadão da Silveira Souza. Repositório organizado e documentado com o auxílio do [Claude Code](https://claude.ai/code).

# Recálculo dos indicadores do painel do SAD-BH (2024)

Esta pasta traz as consultas e os programas que recalculam os indicadores do Painel de Gestão do Serviço de Atenção Domiciliar de Belo Horizonte (SAD-BH) a partir dos relatórios originais. Com eles, qualquer pessoa que tenha os relatórios consegue conferir cada número.

## O que há aqui

| Arquivo | Para que serve |
|---|---|
| `montar_banco.py` | Lê os relatórios CSV e monta um banco SQLite em formato longo, com todas as células de todos os blocos |
| `consultas-indicadores.sql` | As 51 consultas, cada uma com código, nome, numerador e denominador |
| `rodar_consultas.py` | Executa as consultas no banco e mostra os resultados |

## De onde vêm os dados

Os dados são os relatórios analíticos do e-SUS Atenção Domiciliar (e-SUS AD) de janeiro a dezembro de 2024: 324 de atendimento domiciliar (27 equipes) e 247 de avaliação de elegibilidade e admissão (21 EMAD). São contagens por equipe e mês, sem registro individual.

**Os relatórios e o banco não estão neste repositório.** Quem quiser refazer o cálculo precisa exportar os próprios relatórios do e-SUS AD, em CSV.

## Como rodar

É preciso ter Python 3.6 ou mais novo. Não há outras dependências.

```bash
# 1. Montar o banco (a pasta pode ter subpastas)
python3 montar_banco.py /caminho/dos/relatorios banco.db

# 2. Executar as consultas e gravar os resultados
python3 rodar_consultas.py banco.db resultados.csv

# Opcional: montar o banco sem o relatório contado duas vezes
python3 montar_banco.py /caminho/dos/relatorios banco-sem-repetidos.db --sem-repetidos
```

## O que foi corrigido em relação ao painel

| Indicador | No painel | Recalculado | Causa da diferença |
|---|---|---|---|
| Atendimentos a pessoas do sexo feminino | 69,69% | 51,8% (20.784 de 40.090) | No lugar do total masculino, o painel exibe o total de "Medicação parenteral", coluna vizinha na tabela |
| Atendimentos a pessoas de 60 anos ou mais | 64,57% | 67,1% (26.891 de 40.090) | `Atendimento.py` grava só a coluna "Masculino" da faixa etária, e o painel considera só as EMAD |
| Avaliações de elegibilidade | 247 relatórios | 246 relatórios, 8.525 avaliações | O relatório parcial de abril da EMAD 01 Nordeste (dias 1 a 23) está contido no do mês inteiro e foi contado duas vezes; com ele, a soma é 8.576 |

As consultas P1b e P2b reproduzem os números do painel, para mostrar como cada diferença surgiu. As consultas P1a e P2a dão os valores corretos.

**O painel não foi alterado.** Por decisão de Denise Valadão da Silveira Souza, autora do trabalho, ele permanece como está descrito na dissertação. Os scripts da raiz do repositório também continuam como eram, porque documentam o que alimentou o painel.

## Cuidados na leitura

- A unidade de contagem é a ficha (atendimento ou avaliação), nunca a pessoa. Quem recebeu dez atendimentos é contado dez vezes.
- As consultas que indicam "só EMAD" ou "EMAD" excluem as equipes de apoio (EMAP); as demais somam as 27 equipes.
- Resultados por equipe ou por mês podem ter contagens pequenas. Avalie o risco de identificação antes de divulgá-los.

-- Consultas dos indicadores do Painel de Gestão do SAD-BH (produção de 2024)
-- Base: banco SQLite em formato longo montado por montar_banco.py a partir dos relatórios CSV do
-- e-SUS AD. Visão usada: v(tipo, equipe, tipo_equipe, mes, bloco, descricao, coluna, valor).
-- tipo = 'atendimento' | 'elegibilidade'; tipo_equipe = 'EMAD' | 'EMAP'.
-- Cada consulta devolve uma linha: numerador, denominador. O valor é 100 * numerador / denominador
-- (ou a razão simples, ou a contagem, quando indicado no nome).
-- Unidade de contagem: registros de ficha (atendimentos ou avaliações), nunca usuários.
-- "Como o painel calculou" marca a consulta que reproduz o número do painel, e não o correto.

-- @id B1 | Relatórios de atendimento domiciliar processados (contagem)
SELECT count(*), NULL FROM relatorio WHERE tipo = 'atendimento';

-- @id B2 | Relatórios de avaliação de elegibilidade e admissão processados (contagem)
SELECT count(*), NULL FROM relatorio WHERE tipo = 'elegibilidade';

-- @id B3 | Atendimentos registrados, todas as 27 equipes (contagem)
SELECT sum(valor), NULL FROM v WHERE tipo = 'atendimento' AND bloco = 'Sexo';

-- @id B4 | Atendimentos registrados pelas 21 EMAD (contagem)
SELECT sum(valor), NULL FROM v WHERE tipo = 'atendimento' AND bloco = 'Sexo' AND tipo_equipe = 'EMAD';

-- @id B5 | Avaliações de elegibilidade registradas (contagem)
SELECT sum(valor), NULL FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Resumo de produção';

-- @id B6 | Atendimentos com usuário identificado no relatório (%)
SELECT sum(CASE WHEN descricao = 'Registros identificados' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Resumo de produção';

-- @id P1a | Atendimentos a pessoas de 60 anos ou mais, todas as equipes, os dois sexos (%)
SELECT sum(CASE WHEN substr(descricao, 1, 2) IN ('60', '65', '70', '75', '80') THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Faixa etária';

-- Na consulta P1b, 18 é o número que a tela do painel exibe para "Menos de 01 ano".
-- @id P1b | Como o painel calculou: só a coluna Masculino, só EMAD, sem a faixa "Menos de 01 ano" correta (%)
SELECT sum(CASE WHEN substr(descricao, 1, 2) IN ('60', '65', '70', '75', '80') THEN valor ELSE 0 END),
       sum(CASE WHEN descricao = 'Menos de 01 ano' THEN 0 ELSE valor END) + 18
FROM v WHERE tipo = 'atendimento' AND bloco = 'Faixa etária' AND coluna = 'Masculino' AND tipo_equipe = 'EMAD';

-- @id P1c | Avaliações de elegibilidade de pessoas de 60 anos ou mais (%)
SELECT sum(CASE WHEN substr(descricao, 1, 2) IN ('60', '65', '70', '75', '80') THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Faixa etária';

-- @id P2a | Atendimentos a pessoas do sexo feminino, todas as equipes (%)
SELECT sum(CASE WHEN descricao = 'Feminino' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Sexo';

-- @id P2b | Como o painel calculou: Feminino (EMAD) sobre Feminino + coluna "Medicação parenteral" (EMAD), exibida como Masculino (%)
SELECT (SELECT sum(valor) FROM v WHERE tipo = 'atendimento' AND tipo_equipe = 'EMAD' AND bloco = 'Sexo' AND descricao = 'Feminino'),
       (SELECT sum(valor) FROM v WHERE tipo = 'atendimento' AND tipo_equipe = 'EMAD' AND bloco = 'Sexo' AND descricao = 'Feminino')
     + (SELECT sum(valor) FROM v WHERE tipo = 'atendimento' AND tipo_equipe = 'EMAD' AND bloco = 'Condições avaliadas' AND descricao = 'Medicação parenteral');

-- @id P2c | Avaliações de elegibilidade de pessoas do sexo feminino (%)
SELECT sum(CASE WHEN descricao = 'Feminino' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Sexo';

-- @id P3 | Raça/cor não informada nas avaliações de elegibilidade (%)
SELECT sum(CASE WHEN descricao = 'Não informado' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Raça / Cor';

-- @id P4a | Vínculo do cuidador não informado nas avaliações de elegibilidade (%)
SELECT sum(CASE WHEN descricao = 'Não informado' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Cuidador';

-- @id P4b | Como o painel calculou: "Não informado" somado a "Não possui" cuidador (%)
SELECT sum(CASE WHEN descricao IN ('Não informado', 'Não possui') THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Cuidador';

-- @id P5a | Atendimentos realizados no domicílio, só EMAD, como no painel (%)
SELECT sum(CASE WHEN descricao = 'Domicílio' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Local de atendimento' AND tipo_equipe = 'EMAD';

-- @id P5b | Atendimentos realizados no domicílio, todas as equipes (%)
SELECT sum(CASE WHEN descricao = 'Domicílio' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Local de atendimento';

-- @id E1 | Avaliações com procedência de internação hospitalar ou de urgência e emergência (%)
SELECT sum(CASE WHEN descricao IN ('Internação hospitalar', 'Urgência e emergência') THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Procedência';

-- @id E2 | "Taxa de admissão" do painel: admissão na própria EMAD + encaminhamento para outra EMAD, sobre o total de avaliações (%)
SELECT (SELECT sum(valor) FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Destino elegibilidade'
        AND descricao IN ('Admissão na própria EMAD', 'Encaminhado para outra EMAD')),
       (SELECT sum(valor) FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Resumo de produção');

-- @id E2b | Admissão na própria EMAD sobre o total de avaliações (%)
SELECT (SELECT sum(valor) FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Destino elegibilidade'
        AND descricao = 'Admissão na própria EMAD'),
       (SELECT sum(valor) FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Resumo de produção');

-- @id E3a | Avaliações concluídas como AD2, sobre as concluídas como elegíveis (AD1 + AD2 + AD3) (%)
SELECT sum(CASE WHEN descricao = 'AD2' THEN valor ELSE 0 END), sum(CASE WHEN descricao <> 'Inelegível' THEN valor ELSE 0 END)
FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Conclusão / Destino';

-- @id E3b | Avaliações concluídas como AD3, sobre as concluídas como elegíveis (%)
SELECT sum(CASE WHEN descricao = 'AD3' THEN valor ELSE 0 END), sum(CASE WHEN descricao <> 'Inelegível' THEN valor ELSE 0 END)
FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Conclusão / Destino';

-- @id E4 | Avaliações concluídas como inelegível (%)
SELECT sum(CASE WHEN descricao = 'Inelegível' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'elegibilidade' AND bloco = 'Conclusão / Destino';

-- @id D1a | "Percentual mensal de desfecho alta" do painel: (alta clínica + Atenção Básica AD1) sobre todos os atendimentos das EMAD, ano inteiro (%)
SELECT sum(CASE WHEN descricao IN ('Alta clínica', 'Atenção Básica (AD1)') THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Conduta / Desfecho' AND tipo_equipe = 'EMAD';

-- @id D1b | O mesmo cálculo com as 27 equipes (EMAD + EMAP) (%)
SELECT sum(CASE WHEN descricao IN ('Alta clínica', 'Atenção Básica (AD1)') THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Conduta / Desfecho';

-- @id D1c | (Alta clínica + AD1) sobre os atendimentos com desfecho de saída, isto é, sem "Permanência", EMAD (%)
SELECT sum(CASE WHEN descricao IN ('Alta clínica', 'Atenção Básica (AD1)') THEN valor ELSE 0 END),
       sum(CASE WHEN descricao <> 'Permanência' THEN valor ELSE 0 END)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Conduta / Desfecho' AND tipo_equipe = 'EMAD';

-- @id D2a | Altas administrativas sobre todos os atendimentos das EMAD (%)
SELECT sum(CASE WHEN descricao = 'Alta administrativa' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Conduta / Desfecho' AND tipo_equipe = 'EMAD';

-- @id D2b | Altas administrativas da EMAD 02 Centro Sul sobre as altas administrativas das EMAD (%)
SELECT sum(CASE WHEN equipe = 'EMAD 02 CENTRO SUL' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Conduta / Desfecho' AND descricao = 'Alta administrativa' AND tipo_equipe = 'EMAD';

-- @id D3 | "Taxa de reinternação" do painel: (internação hospitalar + urgência e emergência) sobre os desfechos de saída das EMAD (%)
SELECT sum(CASE WHEN descricao IN ('Serviço de internação hospitalar', 'Serviço de urgência e emergência') THEN valor ELSE 0 END),
       sum(CASE WHEN descricao <> 'Permanência' THEN valor ELSE 0 END)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Conduta / Desfecho' AND tipo_equipe = 'EMAD';

-- @id D4a | "Taxa de óbito" do painel: óbitos sobre os desfechos de saída das EMAD (%)
SELECT sum(CASE WHEN descricao = 'Óbito' THEN valor ELSE 0 END), sum(CASE WHEN descricao <> 'Permanência' THEN valor ELSE 0 END)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Conduta / Desfecho' AND tipo_equipe = 'EMAD';

-- @id D4b | Óbitos sobre os desfechos de saída da EMAD Cuidado Paliativo (%)
SELECT sum(CASE WHEN descricao = 'Óbito' THEN valor ELSE 0 END), sum(CASE WHEN descricao <> 'Permanência' THEN valor ELSE 0 END)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Conduta / Desfecho' AND equipe = 'EMAD CUIDADO PALIATIVO';

-- @id D5 | "Taxa de visitas pós-óbito" do painel: atendimentos do tipo visita domiciliar pós-óbito sobre os desfechos óbito, EMAD (%)
SELECT (SELECT sum(valor) FROM v WHERE tipo = 'atendimento' AND tipo_equipe = 'EMAD' AND bloco = 'Tipo de atendimento' AND descricao = 'Visita domiciliar pós-óbito'),
       (SELECT sum(valor) FROM v WHERE tipo = 'atendimento' AND tipo_equipe = 'EMAD' AND bloco = 'Conduta / Desfecho' AND descricao = 'Óbito');

-- @id D6a | Média anual de atendimentos por EMAD (razão; denominador = 21 equipes)
SELECT sum(valor), count(DISTINCT equipe) FROM v WHERE tipo = 'atendimento' AND bloco = 'Sexo' AND tipo_equipe = 'EMAD';

-- @id D6b | Média anual de atendimentos por equipe, 27 equipes (razão)
SELECT sum(valor), count(DISTINCT equipe) FROM v WHERE tipo = 'atendimento' AND bloco = 'Sexo';

-- @id F1a | Procedimentos registrados por EMAD sobre o total de procedimentos (%)
SELECT sum(CASE WHEN tipo_equipe = 'EMAD' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Procedimentos';

-- @id F1b | Atendimentos registrados por EMAD sobre o total de atendimentos (%)
SELECT sum(CASE WHEN tipo_equipe = 'EMAD' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Sexo';

-- @id F2a | Antibioticoterapia parenteral sobre o total de procedimentos (%)
SELECT sum(CASE WHEN descricao = 'Antibioticoterapia parenteral' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Procedimentos';

-- @id F2b | Tratamento em reabilitação sobre o total de procedimentos (%)
SELECT sum(CASE WHEN descricao = 'Tratamento em reabilitação' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Procedimentos';

-- @id F2c | Reabilitação nas múltiplas deficiências sobre o total de procedimentos (%)
SELECT sum(CASE WHEN descricao LIKE '%múltiplas deficiências' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Procedimentos';

-- @id F3 | Registros do procedimento oxigenoterapia, todas as equipes (contagem)
SELECT sum(valor), NULL FROM v WHERE tipo = 'atendimento' AND bloco = 'Procedimentos' AND descricao = 'Oxigenoterapia';

-- @id G1 | Maior número mensal de registros de CID-10 nos atendimentos (contagem; mês no denominador)
SELECT s, mes FROM (SELECT mes, sum(valor) s FROM v WHERE tipo = 'atendimento' AND bloco = 'Condições avaliadas (CID10)' GROUP BY mes)
ORDER BY s DESC LIMIT 1;

-- @id G2a | Condição avaliada "Domiciliado" sobre o total de marcações de condições avaliadas nos atendimentos (%)
SELECT sum(CASE WHEN descricao = 'Domiciliado' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Condições avaliadas';

-- @id G2b | Condição avaliada "Acamado" sobre o total de marcações (%)
SELECT sum(CASE WHEN descricao = 'Acamado' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Condições avaliadas';

-- @id G2c | Condição avaliada "Úlceras / Feridas (grau III ou IV)" sobre o total de marcações (%)
SELECT sum(CASE WHEN descricao LIKE 'Úlceras%' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Condições avaliadas';

-- @id G2d | "Domiciliado" sobre o total de atendimentos, isto é, atendimentos em que a condição foi marcada (%)
SELECT (SELECT sum(valor) FROM v WHERE tipo = 'atendimento' AND bloco = 'Condições avaliadas' AND descricao = 'Domiciliado'),
       (SELECT sum(valor) FROM v WHERE tipo = 'atendimento' AND bloco = 'Sexo');

-- @id G3a | CID-10 Z51.5 (cuidado paliativo) sobre o total de registros de CID-10 nos atendimentos (%)
SELECT sum(CASE WHEN descricao LIKE 'Z515 %' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Condições avaliadas (CID10)';

-- @id G3b | CID-10 L89 (úlcera de decúbito) sobre o total de registros de CID-10 (%)
SELECT sum(CASE WHEN descricao LIKE 'L89 %' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Condições avaliadas (CID10)';

-- @id G3c | CID-10 L97 (úlcera dos membros inferiores) sobre o total de registros de CID-10 (%)
SELECT sum(CASE WHEN descricao LIKE 'L97 %' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Condições avaliadas (CID10)';

-- @id G3d | CID-10 N39.0 (infecção do trato urinário) sobre o total de registros de CID-10 (%)
SELECT sum(CASE WHEN descricao LIKE 'N390 %' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Condições avaliadas (CID10)';

-- @id G3e | CID-10 R13 (disfagia) sobre o total de registros de CID-10 (%)
SELECT sum(CASE WHEN descricao LIKE 'R13 %' THEN valor ELSE 0 END), sum(valor)
FROM v WHERE tipo = 'atendimento' AND bloco = 'Condições avaliadas (CID10)';

-- @id G4 | Registros de CID-10 por atendimento (razão): mostra que a maioria dos atendimentos não traz CID
SELECT (SELECT sum(valor) FROM v WHERE tipo = 'atendimento' AND bloco = 'Condições avaliadas (CID10)'),
       (SELECT sum(valor) FROM v WHERE tipo = 'atendimento' AND bloco = 'Sexo');

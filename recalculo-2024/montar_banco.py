#!/usr/bin/env python3
"""Monta um banco SQLite em formato longo a partir dos relatórios CSV do e-SUS AD.

Os relatórios são contagens agregadas por equipe e mês. Cada célula numérica vira uma linha,
com o bloco de origem, a descrição do item e o nome da coluna. Nada é descartado nem
sobrescrito: a faixa etária, por exemplo, guarda as quatro colunas de sexo.

Uso:
  python3 montar_banco.py <pasta com os CSV, com subpastas> <saida.db> [--sem-repetidos]

--sem-repetidos  deixa de fora o relatório cujo período está contido no de outro relatório do
                 mesmo tipo, da mesma equipe e do mesmo mês (as mesmas fichas contadas duas vezes)

Tabelas:
  relatorio(id, tipo, equipe_cod, equipe, tipo_equipe, periodo, mes, inicio, fim)
  celula(relatorio_id, bloco, descricao, coluna, valor)
Visão usada nas consultas:
  v(tipo, equipe, tipo_equipe, mes, bloco, descricao, coluna, valor)

Requisitos: Python 3.6 ou mais novo, só com a biblioteca padrão.
"""
import argparse
import os
import re
import sqlite3
import sys

ESQUEMA = """
CREATE TABLE relatorio(id INTEGER PRIMARY KEY, tipo TEXT, equipe_cod TEXT, equipe TEXT,
                       tipo_equipe TEXT, periodo TEXT, mes INTEGER, inicio TEXT, fim TEXT);
CREATE TABLE celula(relatorio_id INTEGER, bloco TEXT, descricao TEXT, coluna TEXT, valor INTEGER);
CREATE VIEW v AS SELECT r.tipo, r.equipe, r.tipo_equipe, r.mes, c.bloco, c.descricao, c.coluna, c.valor
                 FROM celula c JOIN relatorio r ON r.id = c.relatorio_id;
"""

# Relatório contido em outro: mesmo tipo, equipe e mês, com período menor e dentro do maior.
REPETIDOS = """
SELECT a.id, a.tipo, a.equipe, a.periodo, b.periodo FROM relatorio a JOIN relatorio b
  ON a.tipo = b.tipo AND a.equipe_cod = b.equipe_cod AND a.mes = b.mes AND a.id <> b.id
 WHERE a.inicio >= b.inicio AND a.fim <= b.fim AND (a.inicio > b.inicio OR a.fim < b.fim)
"""


def ler_cabecalho(linhas):
    periodo = equipe = ''
    for linha in linhas[:15]:
        if linha.startswith('Período;'):
            periodo = linha.split(';', 1)[1].strip(' ;')
        elif linha.startswith('Equipe;'):
            equipe = linha.split(';', 1)[1].strip(' ;')
    tipo = 'elegibilidade' if any('elegibilidade' in l.lower() for l in linhas[:10]) else 'atendimento'
    datas = re.findall(r'(\d\d)/(\d\d)/(\d{4})', periodo)
    inicio, fim = ['-'.join(reversed(d)) for d in datas[:2]] if len(datas) >= 2 else (None, None)
    mes = int(datas[0][1]) if datas else None
    codigo, _, nome = equipe.partition(' - ')
    tipo_equipe = 'EMAP' if 'EMAP' in nome.upper() else 'EMAD'
    return tipo, codigo.strip(), nome.strip(), tipo_equipe, periodo, mes, inicio, fim


def ler_celulas(linhas):
    """Devolve (bloco, descrição, coluna, valor) de cada célula numérica do corpo do relatório."""
    comeco = next((k for k, l in enumerate(linhas) if l.startswith('Gerado em')), 0) + 1
    bloco = cabecalho = None
    depois_de_branco = True
    for linha in linhas[comeco:]:
        texto = linha.strip()
        if not texto:
            depois_de_branco = True
            continue
        if depois_de_branco and ';' not in texto:
            bloco, cabecalho, depois_de_branco = texto, None, False
            continue
        depois_de_branco = False
        celulas = [c.strip() for c in texto.rstrip(';').split(';')]
        if celulas[0].startswith('Descri'):
            cabecalho = celulas
            continue
        if bloco is None or cabecalho is None:
            continue
        # colunas de texto antes dos números (o CID-10 da elegibilidade tem Descrição e Item)
        n_texto = sum(1 for h in cabecalho if h in ('Descrição', 'Item'))
        descricao = ' | '.join(celulas[:n_texto])
        for coluna, valor in zip(cabecalho[n_texto:], celulas[n_texto:]):
            try:
                yield bloco, descricao, coluna, int(valor)
            except ValueError:
                pass


def main():
    ap = argparse.ArgumentParser(description='Monta o banco em formato longo dos relatórios do e-SUS AD.')
    ap.add_argument('pasta', help='pasta com os relatórios CSV (procura também nas subpastas)')
    ap.add_argument('banco', help='arquivo SQLite a criar')
    ap.add_argument('--sem-repetidos', action='store_true',
                    help='deixa de fora o relatório contido em outro da mesma equipe e do mesmo mês')
    args = ap.parse_args()
    if os.path.exists(args.banco):
        sys.exit('O arquivo de saída já existe: escolha outro nome ou apague-o antes.')

    con = sqlite3.connect(args.banco)
    con.executescript(ESQUEMA)
    total = 0
    for raiz, _, arquivos in sorted(os.walk(args.pasta)):
        for nome in sorted(arquivos):
            if not nome.lower().endswith('.csv'):
                continue
            with open(os.path.join(raiz, nome), encoding='latin-1') as f:
                linhas = f.read().splitlines()
            total += 1
            con.execute('INSERT INTO relatorio VALUES (?,?,?,?,?,?,?,?,?)', (total,) + ler_cabecalho(linhas))
            con.executemany('INSERT INTO celula VALUES (?,?,?,?,?)',
                            [(total,) + c for c in ler_celulas(linhas)])

    for rid, tipo, equipe, menor, maior in con.execute(REPETIDOS).fetchall():
        acao = 'excluído' if args.sem_repetidos else 'mantido'
        print('Relatório repetido (%s): %s, %s, %s está contido em %s' % (acao, tipo, equipe, menor, maior))
        if args.sem_repetidos:
            con.execute('DELETE FROM celula WHERE relatorio_id = ?', (rid,))
            con.execute('DELETE FROM relatorio WHERE id = ?', (rid,))
    con.commit()
    print('Relatórios:', con.execute('SELECT count(*) FROM relatorio').fetchone()[0],
          '| células:', con.execute('SELECT count(*) FROM celula').fetchone()[0])


if __name__ == '__main__':
    main()

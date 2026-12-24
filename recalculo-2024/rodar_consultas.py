#!/usr/bin/env python3
"""Executa consultas-indicadores.sql no banco montado por montar_banco.py.

Uso:
  python3 rodar_consultas.py <banco.db> [resultados.csv]

Mostra código, numerador, denominador, valor e nome de cada indicador. Com o segundo argumento,
grava também um CSV (separado por ponto e vírgula, com vírgula decimal).
"""
import csv
import os
import re
import sqlite3
import sys

CONSULTAS = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'consultas-indicadores.sql')


def calcular(banco):
    con = sqlite3.connect(banco)
    with open(CONSULTAS, encoding='utf-8') as f:
        texto = f.read()
    for m in re.finditer(r'-- @id (\S+) \| (.*?)\n(.*?);', texto, re.S):
        codigo, nome, consulta = (g.strip() for g in m.groups())
        num, den = con.execute(consulta).fetchone()
        if '(%)' in nome:
            valor = round(100 * num / den, 2)
        elif '(razão' in nome:
            valor = round(num / den, 2)
        else:
            valor = num
        yield codigo, nome, num, den, valor


def main():
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    if not os.path.exists(sys.argv[1]):
        sys.exit('Banco não encontrado. Rode antes montar_banco.py.')
    linhas = list(calcular(sys.argv[1]))
    for codigo, nome, num, den, valor in linhas:
        print('%-5s %8s %8s %9s  %s' % (codigo, num, '' if den is None else den, valor, nome))
    if len(sys.argv) == 3:
        with open(sys.argv[2], 'w', encoding='utf-8', newline='') as f:
            w = csv.writer(f, delimiter=';')
            w.writerow(['codigo', 'indicador', 'numerador', 'denominador', 'valor'])
            for codigo, nome, num, den, valor in linhas:
                w.writerow([codigo, nome, num, '' if den is None else den, str(valor).replace('.', ',')])


if __name__ == '__main__':
    main()

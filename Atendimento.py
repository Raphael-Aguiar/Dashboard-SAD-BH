import csv
import argparse
import sqlite3
import os
import re
from glob import glob

# Lista de títulos de blocos de dados esperados
BLOCK_TITLES = [
    "Resumo de produção", "Turno", "Sexo", "Faixa etária", "Local de atendimento", "Modalidade AD",
    "Tipo de atendimento", "Condições avaliadas", "Condições avaliadas (CID10)", "Condições avaliadas (CIAP2)", "Conduta / Desfecho",
    "Procedimentos", "Outros procedimentos (SIGTAP)"
]

def sanitize_column_name(name):
    """Remove aspas duplas internas e espaços extras para evitar problemas de sintaxe."""
    return name.replace('"', '').strip()

def parse_report(file_path):
    """
    Lê e processa um único arquivo de relatório, extraindo Período, Equipe e
    pivotando os dados dos blocos em um dicionário de colunas e valores.
    """
    data = {}
    current_block = None
    
    # Tenta ler com codificação latin-1, que é comum em relatórios brasileiros
    try:
        with open(file_path, 'r', encoding='latin-1') as f:
            lines = f.readlines()
    except UnicodeDecodeError:
        print(f"Erro de decodificação no arquivo {file_path}. Tentando 'cp1252'.")
        try:
            with open(file_path, 'r', encoding='cp1252') as f:
                lines = f.readlines()
        except Exception as e:
            print(f"Falha ao ler o arquivo {file_path}: {e}")
            return None

    # 1. Extrair Período e Equipe (Linhas 8 e 9, 0-indexadas)
    # A linha 8 contém "Período;..." e a linha 9 contém "Equipe;..."
    # 1. Extrair Período e Equipe (procurando nas primeiras 15 linhas)
    periodo_found = False
    equipe_found = False
    try:
        for line in lines[:15]:
            clean_line = line.strip()
            if clean_line.startswith("Período;"):
                data["Período"] = clean_line.split(";", 1)[1].strip()
                periodo_found = True
            elif clean_line.startswith("Equipe;"):
                data["Equipe"] = clean_line.split(";", 1)[1].strip()
                equipe_found = True
            if periodo_found and equipe_found:
                break
    except IndexError:
        print(f"Erro: Arquivo {file_path} muito curto para extrair cabeçalho.")
        return None

    if not periodo_found:
        print(f"Aviso: 'Período' não encontrado nas primeiras 15 linhas de {file_path}.")
        data["Período"] = "Não Informado"
    if not equipe_found:
        print(f"Aviso: 'Equipe' não encontrada nas primeiras 15 linhas de {file_path}.")
        data["Equipe"] = "Não Informado"

    # 2. Processar blocos de dados a partir da linha 10 (índice 9)
    # Ignorar linhas 12 a 20 (índices 11 a 19)
    for i, line in enumerate(lines[9:]):
        line_num = i + 10 # Número da linha no arquivo (1-indexado)
        
        # Ignorar linhas 12 a 20
        if 12 <= line_num <= 20:
            continue
            
        clean_line = line.strip()
        
        # Tenta identificar o início de um novo bloco
        is_block_title = False
        for title in BLOCK_TITLES:
            # Normaliza a linha e o título para comparação (remove acentos e pontuação)
            normalized_line = re.sub(r'[^\w\s]', '', clean_line.lower())
            normalized_title = re.sub(r'[^\w\s]', '', title.lower())
            
            if normalized_line == normalized_title:
                current_block = title
                is_block_title = True
                break
        
        if is_block_title:
            continue

        # Ignora a linha de cabeçalho do bloco (Descrio;Quantidade;)
        if clean_line.lower().startswith("descri") and clean_line.lower().endswith("quantidade;"):
            continue

        # Processa as linhas de dados (Descrição;Quantidade;)
        if current_block and ';' in clean_line:
            parts = clean_line.split(';', 2)
            if len(parts) >= 2:
                description = parts[0].strip()
                quantity_str = parts[1].strip()
                
                # Tenta converter a quantidade para inteiro
                try:
                    quantity = int(quantity_str)
                except ValueError:
                    # Se não for um número, ignora ou trata como 0 (depende da necessidade)
                    # Para este caso, vamos ignorar linhas que não são dados de quantidade
                    continue
                
                # Aplica a regra de renomeação para "Não informado"
                if description.lower() == "não informado":
                    column_name = f"Não informado - {current_block}"
                elif description.lower() == "total de registros":
                    # Trata "Total de registros" como uma coluna especial, se estiver no bloco "Resumo de produção"
                    column_name = "Total de registros"
                else:
                    column_name = description
                
                # Adiciona ao dicionário de dados
                # O nome da coluna final será a Descrição (ou o nome renomeado)
                data[sanitize_column_name(column_name)] = quantity

    return data

def create_and_insert_data(db_name, all_data):
    """
    Cria a tabela SQLite dinamicamente com base em todas as colunas encontradas
    e insere os dados.
    """
    if not all_data:
        print("Nenhum dado para inserir.")
        return

    conn = sqlite3.connect(db_name)
    cursor = conn.cursor()

    # 1. Determinar todas as colunas únicas
    all_columns = set()
    for row in all_data:
        all_columns.update(row.keys())
    
    # Garante que Período e Equipe sejam as primeiras colunas
    final_columns = ['Período', 'Equipe']
    
    # Adiciona as outras colunas, excluindo as já adicionadas
    for col in sorted(list(all_columns - set(['Período', 'Equipe']))):
        final_columns.append(col)
        
    # Sanitiza todos os nomes de colunas antes de usar
    final_columns = [sanitize_column_name(col) for col in final_columns]

    # 2. Criar a tabela
    table_name = "Atendimento"
    # Cria a string de definição de colunas: todas como TEXT, exceto as de quantidade que serão INTEGER
    column_definitions = []
    for col in final_columns:
        # Assume que todas as colunas que não são Período ou Equipe são quantidades (INTEGER)
        if col in ['Período', 'Equipe']:
            column_definitions.append(f'"{col}" TEXT')
        else:
            column_definitions.append(f'"{col}" INTEGER')
            
    create_table_sql = f'CREATE TABLE IF NOT EXISTS "{table_name}" ({", ".join(column_definitions)})'
    cursor.execute(create_table_sql)
    conn.commit()
    print(f"Tabela '{table_name}' criada/verificada com sucesso.")

    # 3. Inserir os dados
    for row_data in all_data:
        # Prepara a lista de valores para inserção, usando None para colunas ausentes
        values = []
        for col in final_columns:
            # Usa .get(col) para preencher com None (ou 0, se preferir) se a coluna não existir no arquivo
            # Usar 0 é mais seguro para colunas INTEGER
            value = row_data.get(col, 0 if col not in ['Período', 'Equipe'] else None)
            values.append(value)

        # Cria a string de placeholders (?) para a query SQL
        placeholders = ', '.join(['?'] * len(final_columns))
        
                # Cria a lista de nomes de colunas com aspas duplas
        quoted_columns = [f'"{c}"' for c in final_columns]
        
        insert_sql = f'INSERT INTO "{table_name}" ({", ".join(quoted_columns)}) VALUES ({placeholders})'
        
        try:
            cursor.execute(insert_sql, values)
        except sqlite3.Error as e:
            print(f"Erro ao inserir dados: {e}")
            print(f"SQL: {insert_sql}")
            print(f"Valores: {values}")
            
    conn.commit()
    conn.close()
    print(f"Dados inseridos com sucesso no banco de dados '{db_name}'.")

def main(directory, db_name="relatorio_avaliacao.db"):
    """
    Função principal para encontrar e processar todos os arquivos de relatório.
    """
    # Encontra todos os arquivos CSV no diretório
    # Converte o caminho para absoluto para maior robustez
    abs_directory = os.path.abspath(directory)

    if not os.path.isdir(abs_directory):
        print(f"Erro: O caminho especificado não é um diretório válido: '{directory}'")
        return

    # Encontra todos os arquivos CSV no diretório
    search_path = os.path.join(abs_directory, "*.csv")
    report_files = glob(search_path)
    
    if not report_files:
        print(f"Nenhum arquivo CSV encontrado no diretório: '{abs_directory}'")
        return

    all_processed_data = []
    for file_path in report_files:
        print(f"Processando arquivo: {file_path}")
        data = parse_report(file_path)
        if data:
            all_processed_data.append(data)

    if all_processed_data:
        create_and_insert_data(db_name, all_processed_data)
    else:
        print("Nenhum dado válido foi processado.")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Processa múltiplos relatórios CSV e insere os dados em um banco de dados SQLite.")
    parser.add_argument("directory", type=str, help="O caminho para o diretório contendo os arquivos CSV.")
    parser.add_argument("--db_name", type=str, default="relatorio_avaliacao.db", help="O nome do arquivo do banco de dados SQLite a ser criado (padrão: relatorio_avaliacao.db).")
    
    try:
        args = parser.parse_args()
        main(args.directory, args.db_name)
    except SystemExit as e:
        if e.code == 2:
            print("\n--- ERRO DE ARGUMENTO ---")
            print("O argumento 'directory' é obrigatório.")
            print("Se estiver usando um ambiente de depuração (ex: VS Code),")
            print("você deve configurar o arquivo 'launch.json' para passar o caminho do diretório.")
            print("Exemplo de uso via terminal:")
            print("python3 process_reports.py /caminho/para/seus/arquivos/csv")
            print("--------------------------\n")
        else:
            raise

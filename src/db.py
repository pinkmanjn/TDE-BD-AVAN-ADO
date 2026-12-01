"""Conexão centralizada; nenhuma senha real no repositório."""
import os
from contextlib import contextmanager
from pathlib import Path
import mysql.connector
from dotenv import load_dotenv

load_dotenv(Path(__file__).resolve().parents[1] / '.env')

@contextmanager
def conectar():
    usuario = os.getenv('DB_USER', 'biblioteca_app')
    senha = os.getenv('DB_PASSWORD')
    if usuario != 'biblioteca_app':
        raise ValueError('Configure DB_USER=biblioteca_app; não use uma conta administrativa.')
    if not senha:
        raise ValueError('Configure DB_PASSWORD no arquivo .env.')
    conexao = None
    try:
        conexao = mysql.connector.connect(
            host=os.getenv('DB_HOST', 'localhost'),
            port=int(os.getenv('DB_PORT', '3306')),
            database=os.getenv('DB_NAME', 'biblioteca_digital'),
            user=usuario, password=senha, autocommit=True,
            connection_timeout=10, charset='utf8mb4')
        yield conexao
    finally:
        if conexao is not None:
            conexao.close()

@contextmanager
def abrir_cursor(*, dictionary=True):
    with conectar() as conexao:
        cursor = conexao.cursor(dictionary=dictionary)
        try:
            yield cursor
        finally:
            cursor.close()

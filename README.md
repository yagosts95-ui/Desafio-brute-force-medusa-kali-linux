# DESAFIO: Ataque de Brute Force de Senhas com Medusa e Kali Linux

## 📋 Sobre o Projeto

Projeto prático desenvolvido como parte do desafio da [DIO](https://dio.me), utilizando **Kali Linux** e a ferramenta **Medusa** para simular cenários de ataque de força bruta em um ambiente controlado com **Metasploitable 2**.

> ⚠️ **Aviso Legal:** Este projeto foi realizado exclusivamente em ambiente de laboratório controlado, com fins educacionais. Nunca utilize estas técnicas em sistemas sem autorização expressa.

---

## 📂 Estrutura do Repositório

```
desafio-brute-force-medusa-kali-linux/
├── README.md              ← Documentação completa do projeto
├── images/                ← Evidências dos testes realizados
├── wordlists/             ← Listas de usuários e senhas utilizadas
│   ├── users.txt          ← Usuários para FTP/Web
│   ├── senhas.txt         ← Senhas para FTP
│   ├── pass.txt           ← Senhas refinadas para Web (DVWA)
│   ├── smb_user.txt       ← Usuários enumerados via SMB
│   └── senhas_spray.txt   ← Dicionário para Password Spraying
└── scripts/               ← Automação dos comandos executados
    ├── ataque-ftp.sh      ← Força bruta em FTP (Medusa)
    ├── ataque-dvwa.sh     ← Força bruta em formulário Web (Hydra)
    └── ataque-smb.sh      ← Enumeração e Password Spraying em SMB
```

---

## 🖥️ Ambiente Utilizado

| Máquina | Sistema | Função |
|---------|---------|--------|
| Kali Linux | Kali Linux (última versão) | Atacante |
| Metasploitable 2 | Ubuntu (vulnerável) | Alvo |

**Virtualização:** Oracle VirtualBox  
**Rede:** Host-Only (rede isolada entre as VMs)

---

## 🔍 Reconhecimento (Nmap)

<!-- Descreva aqui o scan realizado e as portas/serviços encontrados -->

```bash
# Comando utilizado:

# Resultado:
```

---

## 📁 Wordlists Utilizadas

Para simular os ataques de força bruta de forma controlada, foram criadas duas listas simples no Kali Linux:

- [`wordlists/users.txt`](wordlists/users.txt): lista de usuários iniciais (`user`, `msfadmin`, `admin`, `root`).
- [`wordlists/senhas.txt`](wordlists/senhas.txt): lista ampla de senhas para o teste inicial em FTP.
- [`wordlists/pass.txt`](wordlists/pass.txt): dicionário reduzido de senhas comuns utilizado no ataque web ao DVWA.
- [`wordlists/smb_user.txt`](wordlists/smb_user.txt): lista de usuários extraídos diretamente da máquina alvo via enumeração SMB com `enum4linux`.
- [`wordlists/senhas_spray.txt`](wordlists/senhas_spray.txt): dicionário com senhas corporativas fracas e padrões comuns para o ataque de *Password Spraying*.

**Comandos utilizados para criação:**
```bash
# Wordlists iniciais
echo -e "user\nmsfadmin\nadmin\nroot" > users.txt
echo -e "senha123\narquivo456\nTESTE123\nLOGIN123\n123456\npassword\nqwerty\nmsfadmin\n456123\n987654\n102030" > senhas.txt

# Wordlists baseadas em enumeração SMB
echo -e "user\nmsfadmin\nservice\nroot\ntomcat55\npostgres\nftp\npostfix" > smb_user.txt
echo -e "password\n123456\nWelcome123\nmsfadmin\nuser\nservice\npostgres\ntomcat" > senhas_spray.txt
```

> 💡 **Nota técnica:** O parâmetro `-e` no `echo` habilita a interpretação de sequências de escape, sendo necessário usar `\n` para que cada item fique em uma linha separada.

![Criação das wordlists no Kali Linux](images/01-criacao-wordlists.jpg)
![Criação das wordlists específicas para o ataque SMB](images/08-criacao-wordlists-smb.jpg)

---

## 🔓 Cenário 1: Força Bruta em FTP

Neste cenário, foi realizado um ataque de força bruta contra o serviço **FTP** rodando na máquina vulnerável (porta 21). Utilizou-se o **Medusa** com as wordlists criadas para testar combinações de usuários e senhas em paralelo.

**Comando utilizado:**
```bash
medusa -h 192.168.56.101 -U users.txt -P senhas.txt -M ftp -t 6
```

- `-h 192.168.56.101`: Endereço IP do alvo (Metasploitable 2)
- `-U users.txt`: Lista de nomes de usuários para testar
- `-P senhas.txt`: Dicionário de senhas
- `-M ftp`: Módulo de serviço direcionado (FTP)
- `-t 6`: Quantidade de tarefas/threads simultâneas

**Resultado:**
O Medusa identificou com sucesso uma credencial válida no serviço FTP:
> `ACCOUNT FOUND: [ftp] Host: 192.168.56.101 User: msfadmin Password: msfadmin [SUCCESS]`

![Sucesso no ataque de força bruta contra FTP com Medusa](images/02-ataque-ftp-sucesso.jpg)

---

## 🌐 Cenário 2: Ataque em Formulário Web (DVWA)

Neste cenário, o objetivo foi automatizar tentativas de autenticação em um formulário web contra a aplicação vulnerável **DVWA (Damn Vulnerable Web Application)** hospedada no Metasploitable 2.

### 🔬 Investigação Técnica: Limitações do Medusa e Falsos Positivos (HTTP 302)

Ao executar os primeiros testes com o módulo `http` e `web-form` do Medusa, a ferramenta marcou praticamente **todas as tentativas como `[SUCCESS]`**, gerando uma grande quantidade de falsos positivos.

Para compreender a causa raiz, realizou-se uma inspeção manual do tráfego com o utilitário `curl`:
```bash
curl -i -s -X POST -d "username=admin&password=123&Login=Login" http://192.168.56.101/dvwa/login.php | head -n 20
```

**Diagnóstico identificado:**
1. O endpoint `/dvwa/login.php` respondeu com `HTTP/1.1 302 Found` e corpo vazio (`Content-Length: 0`), acompanhado do cookie `security=high`.
2. Como o módulo HTTP do Medusa v2.3 avalia apenas o corpo imediato da resposta e não segue redirecionamentos 302 nesse módulo, a ausência da string de erro no corpo imediato fazia a ferramenta assumir incorretamente que o login havia sido bem-sucedido.

![Investigação com cURL revelando redirecionamento 302](images/03-investigacao-curl-dvwa.jpg)
![Falsos positivos obtidos com o Medusa](images/04-medusa-falsos-positivos-dvwa.jpg)

---

### 🚀 Resolução e Sucesso com THC-Hydra (`http-post-form`)

Demonstrando adaptabilidade técnica e alinhado com a proposta flexível do desafio, o teste desse endpoint foi migrado para o **THC-Hydra** com ajuste da segurança do DVWA para `low`. O Hydra possui suporte nativo robusto a formulários web e acompanhamento de respostas HTTP.

**Comando utilizado:**
```bash
hydra -V -L users.txt -P pass.txt 192.168.56.101 http-post-form "/dvwa/login.php:username=^USER^&password=^PASS^&Login=Login:Login failed"
```

- `-V`: Modo detalhado (verbose), exibindo cada tentativa em tempo real
- `-L users.txt` e `-P pass.txt`: Dicionários de usuários e senhas
- `http-post-form`: Módulo de ataque a formulários HTTP via método POST
- `"ENDPOINT:BODY:FAIL_STRING"`: Sintaxe precisa contendo a URL, parâmetros do form e a condição de falha (`Login failed`)

**Resultado:**
O Hydra descartou com precisão todas as tentativas inválidas e capturou exclusivamente a credencial correta do DVWA:
> `[80][http-post-form] host: 192.168.56.101   login: admin   password: password`  
> `1 of 1 target successfully completed, 1 valid password found`

![Sucesso preciso no ataque web DVWA com Hydra](images/05-sucesso-hydra-dvwa.jpg)

---

## 🔑 Cenário 3: Password Spraying em SMB com Enumeração de Usuários

Neste cenário, foi simulada uma cadeia de ataque completa contra o serviço **SMB (Server Message Block - porta 445)**:
1. **Enumeração de contas reais** via `enum4linux`
2. **Filtragem e criação de wordlist direcionada**
3. **Password Spraying** com o **Medusa** (módulo `smbnt`)
4. **Validação de acesso e listagem de recursos** utilizando o `smbclient`

---

### 1. Enumeração e Extração de Usuários
Utilizou-se a ferramenta `enum4linux` para consultar informações RPC/SMB sem credenciais prévias e extrair contas válidas existentes no sistema:

```bash
enum4linux -a 192.168.56.101 | tee enum4_output.txt
grep "Local User" enum4_output.txt
```

Com o resultado, identificou-se usuários como `msfadmin`, `user`, `service`, `root`, `postgres` e `tomcat55`.

![Enumeração do serviço SMB com enum4linux](images/06-enumeracao-enum4linux.jpg)
![Extração e filtragem de usuários locais com grep](images/07-extracao-usuarios-smb.jpg)

---

### 2. Execução do Password Spraying com Medusa
Diferente da força bruta clássica (que testa centenas de senhas em um só usuário correndo risco de bloqueio de conta), o **Password Spraying** testa senhas comuns contra múltiplos usuários de forma cadenciada.

**Comando utilizado:**
```bash
medusa -h 192.168.56.101 -U smb_user.txt -P senhas_spray.txt -M smbnt -t 2 -T 50
```

- `-M smbnt`: Módulo direcionado para autenticação SMB/NTLM
- `-t 2`: Limite de threads para evitar saturação do serviço
- `-T 50`: Timeout de conexão

**Resultado obtido:**
O Medusa identificou acessos válidos com permissões administrativas em compartilhamentos de rede:
> `ACCOUNT FOUND: [smbnt] Host: 192.168.56.101 User: user Password: user [SUCCESS (ADMIN$ - Access Allowed)]`  
> `ACCOUNT FOUND: [smbnt] Host: 192.168.56.101 User: msfadmin Password: msfadmin [SUCCESS (ADMIN$ - Access Allowed)]`

![Sucesso no Password Spraying SMB com Medusa](images/09-medusa-password-spraying-smb.jpg)

---

### 3. Validação do Acesso com `smbclient`

Para atestar o impacto e confirmar a validade das credenciais descobertas, utilizou-se o `smbclient`:

#### A) Teste negativo (forçando falha de autenticação com senha incorreta):
```bash
smbclient -L //192.168.56.101 -U msfadmin
# Digitada senha incorreta propositalmente
```
> Resultado: `session setup failed: NT_STATUS_LOGON_FAILURE`

![Falha de autenticação forçada no SMB](images/10-smbclient-falha-auth.jpg)

#### B) Teste positivo (autenticação com a credencial descoberta):
```bash
smbclient -L //192.168.56.101 -U msfadmin
# Digitada a senha descoberta: msfadmin
```
> Resultado: Acesso autorizado e listagem completa dos compartilhamentos (`print$`, `tmp`, `opt`, `IPC$`, `ADMIN$`, `msfadmin`).

![Sucesso na listagem de compartilhamentos SMB com credencial válida](images/11-smbclient-sucesso-listagem.jpg)

---

## 🛡️ Medidas de Mitigação

A realização prática desses ataques evidencia a importância da implementação de controles defensivos multicamadas:

1. **Políticas de Senhas Fortes:**
   - Proibir senhas padrão de fábrica (`msfadmin`, `admin`, `password`) e senhas idênticas ao próprio nome de usuário.
   - Exigir comprimento mínimo de 12 a 16 caracteres com complexidade (maiúsculas, minúsculas, números e caracteres especiais).

2. **Bloqueio de Conta e Rate Limiting:**
   - Implementar limites de tentativas incorretas com bloqueio temporário (ex: *Account Lockout Threshold* no Windows ou regras via `fail2ban`/`iptables` no Linux).
   - Aplicar *rate limiting* e *CAPTCHA* em formulários web de login para impedir automações massivas com Hydra/Medusa.

3. **Autenticação Multifator (MFA / 2FA):**
   - O uso de MFA inviabiliza que um invasor obtenha acesso ao sistema mesmo que consiga adivinhar a senha estática via força bruta ou spraying.

4. **Desativação de Protocolos e Portas Legadas:**
   - Desabilitar SMBv1 e fechar o acesso externo à porta 445 através de firewalls de borda.
   - Restringir sessões nulas/anônimas no SMB para impedir a enumeração não autenticada de nomes de usuários via ferramentas como `enum4linux`.
   - Substituir protocolos de texto claro como FTP (porta 21) por protocolos seguros como SFTP/SSH (porta 22) com autenticação baseada em chaves criptográficas.

---

## 📚 Aprendizados

- **Visão Ofensiva vs. Defensiva:** Compreensão real de como invasores encadeiam reconhecimento, enumeração de usuários e ataques automatizados contra serviços vulneráveis.
- **Seleção Crítica de Ferramentas:** Nem toda ferramenta atende a todos os cenários. A identificação das limitações do Medusa frente a redirecionamentos HTTP 302 e a adaptação estratégica para o THC-Hydra reforçaram a importância de entender o funcionamento dos protocolos subjacentes (HTTP, FTP, SMB).
- **Validação de Impacto:** O teste técnico não termina quando uma ferramenta sinaliza `[SUCCESS]`; a confirmação prática (como no uso do `smbclient`) é essencial para eliminar falsos positivos e atestar a criticidade do achado.
- **Documentação Profissional:** Capacidade de registrar passos de auditoria técnica com evidências claras, wordlists reproduzíveis e recomendações de correção para equipes de segurança.

---

## 🔗 Referências

- [DIO](https://dio.me)
- [Medusa - Documentação](https://github.com/jmk-foofus/medusa)
- [Metasploitable 2](https://sourceforge.net/projects/metasploitable/)
- [DVWA](https://github.com/digininja/DVWA)

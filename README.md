# DESAFIO: Ataque de Brute Force de Senhas com Medusa e Kali Linux

## 📋 Sobre o Projeto

Projeto prático desenvolvido como parte do desafio da [DIO](https://dio.me), utilizando **Kali Linux** e a ferramenta **Medusa** para simular cenários de ataque de força bruta em um ambiente controlado com **Metasploitable 2**.

> ⚠️ **Aviso Legal:** Este projeto foi realizado exclusivamente em ambiente de laboratório controlado, com fins educacionais. Nunca utilize estas técnicas em sistemas sem autorização expressa.

---

## 📂 Estrutura do Repositório

```
desafio-brute-force-medusa-kali-linux/
├── README.md              ← Documentação completa do projeto
├── images/                ← Capturas de tela dos testes realizados
├── wordlists/             ← Listas de usuários e senhas utilizadas
│   ├── users.txt
│   └── senhas.txt
└── scripts/               ← Scripts com os comandos dos ataques
    ├── ataque-ftp.sh
    ├── ataque-dvwa.sh
    └── ataque-smb.sh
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

- [`wordlists/users.txt`](wordlists/users.txt): lista de possíveis usuários (`user`, `msfadmin`, `admin`, `root`).
- [`wordlists/senhas.txt`](wordlists/senhas.txt): lista com senhas comuns e credenciais padrão do Metasploitable 2 (`msfadmin`) misturadas a outras senhas de teste.

**Comandos utilizados:**
```bash
echo -e "user\nmsfadmin\nadmin\nroot" > users.txt
echo -e "senha123\narquivo456\nTESTE123\nLOGIN123\n123456\npassword\nqwerty\nmsfadmin\n456123\n987654\n102030" > senhas.txt
```

> 💡 **Nota técnica:** O parâmetro `-e` no `echo` habilita a interpretação de sequências de escape, sendo necessário usar `\n` para que cada item fique em uma linha separada.

![Criação das wordlists no Kali Linux](images/01-criacao-wordlists.jpg)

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

## 🔑 Cenário 3: Password Spraying em SMB

<!-- Descreva o ataque de password spraying no serviço SMB -->

**Comando utilizado:**
```bash

```

**Resultado:**

**Print:**

---

## 🛡️ Medidas de Mitigação

<!-- Liste recomendações para se proteger desses ataques -->

1. 
2. 
3. 

---

## 📚 Aprendizados

<!-- Compartilhe o que você aprendeu com este desafio -->

---

## 🔗 Referências

- [DIO](https://dio.me)
- [Medusa - Documentação](https://github.com/jmk-foofus/medusa)
- [Metasploitable 2](https://sourceforge.net/projects/metasploitable/)
- [DVWA](https://github.com/digininja/DVWA)

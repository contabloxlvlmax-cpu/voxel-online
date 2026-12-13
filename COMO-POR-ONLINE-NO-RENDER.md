# Como colocar o servidor online de graça no Render (só pelo celular)

O jogo já está no seu GitHub: **github.com/contabloxlvlmax-cpu/voxel-online**.
Agora só falta ligar o servidor no Render. Não precisa de PC, cartão nem CNPJ.

---

## Parte 1: criar o servidor no Render

1. Abra **render.com**, toque em **Get Started** e entre com **GitHub** (a mesma conta). Aceite a permissão.
2. Toque em **New +** → **Web Service**.
3. Escolha o repositório **voxel-online**.
   - Se ele não aparecer, toque em **Configure account** e libere o acesso a ele.
4. Preencha:
   - **Name:** o nome que vira o endereço. Ex.: `voxel-online-alexandre`.
   - **Language / Runtime:** **Docker**.
   - **Branch:** `main`.
   - **Region:** a mais perto do Brasil, de preferência **Virginia (US East)**.
   - **Instance Type:** **Free**.
5. Toque em **Create Web Service** (ou **Deploy**).
6. Espere de 3 a 6 minutos. Nos **Logs** deve aparecer:
   `Servidor dedicado (WebSocket) rodando na porta 10000`
7. No topo aparece o endereço, por exemplo:
   `https://voxel-online-alexandre.onrender.com`

Se abrir esse endereço no navegador, pode aparecer erro. É normal: o servidor fala com o jogo, não com o navegador.

---

## Parte 2: jogar

1. Abra o jogo (pelo editor do Godot no Android, ou pelo APK).
2. No campo do servidor, digite só o endereço, **sem https://**:
   `voxel-online-alexandre.onrender.com`
3. Toque em **Entrar**, escolha a classe e jogue. Passe o endereço para os amigos.

**Não conectou?** O servidor grátis "dorme" depois de 15 minutos sem jogadores e leva cerca de 1 minuto para acordar. Espere 1 minuto e tente de novo.

---

## Editar o jogo pelo celular

Abra o repositório no GitHub, entre em `data/skins/`, `data/classes/` ou `data/mapas/`, toque no arquivo, toque no **lápis** (Edit), mude e toque em **Commit changes**.

O **Render atualiza o servidor sozinho** em poucos minutos. O jogo de quem joga precisa ter a **mesma versão** dos arquivos.

---

## Limites do plano grátis

- Dorme após 15 minutos sem jogadores e leva cerca de 1 minuto para acordar.
- 750 horas por mês, o suficiente para o mês inteiro.
- CPU fraca: aguenta um grupo pequeno de jogadores.
- Quando reinicia, o mundo volta ao começo. O jogo ainda não salva progresso.

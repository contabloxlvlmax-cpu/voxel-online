# Servidor do Voxel Online para o Render (plano grátis).
# O Render lê este arquivo, baixa o Godot e liga o servidor sozinho.
FROM debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends wget unzip ca-certificates libfontconfig1 \
 && rm -rf /var/lib/apt/lists/*

# Godot 4.5.1 (mesma versão do projeto)
RUN wget -q https://github.com/godotengine/godot/releases/download/4.5.1-stable/Godot_v4.5.1-stable_linux.x86_64.zip \
 && unzip -q Godot_v4.5.1-stable_linux.x86_64.zip \
 && mv Godot_v4.5.1-stable_linux.x86_64 /usr/local/bin/godot \
 && chmod +x /usr/local/bin/godot \
 && rm Godot_v4.5.1-stable_linux.x86_64.zip

# O jogo (todos os arquivos deste repositório)
COPY . /srv/voxel_online
RUN godot --headless --path /srv/voxel_online --import || true

# O Render informa a porta na variável PORT
ENV PORT=10000
EXPOSE 10000
CMD ["godot", "--headless", "--path", "/srv/voxel_online", "--", "--servidor"]

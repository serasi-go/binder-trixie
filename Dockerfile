FROM debian:trixie-slim

ARG NB_USER=jovyan
ARG NB_UID=1000
ENV USER=${NB_USER}
ENV HOME=/home/${NB_USER}
ENV DEBIAN_FRONTEND=noninteractive

# 1. Buat user jovyan (Wajib untuk MyBinder)
RUN useradd --create-home --shell /bin/bash --uid ${NB_UID} ${NB_USER}

# Tahap 2A: Install Xfce, VNC, & alat dasar dulu
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl gnupg xz-utils dbus-x11 htop nano \
    python3 python3-pip python3-venv \
    tigervnc-standalone-server xfce4 xfce4-terminal && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# Tahap 2B: Install Chromium secara terpisah agar tidak menumpuk RAM dengan Xfce
RUN apt-get update && apt-get install -y --no-install-recommends chromium && \
    apt-get clean && rm -rf /var/lib/apt/lists/*
    
    
# 3. Atur flag default Chromium agar langsung jalan di Docker/MyBinder saat diklik
RUN mkdir -p /etc/chromium.d && \
    echo 'export CHROMIUM_FLAGS="$CHROMIUM_FLAGS --no-sandbox --disable-dev-shm-usage"' > /etc/chromium.d/default-flags

 # 3. Salin Node.js v22 & npm langsung dari Docker Official Image (Bebas URL & bebas error dpkg)
COPY --from=node:22-bookworm-slim /usr/local/bin/ /usr/local/bin/
COPY --from=node:22-bookworm-slim /usr/local/lib/node_modules/ /usr/local/lib/node_modules/

# 4. Install Tailscale resmi (berjalan sebagai root saat build)
RUN TS_URL="https://tailscale.com" && curl -fsSL "${TS_URL}/install.sh" | sh && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# 5. Install JupyterLab & ekstensi Desktop/Server Proxy
RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir \
    jupyterhub jupyterlab jupyter-remote-desktop-proxy jupyter-server-proxy
ENV PATH="/opt/venv/bin:${PATH}"

# 6. Buat shortcut perintah 'tailscale' agar tidak perlu ketik --socket berulang kali
RUN echo 'alias tailscale="tailscale --socket=\$HOME/.tailscale/tailscaled.sock"' >> ${HOME}/.bashrc

# 6. Pasang ikon Chromium di layar Desktop
RUN mkdir -p ${HOME}/Desktop && \
    cp /usr/share/applications/chromium.desktop ${HOME}/Desktop/ && \
    chown -R ${NB_UID}:${NB_UID} ${HOME}/Desktop

# 7. Salin proyek, install Express, & beri izin eksekusi ke file start
WORKDIR ${HOME}
COPY --chown=${NB_UID}:${NB_UID} . ${HOME}/
RUN npm install && chmod +x ${HOME}/start

# 8. Kembali ke user jovyan (Syarat wajib keamanan MyBinder)
USER ${NB_USER}

ENTRYPOINT ["/home/jovyan/start"]
CMD ["jupyter", "lab", "--ip=0.0.0.0"]
